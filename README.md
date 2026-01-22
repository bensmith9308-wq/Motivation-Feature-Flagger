# Motivation Feature Flagger

A behavioral change management system built on Stacks blockchain using Clarity smart contracts. This project enables gradual rollout of new habits and provides emergency controls to manage cognitive overwhelm.

## Overview

Motivation Feature Flagger provides a decentralized framework for managing behavioral changes through feature flags. It allows users to introduce new habits progressively while maintaining the ability to instantly disable them when stress levels spike.

## Architecture

The system consists of two core smart contracts:

### 1. Gradual Rollout Engine
Ships behavioral changes behind toggles and gradually ramps new habits to 100% adoption over a 2-week period. This contract manages:
- Progressive habit activation schedules
- Percentage-based rollout tracking
- Time-based activation curves
- User-specific rollout states

### 2. Kill Switch for Overwhelm
Provides instant emergency controls to disable habits when stress indicators spike. Features include:
- Real-time stress monitoring integration
- Instant deactivation capabilities
- Threshold-based trigger mechanisms
- Recovery state management

## Features

- **Decentralized Control**: All habit state is managed on-chain with transparent logic
- **Progressive Activation**: Gradual rollout prevents overwhelming behavior changes
- **Emergency Safeguards**: Instant kill switches protect against stress overload
- **User Sovereignty**: Each user maintains complete control over their habit flags
- **Transparent Logic**: Open-source Clarity contracts ensure verifiable behavior

## Use Cases

- Personal habit formation with safety rails
- Behavioral therapy support systems
- Productivity optimization with stress awareness
- Team habit coordination with individual controls
- Research on incremental behavior change

## Technical Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Clarinet integrated testing suite

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity smart contracts
- Stacks wallet for deployment

### Installation

```bash
git clone https://github.com/bensmith9308-wq/Motivation-Feature-Flagger.git
cd Motivation-Feature-Flagger
clarinet check
```

### Running Tests

```bash
clarinet test
```

### Deployment

Deploy to testnet:
```bash
clarinet deploy --testnet
```

Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

## Contract Interactions

### Gradual Rollout Engine

Enable a new habit with 2-week rollout:
```clarity
(contract-call? .gradual-rollout-engine enable-habit "morning-meditation" u14)
```

Check current rollout percentage:
```clarity
(contract-call? .gradual-rollout-engine get-rollout-percentage "morning-meditation")
```

### Kill Switch for Overwhelm

Activate emergency kill switch:
```clarity
(contract-call? .kill-switch-for-overwhelm emergency-disable "morning-meditation")
```

Check if habit is active:
```clarity
(contract-call? .kill-switch-for-overwhelm is-habit-active "morning-meditation")
```

## Project Structure

```
Motivation-Feature-Flagger/
├── contracts/
│   ├── gradual-rollout-engine.clar
│   └── kill-switch-for-overwhelm.clar
├── tests/
│   ├── gradual-rollout-engine_test.ts
│   └── kill-switch-for-overwhelm_test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Security Considerations

- All habit state changes are user-initiated
- Emergency kill switches cannot be triggered by external parties
- No cross-contract dependencies to minimize attack surface
- Immutable rollout schedules prevent manipulation
- Stress thresholds are user-configurable

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

MIT License - See LICENSE file for details

## Acknowledgments

Built with Clarinet and the Stacks blockchain ecosystem.

## Contact

For questions and support, please open an issue on GitHub.
