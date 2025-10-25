# Rideshare Driver Cooperative

A driver-owned rideshare platform returning profits to drivers rather than external shareholders. This blockchain-based system features democratic governance, transparent algorithms, lower commission rates, driver benefits pool, rider safety with driver verification, dynamic pricing with surge caps, and local community focus.

## Overview

This project implements a cooperative rideshare platform on the Stacks blockchain using Clarity smart contracts. The system prioritizes driver autonomy, fair compensation, and transparent operations while maintaining high safety standards for riders.

## Core Principles

- **Driver Ownership**: Platform owned and controlled by driver-members
- **Profit Sharing**: Returns profits to drivers as patronage dividends
- **Democratic Governance**: Driver-members vote on policies and platform changes
- **Transparent Pricing**: Clear fare breakdowns showing driver earnings and platform fees
- **Fair Algorithms**: Ride matching that rotates opportunities rather than favoring top performers
- **Capped Surge Pricing**: Prevents exploitation during high demand periods
- **Driver Autonomy**: Respects driver preferences for ride types, locations, and riders
- **Instant Payouts**: Drivers receive earnings immediately after ride completion
- **Community Focus**: Local partnerships and targeted support over aggressive expansion

## Smart Contracts

### ride-matcher

The ride-matcher contract handles the core rideshare functionality:

- **Fair Ride Matching**: Matches riders with nearby available drivers using algorithms that rotate opportunities
- **Transparent Pricing**: Shows exact fare breakdown including driver earnings, platform fee, and surcharges
- **Surge Price Caps**: Limits surge pricing during high demand to prevent exploitation
- **Driver Preferences**: Honors driver preferences for ride types, locations, and rider ratings
- **Safety Features**: Provides rider information, vehicle details, ride tracking, and emergency contacts
- **Payment Processing**: Handles instant driver payouts after ride completion
- **Tipping System**: Enables tipping with full amount going directly to driver

### cooperative-governance

The cooperative-governance contract manages the democratic and cooperative aspects:

- **Democratic Voting**: Driver-members vote on platform policies, commission rates, and features
- **Profit Distribution**: Distributes platform profits as patronage dividends based on rides completed
- **Benefits Management**: Manages driver benefits including health insurance, vehicle maintenance, and emergency support
- **Safety Monitoring**: Implements driver verification and continuous safety monitoring
- **Driver Support**: Provides human assistance and appeals process for disputes
- **Professional Development**: Facilitates driver training and skill development
- **Community Engagement**: Focuses on local communities with targeted marketing and partnerships

## Features

### For Drivers

- Democratic control over platform decisions
- Lower commission rates than traditional platforms
- Profit sharing based on participation
- Instant payouts after each ride
- Full tip retention
- Control over ride preferences
- Access to benefits pool
- Training and development opportunities
- Human support and fair appeals process

### For Riders

- Transparent pricing with clear breakdowns
- Capped surge pricing for fairness
- Driver information and vehicle details
- Ride tracking and emergency contacts
- Support for local driver communities
- Quality service through driver development programs

## Technology Stack

- **Blockchain**: Stacks blockchain
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Version Control**: Git/GitHub

## Getting Started

### Prerequisites

- Clarinet installed
- Node.js and npm
- Git

### Installation

```bash
git clone https://github.com/JacobEvans675/rideshare-driver-cooperative.git
cd rideshare-driver-cooperative
npm install
```

### Running Tests

```bash
clarinet test
```

### Checking Contracts

```bash
clarinet check
```

## Project Structure

```
rideshare-driver-cooperative/
├── contracts/
│   ├── ride-matcher.clar
│   └── cooperative-governance.clar
├── tests/
├── settings/
├── Clarinet.toml
├── package.json
└── README.md
```

## Development

The project follows a branch-based workflow:

- **main**: Production-ready code and documentation
- **development**: Active development and new features

## Contributing

As a cooperative platform, we welcome contributions from driver-members and the community. Please follow the democratic governance process for major changes.

## License

This project is part of a driver-owned cooperative. Please contact the cooperative governance board for licensing details.

## Contact

For questions, support, or to join the cooperative, please reach out through our community channels.

## Roadmap

- Phase 1: Core ride matching and payment processing
- Phase 2: Governance implementation and voting mechanisms
- Phase 3: Benefits management and distribution
- Phase 4: Advanced features and community tools
- Phase 5: Multi-market expansion with local focus

## Values

We believe that those who create value should benefit from it. By building a driver-owned platform, we ensure that the people doing the work have control over their working conditions, fair compensation, and a voice in how the platform operates.
