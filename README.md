# CredentialVote

A professional validation platform for skill certification and competency recognition built on the Stacks blockchain using Clarity smart contracts.

## Description

CredentialVote is a decentralized platform that enables professionals to submit credentials for validation by verified peers, creating a trustless system for competency recognition and skill certification. The platform uses a peer-review mechanism where registered validators vote on submitted credentials, with reputation-based incentives to ensure quality and accuracy.

## Features

- **Decentralized Credential Validation**: Submit professional credentials for peer review
- **Validator Network**: Register as a validator to participate in the credential review process
- **Reputation System**: Validators earn reputation based on the accuracy of their votes
- **Automated Finalization**: Credentials are automatically approved or rejected based on validator consensus
- **Evidence-Based**: Support for cryptographic evidence hashes to verify credential authenticity
- **Skill Categorization**: Organize credentials by skill categories and specific skill names
- **Transparent Voting**: All votes are recorded on-chain for transparency and auditability

## Technical Specifications

- **Blockchain**: Stacks (STX)
- **Smart Contract Language**: Clarity v2
- **Epoch**: 2.5
- **Minimum Votes Required**: 3 votes per credential
- **Initial Validator Reputation**: 100 points
- **Maximum Credentials per User**: 100

## Project Structure

```
CredentialVote/
├── README.md
└── CredentialVote_contract/
    ├── contracts/
    │   └── CredentialVote.clar          # Main smart contract
    ├── tests/
    │   └── CredentialVote.test.ts       # Unit tests
    ├── settings/
    │   ├── Devnet.toml                  # Development network settings
    │   ├── Testnet.toml                 # Testnet settings
    │   └── Mainnet.toml                 # Mainnet settings
    ├── Clarinet.toml                    # Clarinet configuration
    ├── package.json                     # Node.js dependencies
    ├── tsconfig.json                    # TypeScript configuration
    └── vitest.config.js                 # Testing configuration
```

## Installation

### Prerequisites

