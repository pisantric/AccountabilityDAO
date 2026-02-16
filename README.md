# AccountabilityDAO

A decentralized autonomous organization (DAO) smart contract for ecological accountability, enabling communities to vote on regenerative initiatives, track sustainable practice adoption, benchmark collective progress, and distribute reward tokens to participants.

## Overview

AccountabilityDAO is a Clarity smart contract built for the Stacks blockchain that facilitates community-driven environmental action through transparent governance, peer verification, and token-based incentives. The contract enables users to propose sustainable practices, vote on regenerative initiatives, verify peer commitments, and earn accountability tokens for participation.

## Features

### User Registration and Onboarding
- Register participants in the accountability ecosystem
- Receive 100 initial accountability tokens upon registration
- Track individual participation metrics and impact scores

### Sustainable Practice Management
- Create and catalog sustainable practices with impact scores
- Track practice adoption by community members
- Deactivate or modify existing practices
- Associate practices with governance proposals

### Peer Verification System
- Verify other users' practice adoption commitments
- Earn verification rewards (5 tokens for verifiers, 10 tokens for verified users)
- Build trust through community validation
- Track verification counts and impact points per adoption

### Governance and Voting
- Create proposals for regenerative initiatives
- Vote on proposals during 7-day voting periods (1008 blocks)
- Simple majority decision making
- Earn 5 tokens per vote cast
- Execute passed proposals with automatic rewards

### Token Rewards and Incentives
- Fungible accountability tokens for participation tracking
- Registration bonus: 100 tokens
- Practice adoption rewards based on impact scores
- Voting participation: 5 tokens per vote
- Peer verification: 5 tokens (verifier) + 10 tokens (verified)
- Successful proposal execution: 50 tokens for proposer
- Owner-distributed benchmark bonus rewards

### Collective Benchmarking
- Record milestone snapshots of community progress
- Track total participants, practices, and impact points
- Monitor token distribution metrics
- Calculate average impact per user

### User Statistics
- Total impact points accumulated
- Number of practices adopted
- Proposals created count
- Votes cast count
- Total tokens earned
- Registration timestamp

## Technical Specifications

### Blockchain Platform
- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 3
- **Epoch**: Latest

### Smart Contract Details
- **Contract Name**: AccountabilityDAO
- **Version**: 1.0.0
- **Token**: accountability-token (fungible token)
- **Voting Period**: 1008 blocks (~7 days at ~10 min/block)
- **Initial Rewards Pool**: 1,000,000 tokens

### Error Codes
- `u100`: Owner-only operation
- `u101`: Resource not found
- `u102`: Already voted on proposal
- `u103`: Proposal voting period closed
- `u104`: Proposal still active (cannot execute)
- `u105`: Insufficient token balance
- `u106`: Unauthorized operation
- `u107`: Invalid or inactive practice
- `u108`: User already registered

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- Node.js and npm (for testing and deployment scripts)
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd AccountabilityDAO
```

2. Navigate to the contract directory:
```bash
cd AccountabilityDAO_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the contract compiles:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Register as a User

```clarity
(contract-call? .AccountabilityDAO register-user)
;; Returns: (ok true)
;; User receives 100 accountability tokens
```

### Create a Sustainable Practice

```clarity
(contract-call? .AccountabilityDAO create-practice
  "Composting"
  "Divert organic waste from landfills through home composting"
  u50)
;; Returns: (ok practice-id)
```

### Adopt a Practice

```clarity
(contract-call? .AccountabilityDAO adopt-practice u0)
;; Returns: (ok true)
;; User earns tokens equal to the practice's impact score
```

### Verify Another User's Practice

```clarity
(contract-call? .AccountabilityDAO verify-practice-adoption
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
  u0)
;; Returns: (ok true)
;; Verifier earns 5 tokens, verified user earns 10 tokens
```

### Create a Proposal

```clarity
(contract-call? .AccountabilityDAO create-proposal
  "Community Solar Array"
  "Install solar panels on community center for renewable energy generation"
  u0)
;; Returns: (ok proposal-id)
```

### Vote on a Proposal

```clarity
(contract-call? .AccountabilityDAO vote-on-proposal u0 true)
;; Returns: (ok true)
;; Voter earns 5 tokens for participation
```

### Execute a Proposal

```clarity
(contract-call? .AccountabilityDAO execute-proposal u0)
;; Returns: (ok { passed: true/false })
;; If passed, proposer receives 50 bonus tokens
```

### Query User Statistics

```clarity
(contract-call? .AccountabilityDAO get-user-stats
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
;; Returns: (ok (some { total-impact-points, practices-adopted, ... }))
```

### Check Token Balance

```clarity
(contract-call? .AccountabilityDAO get-balance
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
;; Returns: (ok balance-amount)
```

## Contract Functions Documentation

### Public Functions

#### User Management

**register-user**
- Description: Register a new user in the DAO
- Parameters: None
- Returns: `(ok true)` on success
- Rewards: 100 accountability tokens
- Error: `err-already-registered` if user already exists

#### Practice Management

**create-practice**
- Description: Create a new sustainable practice
- Parameters:
  - `name` (string-ascii 100): Practice name
  - `description` (string-ascii 500): Practice description
  - `impact-score` (uint): Environmental impact score
- Returns: `(ok practice-id)`
- Updates: Increments user's proposals-created count

**adopt-practice**
- Description: Adopt a sustainable practice
- Parameters:
  - `practice-id` (uint): ID of the practice to adopt
- Returns: `(ok true)`
- Rewards: Tokens equal to practice impact score
- Error: `err-not-found`, `err-invalid-practice`

**verify-practice-adoption**
- Description: Verify another user's practice adoption
- Parameters:
  - `target-user` (principal): User to verify
  - `practice-id` (uint): Practice being verified
