;; Kill Switch for Overwhelm
;; Instantly disables habits if stress spikes above configured thresholds

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-invalid-threshold (err u203))
(define-constant err-habit-disabled (err u204))
(define-constant err-unauthorized (err u205))
(define-constant err-invalid-stress-level (err u206))

;; Default stress threshold (scale 0-100)
(define-constant default-stress-threshold u75)

;; Data variables
(define-data-var total-habits-monitored uint u0)
(define-data-var total-emergency-triggers uint u0)
(define-data-var global-kill-switch-active bool false)

;; Data maps
(define-map monitored-habits
  { habit-id: (string-ascii 64), owner: principal }
  {
    name: (string-ascii 128),
    is-active: bool,
    stress-threshold: uint,
    current-stress-level: uint,
    last-stress-update: uint,
    emergency-disabled: bool,
    total-triggers: uint,
    created-at: uint,
    last-triggered-at: uint
  }
)

(define-map user-stress-profile
  { user: principal }
  {
    base-threshold: uint,
    current-stress: uint,
    last-updated: uint,
    total-habits: uint,
    emergency-mode: bool
  }
)

(define-map emergency-trigger-log
  { habit-id: (string-ascii 64), owner: principal, stacks-block-height: uint }
  {
    stress-level: uint,
    threshold: uint,
    reason: (string-ascii 256)
  }
)

;; Private functions
(define-private (is-stress-above-threshold (stress-level uint) (threshold uint))
  (>= stress-level threshold)
)

(define-private (initialize-user-profile (user principal))
  (if (is-none (map-get? user-stress-profile { user: user }))
    (map-set user-stress-profile
      { user: user }
      {
        base-threshold: default-stress-threshold,
        current-stress: u0,
        last-updated: stacks-block-height,
        total-habits: u0,
        emergency-mode: false
      }
    )
    true
  )
)

(define-private (increment-user-habit-count (user principal))
  (let
    (
      (profile (default-to
        {
          base-threshold: default-stress-threshold,
          current-stress: u0,
          last-updated: stacks-block-height,
          total-habits: u0,
          emergency-mode: false
        }
        (map-get? user-stress-profile { user: user })
      ))
    )
    (map-set user-stress-profile
      { user: user }
      (merge profile { total-habits: (+ (get total-habits profile) u1) })
    )
  )
)

;; Public functions
(define-public (register-habit (habit-id (string-ascii 64)) (stress-threshold uint))
  (let
    (
      (caller tx-sender)
      (habit-key { habit-id: habit-id, owner: caller })
    )
    (asserts! (<= stress-threshold u100) err-invalid-threshold)
    (asserts! (> stress-threshold u0) err-invalid-threshold)
    (asserts! (is-none (map-get? monitored-habits habit-key)) err-already-exists)
    
    (initialize-user-profile caller)
    
    (map-set monitored-habits
      habit-key
      {
        name: habit-id,
        is-active: true,
        stress-threshold: stress-threshold,
        current-stress-level: u0,
        last-stress-update: stacks-block-height,
        emergency-disabled: false,
        total-triggers: u0,
        created-at: stacks-block-height,
        last-triggered-at: u0
      }
    )
    
    (increment-user-habit-count caller)
    (var-set total-habits-monitored (+ (var-get total-habits-monitored) u1))
    
    (ok true)
  )
)

(define-public (update-stress-level (habit-id (string-ascii 64)) (stress-level uint))
  (let
    (
      (caller tx-sender)
      (habit-key { habit-id: habit-id, owner: caller })
      (habit-data (unwrap! (map-get? monitored-habits habit-key) err-not-found))
    )
    (asserts! (<= stress-level u100) err-invalid-stress-level)
    (asserts! (get is-active habit-data) err-habit-disabled)
    
    (let
      (
        (should-trigger (is-stress-above-threshold stress-level (get stress-threshold habit-data)))
      )
      (if should-trigger
        (begin
          (map-set monitored-habits
            habit-key
            (merge habit-data {
              current-stress-level: stress-level,
              last-stress-update: stacks-block-height,
              emergency-disabled: true,
              is-active: false,
              total-triggers: (+ (get total-triggers habit-data) u1),
              last-triggered-at: stacks-block-height
            })
          )
          
          (map-set emergency-trigger-log
            { habit-id: habit-id, owner: caller, stacks-block-height: stacks-block-height }
            {
              stress-level: stress-level,
              threshold: (get stress-threshold habit-data),
              reason: "Stress threshold exceeded - emergency disable activated"
            }
          )
          
          (var-set total-emergency-triggers (+ (var-get total-emergency-triggers) u1))
          (ok "EMERGENCY_DISABLED")
        )
        (begin
          (map-set monitored-habits
            habit-key
            (merge habit-data {
              current-stress-level: stress-level,
              last-stress-update: stacks-block-height
            })
          )
          (ok "UPDATED")
        )
      )
    )
  )
)

