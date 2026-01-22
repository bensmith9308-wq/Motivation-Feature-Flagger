;; Gradual Rollout Engine
;; Ramps a new habit to 100% over 2 weeks with progressive activation

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-percentage (err u103))
(define-constant err-invalid-duration (err u104))
(define-constant err-habit-inactive (err u105))
(define-constant err-unauthorized (err u106))

;; Data variables
(define-data-var total-habits uint u0)
(define-data-var total-active-rollouts uint u0)

;; Data maps
(define-map habits
  { habit-id: (string-ascii 64), owner: principal }
  {
    name: (string-ascii 128),
    start-block: uint,
    duration-days: uint,
    current-percentage: uint,
    is-active: bool,
    is-complete: bool,
    total-blocks: uint,
    created-at: uint
  }
)

(define-map user-habit-count
  { user: principal }
  { count: uint }
)

(define-map habit-progress-log
  { habit-id: (string-ascii 64), owner: principal, stacks-block-height: uint }
  { percentage: uint, timestamp: uint }
)

;; Private functions
(define-private (calculate-percentage (blocks-elapsed uint) (total-blocks uint))
  (if (>= blocks-elapsed total-blocks)
    u100
    (/ (* blocks-elapsed u100) total-blocks)
  )
)

(define-private (blocks-per-day)
  u144  ;; Approximately 144 blocks per day (10 min block time)
)

(define-private (calculate-total-blocks (duration-days uint))
  (* duration-days (blocks-per-day))
)

(define-private (increment-user-habit-count (user principal))
  (let
    (
      (current-count (default-to { count: u0 } (map-get? user-habit-count { user: user })))
    )
    (map-set user-habit-count
      { user: user }
      { count: (+ (get count current-count) u1) }
    )
  )
)

;; Public functions
(define-public (enable-habit (habit-id (string-ascii 64)) (duration-days uint))
  (let
    (
      (caller tx-sender)
      (habit-key { habit-id: habit-id, owner: caller })
    )
    (asserts! (> duration-days u0) err-invalid-duration)
    (asserts! (<= duration-days u365) err-invalid-duration)
    (asserts! (is-none (map-get? habits habit-key)) err-already-exists)
    
    (let
      (
        (total-blocks (calculate-total-blocks duration-days))
      )
      (map-set habits
        habit-key
        {
          name: habit-id,
          start-block: stacks-block-height,
          duration-days: duration-days,
          current-percentage: u0,
          is-active: true,
          is-complete: false,
          total-blocks: total-blocks,
          created-at: stacks-block-height
        }
      )
      
      (increment-user-habit-count caller)
      (var-set total-habits (+ (var-get total-habits) u1))
      (var-set total-active-rollouts (+ (var-get total-active-rollouts) u1))
      
      (ok true)
    )
  )
)

(define-public (update-rollout-percentage (habit-id (string-ascii 64)))
  (let
    (
      (caller tx-sender)
      (habit-key { habit-id: habit-id, owner: caller })
      (habit-data (unwrap! (map-get? habits habit-key) err-not-found))
    )
    (asserts! (get is-active habit-data) err-habit-inactive)
    
    (let
      (
        (blocks-elapsed (- stacks-block-height (get start-block habit-data)))
        (total-blocks (get total-blocks habit-data))
        (new-percentage (calculate-percentage blocks-elapsed total-blocks))
      )
      (map-set habits
        habit-key
        (merge habit-data {
          current-percentage: new-percentage,
          is-complete: (>= new-percentage u100)
        })
      )
      
      (map-set habit-progress-log
        { habit-id: habit-id, owner: caller, stacks-block-height: stacks-block-height }
        { percentage: new-percentage, timestamp: stacks-block-height }
      )
      
      (if (>= new-percentage u100)
        (var-set total-active-rollouts (- (var-get total-active-rollouts) u1))
        true
      )
      
      (ok new-percentage)
    )
  )
)

(define-public (pause-habit (habit-id (string-ascii 64)))
  (let
    (
      (caller tx-sender)
      (habit-key { habit-id: habit-id, owner: caller })
      (habit-data (unwrap! (map-get? habits habit-key) err-not-found))
    )
    (asserts! (get is-active habit-data) err-habit-inactive)
    
    (map-set habits
      habit-key
      (merge habit-data { is-active: false })
    )
    
    (var-set total-active-rollouts (- (var-get total-active-rollouts) u1))
    (ok true)
  )
)

(define-public (resume-habit (habit-id (string-ascii 64)))
  (let
    (
      (caller tx-sender)
      (habit-key { habit-id: habit-id, owner: caller })
      (habit-data (unwrap! (map-get? habits habit-key) err-not-found))
    )
    (asserts! (not (get is-active habit-data)) err-habit-inactive)
    (asserts! (not (get is-complete habit-data)) err-invalid-percentage)
    
    (map-set habits
      habit-key
      (merge habit-data { is-active: true })
    )
    
    (var-set total-active-rollouts (+ (var-get total-active-rollouts) u1))
    (ok true)
  )
)

;; Read-only functions
(define-read-only (get-rollout-percentage (habit-id (string-ascii 64)) (owner principal))
  (let
    (
      (habit-key { habit-id: habit-id, owner: owner })
      (habit-data (unwrap! (map-get? habits habit-key) err-not-found))
    )
    (let
      (
        (blocks-elapsed (- stacks-block-height (get start-block habit-data)))
        (total-blocks (get total-blocks habit-data))
      )
      (ok (calculate-percentage blocks-elapsed total-blocks))
    )
  )
)

(define-read-only (get-habit-details (habit-id (string-ascii 64)) (owner principal))
  (let
    (
      (habit-key { habit-id: habit-id, owner: owner })
    )
    (ok (unwrap! (map-get? habits habit-key) err-not-found))
  )
)

(define-read-only (is-habit-active (habit-id (string-ascii 64)) (owner principal))
  (let
    (
      (habit-key { habit-id: habit-id, owner: owner })
      (habit-data (unwrap! (map-get? habits habit-key) err-not-found))
    )
    (ok (get is-active habit-data))
  )
)

(define-read-only (is-habit-complete (habit-id (string-ascii 64)) (owner principal))
  (let
    (
      (habit-key { habit-id: habit-id, owner: owner })
      (habit-data (unwrap! (map-get? habits habit-key) err-not-found))
    )
    (ok (get is-complete habit-data))
  )
)

(define-read-only (get-user-habit-count (user principal))
  (ok (get count (default-to { count: u0 } (map-get? user-habit-count { user: user }))))
)

(define-read-only (get-total-habits)
  (ok (var-get total-habits))
)

(define-read-only (get-total-active-rollouts)
  (ok (var-get total-active-rollouts))
)

(define-read-only (get-blocks-remaining (habit-id (string-ascii 64)) (owner principal))
  (let
    (
      (habit-key { habit-id: habit-id, owner: owner })
      (habit-data (unwrap! (map-get? habits habit-key) err-not-found))
      (blocks-elapsed (- stacks-block-height (get start-block habit-data)))
      (total-blocks (get total-blocks habit-data))
    )
    (ok (if (>= blocks-elapsed total-blocks)
      u0
      (- total-blocks blocks-elapsed)
    ))
  )
)

(define-read-only (get-habit-progress-at-block (habit-id (string-ascii 64)) (owner principal) (stacks-block-height-query uint))
  (ok (map-get? habit-progress-log { habit-id: habit-id, owner: owner, stacks-block-height: stacks-block-height-query }))
)

;; title: gradual-rollout-engine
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