- Returns: `(ok true)`
- Rewards: 5 tokens to verifier, 10 tokens to verified user
- Error: `err-not-found`, `err-unauthorized` (cannot verify self)

#### Governance

**create-proposal**
- Description: Create a new governance proposal
- Parameters:
  - `title` (string-ascii 100): Proposal title
  - `description` (string-ascii 500): Proposal description
  - `practice-id` (uint): Associated practice ID
- Returns: `(ok proposal-id)`
- Voting Period: 1008 blocks (~7 days)

**vote-on-proposal**
- Description: Cast a vote on an active proposal
- Parameters:
  - `proposal-id` (uint): ID of the proposal
  - `vote-for` (bool): true for support, false for oppose
- Returns: `(ok true)`
- Rewards: 5 tokens for voting
- Error: `err-already-voted`, `err-proposal-closed`

**execute-proposal**
- Description: Execute a proposal after voting period ends
- Parameters:
  - `proposal-id` (uint): ID of the proposal
- Returns: `(ok { passed: bool })`
- Rewards: 50 tokens to proposer if passed
- Error: `err-proposal-active`, `err-proposal-closed`

#### Benchmarking (Owner Only)

**record-benchmark**
- Description: Record a collective benchmark snapshot
- Parameters: None
- Returns: `(ok milestone-block-height)`
- Authorization: Contract owner only
- Error: `err-owner-only`

**distribute-benchmark-rewards**
- Description: Distribute bonus rewards based on benchmarks
- Parameters:
  - `user` (principal): Recipient address
  - `bonus-amount` (uint): Number of tokens to award
- Returns: `(ok true)`
- Authorization: Contract owner only
- Error: `err-owner-only`

### Read-Only Functions

**get-practice**
- Parameters: `practice-id` (uint)
- Returns: Practice details or none

**get-practice-adoption**
- Parameters: `user` (principal), `practice-id` (uint)
- Returns: Adoption details or none

**get-proposal**
- Parameters: `proposal-id` (uint)
- Returns: Proposal details or none

**get-user-stats**
- Parameters: `user` (principal)
- Returns: User statistics or none

**get-benchmark**
- Parameters: `milestone` (uint)
- Returns: Benchmark data for specified block height

**get-balance**
- Parameters: `user` (principal)
- Returns: User's accountability token balance

**get-total-supply**
- Parameters: None
- Returns: Total supply of accountability tokens

**get-proposal-count**
- Parameters: None
- Returns: Current number of proposals

**get-practice-count**
- Parameters: None
- Returns: Current number of practices

**has-voted**
- Parameters: `proposal-id` (uint), `voter` (principal)
- Returns: Boolean indicating if user voted

## Deployment Guide

### Testnet Deployment

1. Configure your Stacks wallet in the Clarinet settings:
```bash
clarinet integrate
```

2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

3. Note the contract address for interaction.

### Mainnet Deployment

1. Review and test thoroughly on testnet first.

2. Update configuration in `settings/Mainnet.toml` if needed.

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify contract deployment on a Stacks explorer.

### Post-Deployment

1. Initialize the rewards pool if needed.
2. Register as contract owner.
3. Create initial sustainable practices.
4. Communicate contract address to community members.

## Security Notes

### Access Control
- Contract owner has exclusive access to benchmark recording and bonus reward distribution
- Users can only verify practice adoptions of other users, not themselves
- Proposals cannot be executed until voting period ends
- Users cannot vote twice on the same proposal

### Economic Security
- Initial registration provides 100 tokens to bootstrap participation
- Token rewards are minted on-demand (uncapped supply)
- Rewards pool tracking via `total-tokens-distributed` variable
- Impact scores should be carefully calibrated to prevent gaming

### Best Practices
- Verify practice impact scores are reasonable before adoption
- Monitor token distribution to ensure sustainable tokenomics
- Regularly record benchmarks to track ecosystem health
- Encourage peer verification to build trust
- Set voting periods appropriate for community size and engagement

### Known Limitations
- Benchmark recording aggregation is simplified (marked for production enhancement)
- No mechanism to remove or slash malicious actors
- Impact scores are set by practice creators (requires community governance)
- No built-in token burning or deflation mechanism
- Verification system relies on community honesty

### Audit Recommendations
- Conduct formal security audit before mainnet deployment
- Test all edge cases in voting and proposal execution
- Verify token minting and distribution logic
- Review access control patterns
- Test concurrent operations and reentrancy scenarios
- Validate arithmetic operations for overflow/underflow

## Development

### Project Structure
```
AccountabilityDAO/
├── README.md
└── AccountabilityDAO_contract/
    ├── contracts/
    │   └── AccountabilityDAO.clar
    ├── settings/
    │   ├── Devnet.toml
    │   ├── Testnet.toml
    │   └── Mainnet.toml
    ├── Clarinet.toml
    ├── package.json
    └── tsconfig.json
```

### Testing

Create test files in `tests/` directory:
```clarity
;; Example test
(define-public (test-user-registration)
  (begin
    (try! (contract-call? .AccountabilityDAO register-user))
    (asserts! (is-eq (unwrap-panic
      (contract-call? .AccountabilityDAO get-balance tx-sender))
      u100) (err u1))
    (ok true)
  )
)
```

Run tests:
```bash
clarinet test
```

### Contributing

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with detailed description

## License

Please refer to the LICENSE file in the repository.

## Support

For questions, issues, or contributions, please open an issue in the repository or contact the development team.

## Acknowledgments

Built on the Stacks blockchain using Clarity smart contract language. Designed to support ecological accountability and regenerative practices through decentralized governance and transparent incentive mechanisms.
