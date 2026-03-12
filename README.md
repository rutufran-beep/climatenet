ClimateNet is a decentralized climate data oracle system built on the Stacks blockchain using Clarity smart contracts. It provides real-time verified emissions data, enabling transparent tracking and verification of carbon emissions, renewable energy production, and environmental metrics.

## Purpose

This oracle system allows authorized data providers to submit verified climate data that can be consumed by other applications, creating a trustworthy foundation for carbon credit systems, environmental compliance tracking, and sustainability initiatives.

## Core Features

- **Emissions Data Tracking**: Record and verify carbon emissions data from various sources
- **Data Provider Authorization**: Role-based access control for trusted data providers
- **Data Verification**: Multi-source verification mechanism for data integrity
- **Historical Records**: Immutable historical climate data storage
- **Query Interface**: Standardized interface for retrieving climate metrics
- **Staking Mechanism**: Provider reputation system through staking
- **Data Flagging**: Community-driven data quality control

## Contract Architecture

### Data Structures

- **Emissions Records**: Timestamped emissions data with source verification
- **Provider Registry**: Authorized data provider management
- **Verification Logs**: Multi-provider verification tracking
- **Stake Management**: Provider stake and reputation tracking

### Key Functions

- Provider registration and authorization
- Emissions data submission
- Data verification workflows
- Historical data queries
- Stake management
- Data flagging and dispute resolution

## Getting Started

### Prerequisites

- Clarinet CLI installed
- Node.js and npm
- Basic understanding of Clarity smart contracts

### Installation

```bash
cd climatenet
npm install
```

### Running Checks

```bash
clarinet check
```

### Testing

```bash
clarinet test
```

## Usage Examples

### Register as Data Provider

Data providers must be authorized by the contract owner and stake tokens to participate.

### Submit Emissions Data

Authorized providers submit verified emissions data with source identifiers and timestamps.

### Query Climate Data

Applications can query historical and current emissions data for specific sources and time ranges.

## Contract Functions

### Administrative Functions
- `initialize-contract`: Set up initial contract parameters
- `authorize-provider`: Grant provider permissions
- `revoke-provider`: Remove provider authorization

### Provider Functions
- `register-provider`: Register as a data provider with stake
- `submit-emissions-data`: Submit verified emissions readings
- `verify-data`: Verify another provider's data submission
- `withdraw-stake`: Withdraw stake after cooldown period

### Query Functions
- `get-emissions-data`: Retrieve specific emissions records
- `get-provider-info`: Get provider details and reputation
- `get-verification-count`: Check data verification status
- `get-latest-data`: Retrieve most recent emissions data

## Data Integrity

All submissions are permanently recorded on-chain with:
- Provider identity
- Timestamp
- Source identifier
- Verification count
- Flagging status

## Security Considerations

- Only authorized providers can submit data
- Staking mechanism incentivizes accurate reporting
- Multi-provider verification prevents single-source manipulation
- Time-locked stake withdrawals prevent hit-and-run attacks

## License

MIT License

## Contributing

This is a demonstration project showing climate data oracle capabilities on Stacks blockchain.