(define-public (emergency-disable (habit-id (string-ascii 64)))
  (let
    (
      (caller tx-sender)
      (habit-key { habit-id: habit-id, owner: caller })
      (habit-data (unwrap! (map-get? monitored-habits habit-key) err-not-found))
    )
    (asserts! (get is-active habit-data) err-habit-disabled)
    
    (map-set monitored-habits
      habit-key
      (merge habit-data {
        is-active: false,
        emergency-disabled: true,
        total-triggers: (+ (get total-triggers habit-data) u1),
        last-triggered-at: stacks-block-height
      })
    )
    
    (map-set emergency-trigger-log
      { habit-id: habit-id, owner: caller, stacks-block-height: stacks-block-height }
      {
        stress-level: (get current-stress-level habit-data),
        threshold: (get stress-threshold habit-data),
        reason: "Manual emergency disable triggered by user"
      }
    )
    
    (var-set total-emergency-triggers (+ (var-get total-emergency-triggers) u1))
    (ok true)
  )
)

(define-public (reactivate-habit (habit-id (string-ascii 64)))
  (let
    (
      (caller tx-sender)
      (habit-key { habit-id: habit-id, owner: caller })
      (habit-data (unwrap! (map-get? monitored-habits habit-key) err-not-found))
    )
    (asserts! (not (get is-active habit-data)) err-already-exists)
    
    (map-set monitored-habits
      habit-key
      (merge habit-data {
        is-active: true,
        emergency-disabled: false,
        current-stress-level: u0
      })
    )
    
    (ok true)
  )
)

(define-public (update-stress-threshold (habit-id (string-ascii 64)) (new-threshold uint))
  (let
    (
      (caller tx-sender)
      (habit-key { habit-id: habit-id, owner: caller })
      (habit-data (unwrap! (map-get? monitored-habits habit-key) err-not-found))
    )
    (asserts! (<= new-threshold u100) err-invalid-threshold)
    (asserts! (> new-threshold u0) err-invalid-threshold)
    
    (map-set monitored-habits
      habit-key
      (merge habit-data { stress-threshold: new-threshold })
    )
    
    (ok true)
  )
)

(define-public (set-user-base-threshold (threshold uint))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (<= threshold u100) err-invalid-threshold)
    (asserts! (> threshold u0) err-invalid-threshold)
    
    (initialize-user-profile caller)
    
    (let
      (
        (profile (unwrap! (map-get? user-stress-profile { user: caller }) err-not-found))
      )
      (map-set user-stress-profile
        { user: caller }
        (merge profile { base-threshold: threshold })
      )
      
      (ok true)
    )
  )
)

;; Read-only functions
(define-read-only (is-habit-active (habit-id (string-ascii 64)) (owner principal))
  (let
    (
      (habit-key { habit-id: habit-id, owner: owner })
      (habit-data (unwrap! (map-get? monitored-habits habit-key) err-not-found))
    )
    (ok (get is-active habit-data))
  )
)

(define-read-only (get-habit-details (habit-id (string-ascii 64)) (owner principal))
  (ok (unwrap! (map-get? monitored-habits { habit-id: habit-id, owner: owner }) err-not-found))
)

(define-read-only (get-current-stress-level (habit-id (string-ascii 64)) (owner principal))
  (let
    (
      (habit-data (unwrap! (map-get? monitored-habits { habit-id: habit-id, owner: owner }) err-not-found))
    )
    (ok (get current-stress-level habit-data))
  )
)

(define-read-only (get-stress-threshold (habit-id (string-ascii 64)) (owner principal))
  (let
    (
      (habit-data (unwrap! (map-get? monitored-habits { habit-id: habit-id, owner: owner }) err-not-found))
    )
    (ok (get stress-threshold habit-data))
  )
)

(define-read-only (is-emergency-disabled (habit-id (string-ascii 64)) (owner principal))
  (let
    (
      (habit-data (unwrap! (map-get? monitored-habits { habit-id: habit-id, owner: owner }) err-not-found))
    )
    (ok (get emergency-disabled habit-data))
  )
)

(define-read-only (get-total-triggers (habit-id (string-ascii 64)) (owner principal))
  (let
    (
      (habit-data (unwrap! (map-get? monitored-habits { habit-id: habit-id, owner: owner }) err-not-found))
    )
    (ok (get total-triggers habit-data))
  )
)

(define-read-only (get-user-stress-profile (user principal))
  (ok (map-get? user-stress-profile { user: user }))
)

(define-read-only (get-total-habits-monitored)
  (ok (var-get total-habits-monitored))
)

(define-read-only (get-total-emergency-triggers)
  (ok (var-get total-emergency-triggers))
)

(define-read-only (get-trigger-log (habit-id (string-ascii 64)) (owner principal) (stacks-block-height-query uint))
  (ok (map-get? emergency-trigger-log { habit-id: habit-id, owner: owner, stacks-block-height: stacks-block-height-query }))
)

(define-read-only (get-global-kill-switch-status)
  (ok (var-get global-kill-switch-active))
)

;; title: kill-switch-for-overwhelm
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