- [Clarinet](https://docs.hiro.so/clarinet) - Stacks smart contract development tool
- [Node.js](https://nodejs.org/) (v16 or higher)
- [Git](https://git-scm.com/)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd CredentialVote
```

2. Navigate to the contract directory:
```bash
cd CredentialVote_contract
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

### Register as a Validator

```clarity
(contract-call? .CredentialVote register-validator)
```

### Submit a Credential

```clarity
(contract-call? .CredentialVote submit-credential
  "Software Development"
  "React.js Expert"
  "sha256:abc123def456..."
  "Certified React.js developer with 5+ years experience")
```

### Vote on a Credential

```clarity
;; Approve a credential
(contract-call? .CredentialVote vote-on-credential u1 true)

;; Reject a credential
(contract-call? .CredentialVote vote-on-credential u1 false)
```

### Query Credential Information

```clarity
;; Get credential details
(contract-call? .CredentialVote get-credential u1)

;; Get credential statistics
(contract-call? .CredentialVote get-credential-stats u1)
```

## Contract Functions

### Public Functions

#### `register-validator()`
Registers the caller as a validator in the network.
- **Returns**: `(response bool uint)`
- **Errors**: `ERR-ALREADY-VALIDATOR` if already registered

#### `deactivate-validator()`
Deactivates the caller's validator status.
- **Returns**: `(response bool uint)`
- **Errors**: `ERR-VALIDATOR-NOT-FOUND`, `ERR-VALIDATOR-NOT-ACTIVE`

#### `submit-credential(skill-category, skill-name, evidence-hash, description)`
Submits a new credential for validation.
- **Parameters**:
  - `skill-category`: string-ascii 50 - Category of the skill
  - `skill-name`: string-ascii 100 - Specific name of the skill
  - `evidence-hash`: string-ascii 64 - Cryptographic hash of evidence
  - `description`: string-ascii 500 - Detailed description of the credential
- **Returns**: `(response uint uint)` - Returns the credential ID
- **Errors**: Various validation errors

#### `vote-on-credential(credential-id, approve)`
Allows validators to vote on pending credentials.
- **Parameters**:
  - `credential-id`: uint - ID of the credential to vote on
  - `approve`: bool - true to approve, false to reject
- **Returns**: `(response bool uint)`
- **Errors**: `ERR-VALIDATOR-NOT-FOUND`, `ERR-ALREADY-VOTED`, etc.

#### `admin-finalize-credential(credential-id, final-status)`
Emergency function for contract owner to manually finalize credentials.
- **Parameters**:
  - `credential-id`: uint - ID of the credential
  - `final-status`: uint - Final status (2 = approved, 3 = rejected)
- **Access**: Contract owner only
- **Returns**: `(response bool uint)`

### Read-Only Functions

#### `get-credential(credential-id)`
Retrieves complete credential information.
- **Returns**: `(optional {issuer: principal, skill-category: string-ascii, ...})`

#### `get-validator(validator)`
Retrieves validator information and statistics.
- **Returns**: `(optional {is-active: bool, reputation: uint, ...})`

#### `get-vote(credential-id, validator)`
Retrieves a specific validator's vote for a credential.
- **Returns**: `(optional {vote: bool, block-height: uint})`

#### `get-user-credentials(user)`
Lists all credentials submitted by a user.
- **Returns**: `(optional (list 100 uint))`

#### `get-credential-stats(credential-id)`
Provides voting statistics and status for a credential.
- **Returns**: `(optional {total-votes: uint, approval-ratio: uint, ...})`

#### `can-finalize-credential(credential-id)`
Checks if a credential has enough votes for finalization.
- **Returns**: `bool`

## Constants and Error Codes

### Status Constants
- `STATUS-PENDING`: 1 - Credential is pending validation
- `STATUS-APPROVED`: 2 - Credential has been approved
- `STATUS-REJECTED`: 3 - Credential has been rejected

### Error Constants
- `ERR-NOT-AUTHORIZED`: 100 - Caller not authorized for action
- `ERR-CREDENTIAL-NOT-FOUND`: 101 - Credential does not exist
- `ERR-ALREADY-VOTED`: 102 - Validator has already voted
- `ERR-VALIDATOR-NOT-FOUND`: 103 - Validator not registered
- `ERR-CREDENTIAL-ALREADY-FINALIZED`: 104 - Credential already finalized
- `ERR-INSUFFICIENT-VOTES`: 105 - Not enough votes for finalization
- `ERR-VALIDATOR-NOT-ACTIVE`: 106 - Validator is inactive
- `ERR-ALREADY-VALIDATOR`: 107 - Already registered as validator
- `ERR-INVALID-STATUS`: 108 - Invalid status provided

## Deployment Guide

### Development Environment (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .CredentialVote register-validator)
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`
2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`
2. Ensure thorough testing on testnet
3. Deploy using Clarinet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

## Development

### Running Tests

```bash
# Run all tests
npm test

# Run tests with coverage report
npm run test:report

# Watch mode for development
npm run test:watch
```

### Testing Framework

The project uses Vitest with Clarinet SDK for comprehensive testing:
- Unit tests for all public functions
- Integration tests for complete workflows
- Error condition testing
- Gas cost analysis

## Security Notes

### Validator Integrity
- Validators start with a reputation of 100 points
- Reputation is adjusted based on voting accuracy
- Inactive validators cannot participate in voting
- Minimum of 3 votes required for credential finalization

### Access Control
- Only registered, active validators can vote
- Contract owner has emergency finalization powers
- Users can only submit credentials, not vote on their own

### Data Integrity
- All credential evidence is hashed for immutability
- Votes are recorded with block height for temporal tracking
- Status changes are permanent once finalized

### Known Limitations
- Reputation update mechanism is simplified in current version
- Maximum 100 credentials per user (can be extended)
- No slashing mechanism for malicious validators

## Contributing

1. Fork the repository
2. Create a feature branch
3. Write comprehensive tests
4. Ensure all tests pass
5. Submit a pull request

## License

This project is licensed under the ISC License - see the package.json file for details.

## Support

For questions, issues, or contributions, please refer to the project's issue tracker or documentation.