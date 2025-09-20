# PropertyVote

PropertyVote is a homeowner democracy platform for community rules and neighborhood governance built on the Stacks blockchain. This smart contract enables homeowners to register, create proposals, and vote on community decisions with stake-weighted voting and quorum requirements.

## Features

- **Homeowner Registration**: Secure registration system with minimum stake requirements
- **Proposal Creation**: Create governance proposals with titles, descriptions, and categories
- **Stake-Weighted Voting**: Voting power proportional to STX stake held by homeowners
- **Quorum Requirements**: 25% participation threshold for valid proposals
- **Time-Limited Voting**: 1-week voting periods (1440 blocks)
- **Automatic Proposal Finalization**: Democratic resolution based on majority and quorum
- **Administrative Controls**: Contract owner can deactivate problematic homeowners

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 2
- **Epoch**: 2.5
- **Minimum Stake**: 0.1 STX (100,000 microSTX)
- **Voting Period**: 1440 blocks (~1 week)
- **Quorum Threshold**: 25% of registered homeowners

## Installation

### Prerequisites

- [Clarinet](https://docs.hiro.so/clarinet) - Clarity smart contract development tool
- [Node.js](https://nodejs.org/) (v16 or higher)
- [Stacks CLI](https://docs.stacks.co/docs/write-smart-contracts/cli-wallet-quickstart)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd PropertyVote
```

2. Navigate to the contract directory:
```bash
cd PropertyVote_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests:
```bash
npm test
```

## Usage Examples

### Registering as a Homeowner

```clarity
;; Register with property address
(contract-call? .PropertyVote register-homeowner "123 Main Street, Anytown USA")
```

### Creating a Proposal

```clarity
;; Create a new governance proposal
(contract-call? .PropertyVote create-proposal
  "Install Speed Bumps"
  "Proposal to install speed bumps on residential streets to improve safety for children and pedestrians"
  "Safety")
```

### Voting on a Proposal

```clarity
;; Vote yes on proposal #1
(contract-call? .PropertyVote vote-on-proposal u1 true)

;; Vote no on proposal #2
(contract-call? .PropertyVote vote-on-proposal u2 false)
```

### Finalizing a Proposal

```clarity
;; Finalize proposal after voting period ends
(contract-call? .PropertyVote finalize-proposal u1)
```

## Contract Functions

### Public Functions

#### `register-homeowner`
```clarity
(register-homeowner (property-address (string-ascii 200))) -> (response bool uint)
```
Registers a new homeowner with their property address. Requires minimum stake of 0.1 STX.

#### `create-proposal`
```clarity
(create-proposal (title (string-ascii 100)) (description (string-ascii 500)) (category (string-ascii 50))) -> (response uint uint)
```
Creates a new governance proposal. Only registered homeowners can create proposals.

#### `vote-on-proposal`
```clarity
(vote-on-proposal (proposal-id uint) (vote-yes bool)) -> (response bool uint)
```
Submits a vote on an active proposal. Voting power is weighted by the homeowner's STX stake.

#### `finalize-proposal`
```clarity
(finalize-proposal (proposal-id uint)) -> (response bool uint)
```
Finalizes a proposal after the voting period ends. Can be called by anyone.

#### `deactivate-homeowner`
```clarity
(deactivate-homeowner (homeowner principal)) -> (response bool uint)
```
Deactivates a homeowner account. Only callable by the contract owner.

### Read-Only Functions

#### `is-registered-homeowner`
```clarity
(is-registered-homeowner (homeowner principal)) -> bool
```
Checks if a principal is a registered and active homeowner.

#### `get-homeowner-info`
```clarity
(get-homeowner-info (homeowner principal)) -> (optional {registered-at: uint, stake: uint, property-address: (string-ascii 200), active: bool})
```
Returns detailed information about a homeowner.

#### `get-proposal-info`
```clarity
(get-proposal-info (proposal-id uint)) -> (optional proposal-data)
```
Returns complete information about a specific proposal.

#### `get-vote-info`
```clarity
(get-vote-info (proposal-id uint) (voter principal)) -> (optional vote-data)
```
Returns voting information for a specific voter on a proposal.

#### `has-quorum`
```clarity
(has-quorum (proposal-id uint)) -> bool
```
Checks if a proposal has reached the required quorum threshold.

#### `get-proposal-results`
```clarity
(get-proposal-results (proposal-id uint)) -> (optional result-data)
```
Returns comprehensive voting results for a proposal.

## Deployment Guide

### Local Development

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy and test contracts in the REPL environment

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

## Security Considerations

### Access Controls
- Only registered homeowners can create proposals and vote
- Only the contract owner can deactivate homeowners
- Stake requirements prevent spam and ensure commitment

### Voting Integrity
- One vote per homeowner per proposal
- Stake-weighted voting prevents Sybil attacks
- Time-limited voting periods ensure timely decisions
- Quorum requirements ensure community participation

### Data Validation
- Property addresses limited to 200 ASCII characters
- Proposal titles limited to 100 ASCII characters
- Proposal descriptions limited to 500 ASCII characters
- Category names limited to 50 ASCII characters

### Known Limitations
- Stake is measured at registration time, not voting time
- No mechanism for homeowner stake updates
- No proposal amendment or withdrawal mechanism
- Fixed voting periods cannot be customized per proposal

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 401 | `ERR-UNAUTHORIZED` | Caller lacks required permissions |
| 402 | `ERR-ALREADY-REGISTERED` | Homeowner already registered |
| 403 | `ERR-NOT-REGISTERED` | Homeowner not registered or inactive |
| 404 | `ERR-PROPOSAL-NOT-FOUND` | Invalid proposal ID |
| 405 | `ERR-VOTING-CLOSED` | Voting period ended or not started |
| 406 | `ERR-ALREADY-VOTED` | Homeowner already voted on proposal |
| 407 | `ERR-INVALID-PROPOSAL` | Proposal already executed |
| 408 | `ERR-INSUFFICIENT-STAKE` | Below minimum stake requirement |

## Development

### Running Tests

```bash
npm test                # Run all tests
npm run test:watch      # Watch mode for development
npm run test:report     # Generate coverage report
```

### Project Structure

```
PropertyVote_contract/
├── contracts/
│   └── PropertyVote.clar     # Main contract
├── tests/
│   └── PropertyVote.test.ts  # Test suite
├── settings/
│   ├── Devnet.toml          # Local development config
│   ├── Testnet.toml         # Testnet config
│   └── Mainnet.toml         # Mainnet config
├── Clarinet.toml            # Project configuration
└── package.json             # Dependencies and scripts
```

## License

This project is licensed under the ISC License.

## Contributing

1. Fork the repository
2. Create a feature branch
3. Add tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## Support

For questions or issues, please open an issue in the repository or contact the development team.