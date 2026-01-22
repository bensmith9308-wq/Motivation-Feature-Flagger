## Overview

This PR introduces two core smart contracts for the Motivation Feature Flagger system, enabling decentralized behavioral change management on the Stacks blockchain.

## Changes

### New Contracts

#### 1. Gradual Rollout Engine (`gradual-rollout-engine.clar`)
A 262-line Clarity smart contract that manages progressive habit activation over configurable time periods.

**Key Features:**
- Progressive rollout mechanism that gradually activates habits from 0% to 100%
- Configurable duration (1-365 days) for habit ramping
- Real-time percentage calculation based on blockchain height
- Pause and resume functionality for habit management
- Per-user habit tracking and statistics
- Historical progress logging at block level

**Public Functions:**
- `enable-habit`: Initialize a new habit with specified duration
- `update-rollout-percentage`: Calculate and update current activation percentage
- `pause-habit`: Temporarily pause habit rollout
- `resume-habit`: Resume a paused habit

**Read-Only Functions:**
- `get-rollout-percentage`: Query current activation percentage
- `get-habit-details`: Retrieve complete habit information
- `is-habit-active`: Check if habit is currently active
- `is-habit-complete`: Check if rollout has reached 100%
- `get-user-habit-count`: Get total habits for a user
- `get-blocks-remaining`: Calculate blocks until completion

#### 2. Kill Switch for Overwhelm (`kill-switch-for-overwhelm.clar`)
A 357-line Clarity smart contract providing emergency controls for stress-based habit management.

**Key Features:**
- Stress threshold monitoring (0-100 scale)
- Automatic emergency disable when thresholds are exceeded
- Manual emergency kill switch activation
- Per-habit configurable stress thresholds
- User-level stress profile management
- Comprehensive trigger logging and history
- Reactivation controls for recovery

**Public Functions:**
- `register-habit`: Register a habit with stress threshold
- `update-stress-level`: Update stress and trigger emergency disable if needed
- `emergency-disable`: Manually trigger emergency shutdown
- `reactivate-habit`: Re-enable a disabled habit
- `update-stress-threshold`: Adjust threshold values
- `set-user-base-threshold`: Set user-wide default threshold

**Read-Only Functions:**
- `is-habit-active`: Check habit status
- `get-habit-details`: Retrieve habit configuration
- `get-current-stress-level`: Query current stress value
- `get-stress-threshold`: Get configured threshold
- `is-emergency-disabled`: Check if emergency mode was triggered
- `get-total-triggers`: Count emergency activations
- `get-user-stress-profile`: Retrieve user stress configuration

### Technical Implementation

**Data Structures:**
- Multi-key maps for habit storage indexed by (habit-id, owner)
- User profile maps for per-user configurations
- Historical logging maps for audit trails
- Data variables for global statistics

**Security Features:**
- User-scoped habit ownership (only owner can modify)
- No cross-contract dependencies
- Input validation on all public functions
- Comprehensive error handling with typed error codes

**Block Height Calculations:**
- Assumes ~144 blocks per day (10-minute block time)
- Percentage calculation: (blocks_elapsed / total_blocks) * 100
- Real-time progress updates based on current blockchain state

## Testing

All contracts pass `clarinet check` validation with only informational warnings about input sanitization (expected for user-provided habit IDs).

```
✔ 2 contracts checked
! 5 warnings detected (all related to unchecked string inputs - expected behavior)
```

## Contract Statistics

- **gradual-rollout-engine.clar**: 262 lines
- **kill-switch-for-overwhelm.clar**: 357 lines
- **Total**: 619 lines of production Clarity code

## Use Cases

1. **Personal Development**: Gradual habit formation with safety mechanisms
2. **Mental Health Support**: Stress-aware behavior change systems
3. **Productivity Optimization**: Progressive workload increases with overload protection
4. **Behavioral Research**: On-chain tracking of habit adoption curves
5. **Team Coordination**: Shared habit rollouts with individual safety controls

## Integration Points

Both contracts operate independently without cross-contract calls, allowing:
- Standalone deployment and testing
- Independent version upgrades
- Minimal attack surface
- Flexible integration patterns

Applications can combine both contracts to create comprehensive habit management systems with progressive rollout AND emergency safety controls.

## Deployment Considerations

- Contracts are stateful and maintain user data on-chain
- No admin privileges after deployment (fully decentralized)
- Gas costs scale linearly with number of habits per user
- Historical logs provide complete audit trails
- No external dependencies or oracles required

## Future Enhancements

Potential extensions (not included in this PR):
- Integration with external stress monitoring APIs
- Social features for team habit coordination
- Reward mechanisms for consistent habit maintenance
- Advanced analytics and visualization tools
- Mobile notifications via off-chain services
