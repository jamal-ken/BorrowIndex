# BorrowIndex

A decentralized capital lending reputation oracle for the Stacks blockchain that tracks participant creditworthiness, repayment history, and collateral management with immutable score updates.

## Overview

BorrowIndex is a Clarity smart contract that provides a transparent, immutable reputation system for lending participants on the Stacks blockchain. It enables lenders to assess borrower creditworthiness through on-chain credit scores, repayment history, and collateral tracking. Every credit score update is permanently recorded, creating an auditable trail of borrower behavior.

## Features

- **Credit Score Management**: Dynamic credit scoring system ranging from 0 to 1000, with initial scores set at 500
- **Participant Registration**: Self-service registration for borrowers and lenders
- **Collateral Tracking**: Deposit, lock, and manage collateral for loans
- **Loan Lifecycle Management**: Create loans, track repayments, and record defaults
- **Immutable Audit Trail**: Every credit score change is permanently recorded with timestamp and reason
- **Automated Score Updates**: Credit scores automatically adjust based on repayment behavior
- **Creditworthiness Analysis**: Calculate repayment rates and overall credit health
- **Transparent History**: View complete participant profiles and loan records

## Technical Specifications

### Blockchain
- **Platform**: Stacks Blockchain
- **Language**: Clarity
- **Clarity Version**: 3
- **Epoch**: Latest

### Contract Information
- **Contract Name**: BorrowIndex
- **Version**: 1.0.0
- **License**: Not specified

### Credit Score Parameters
- **Minimum Score**: 0
- **Maximum Score**: 1000
- **Initial Score**: 500
- **On-time Payment Bonus**: +50 points
- **Late Payment Penalty**: -30 points
- **Default Penalty**: -100 points

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js (for additional tooling)
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd BorrowIndex
```

2. Navigate to the contract directory:
```bash
cd BorrowIndex_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests with Clarinet:
```bash
clarinet test
```

5. Check contract syntax:
```bash
clarinet check
```

## Usage Examples

### Register as a Participant

```clarity
(contract-call? .BorrowIndex register-participant)
```

### Deposit Collateral

```clarity
(contract-call? .BorrowIndex deposit-collateral u1000000)
```

### Create a Loan

```clarity
(contract-call? .BorrowIndex create-loan
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; borrower
    u5000000                                       ;; loan amount
    u2000000                                       ;; collateral amount
    u10                                            ;; interest rate (basis points)
    u1000                                          ;; due date (block height)
)
```

### Repay a Loan

```clarity
(contract-call? .BorrowIndex repay-loan
    u0          ;; loan-id
    u5500000    ;; repayment amount (principal + interest)
)
```

### Check Credit Score

```clarity
(contract-call? .BorrowIndex get-credit-score
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
)
```

### View Participant Profile

```clarity
(contract-call? .BorrowIndex get-participant
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
)
```

### Get Creditworthiness Analysis

```clarity
(contract-call? .BorrowIndex get-creditworthiness
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
)
```

## Contract Functions Documentation

### Public Functions

#### `register-participant`
Registers a new participant in the system with an initial credit score of 500.

**Parameters**: None (uses tx-sender)

**Returns**: `(response bool uint)`

**Errors**:
- `ERR_PARTICIPANT_ALREADY_EXISTS (u102)`: Participant already registered

---

#### `deposit-collateral`
Deposits collateral into the participant's account.

**Parameters**:
- `amount` (uint): Amount of collateral to deposit

**Returns**: `(response bool uint)`

**Errors**:
- `ERR_INVALID_AMOUNT (u104)`: Amount must be greater than 0
- `ERR_PARTICIPANT_NOT_FOUND (u101)`: Participant must be registered first

---

#### `create-loan`
Creates a new loan record and locks borrower's collateral.

**Parameters**:
- `borrower` (principal): Borrower's address
- `amount` (uint): Loan amount
- `collateral-amount` (uint): Amount of collateral to lock
- `interest-rate` (uint): Interest rate in basis points
- `due-date` (uint): Due date as block height

**Returns**: `(response uint uint)` - Returns loan ID on success

**Errors**:
- `ERR_PARTICIPANT_NOT_FOUND (u101)`: Borrower not registered
- `ERR_INVALID_AMOUNT (u104)`: Amount must be greater than 0
- `ERR_COLLATERAL_INSUFFICIENT (u107)`: Insufficient available collateral

---

#### `repay-loan`
Records loan repayment and updates borrower's credit score.

**Parameters**:
- `loan-id` (uint): ID of the loan to repay
- `amount` (uint): Repayment amount

**Returns**: `(response bool uint)`

**Errors**:
- `ERR_LOAN_NOT_FOUND (u105)`: Loan ID does not exist
- `ERR_UNAUTHORIZED (u100)`: Only borrower can repay their loan
- `ERR_LOAN_ALREADY_REPAID (u106)`: Loan already repaid
- `ERR_INVALID_AMOUNT (u104)`: Amount must be greater than 0

**Effects**:
- Releases locked collateral
- Updates credit score (+50 for on-time, -30 for late)
- Records payment history

---

#### `record-default`
Records a loan default and applies credit score penalty.

**Parameters**:
- `loan-id` (uint): ID of the defaulted loan

**Returns**: `(response bool uint)`

**Errors**:
- `ERR_LOAN_NOT_FOUND (u105)`: Loan ID does not exist
- `ERR_UNAUTHORIZED (u100)`: Only lender can record default, and only after due date
- `ERR_LOAN_ALREADY_REPAID (u106)`: Cannot default a repaid loan

**Effects**:
- Applies -100 credit score penalty
- Increments default counter
- Decreases active loan count

---

#### `update-credit-score`
Manually updates a participant's credit score (contract owner only).

**Parameters**:
- `participant` (principal): Participant's address
- `score-change` (int): Score adjustment (positive or negative)
- `reason` (string-ascii 100): Reason for the update

**Returns**: `(response uint uint)` - Returns new score on success

**Errors**:
- `ERR_UNAUTHORIZED (u100)`: Only contract owner can call
- `ERR_PARTICIPANT_NOT_FOUND (u101)`: Participant not registered

**Effects**:
- Creates immutable audit record
- Updates participant's credit score
- Enforces 0-1000 score bounds

---

### Read-Only Functions

#### `get-participant`
Retrieves complete participant profile.

**Parameters**:
- `participant` (principal): Participant's address

**Returns**: Full participant data including credit score, borrowing history, and payment statistics

---

#### `get-credit-score`
Retrieves only the credit score for a participant.

**Parameters**:
- `participant` (principal): Participant's address

**Returns**: `(response uint uint)` - Current credit score

---

#### `get-loan`
Retrieves loan details by ID.

**Parameters**:
- `loan-id` (uint): Loan identifier

**Returns**: Complete loan information including amounts, dates, and repayment status

---

#### `get-collateral`
Retrieves collateral information for a participant.

**Parameters**:
- `participant` (principal): Participant's address

**Returns**: Collateral totals (deposited, locked, available)

---

#### `get-score-update`
Retrieves a specific credit score update from the immutable history.

**Parameters**:
- `participant` (principal): Participant's address
- `update-id` (uint): Update sequence number

**Returns**: Score update details including old score, new score, reason, and timestamp

---

#### `get-update-count`
Gets the total number of score updates for a participant.

**Parameters**:
- `participant` (principal): Participant's address

**Returns**: `(response uint uint)` - Total number of updates

---

#### `get-contract-stats`
Retrieves overall contract statistics.

**Parameters**: None

**Returns**: Total participants and total loans

---

#### `get-creditworthiness`
Calculates comprehensive creditworthiness metrics.

**Parameters**:
- `participant` (principal): Participant's address

**Returns**: Object containing:
- `credit-score`: Current credit score
- `repayment-rate`: On-time payment percentage (0-100)
- `default-count`: Number of defaults
- `active-loans`: Current active loan count

---

## Data Structures

### Participant Profile
```clarity
{
    credit-score: uint,           ;; Current credit score (0-1000)
    total-borrowed: uint,         ;; Lifetime borrowed amount
    total-repaid: uint,           ;; Lifetime repaid amount
    active-loans: uint,           ;; Current active loans
    defaults: uint,               ;; Number of defaults
    on-time-payments: uint,       ;; On-time payment count
    late-payments: uint,          ;; Late payment count
    registered-at: uint           ;; Registration block height
}
```

### Loan Record
```clarity
{
    borrower: principal,          ;; Borrower address
    lender: principal,            ;; Lender address
    amount: uint,                 ;; Loan amount
    collateral-amount: uint,      ;; Locked collateral
    interest-rate: uint,          ;; Interest rate (basis points)
    due-date: uint,               ;; Due date (block height)
    repaid: bool,                 ;; Repayment status
    repaid-amount: uint,          ;; Actual repayment amount
    repaid-at: (optional uint),   ;; Repayment block height
    created-at: uint              ;; Creation block height
}
```

### Collateral Deposit
```clarity
{
    total-deposited: uint,        ;; Total collateral deposited
    total-locked: uint,           ;; Currently locked in loans
    available: uint               ;; Available for new loans
}
```

### Score Update (Immutable)
```clarity
{
    old-score: uint,              ;; Previous credit score
    new-score: uint,              ;; New credit score
    reason: (string-ascii 100),   ;; Update reason
    updated-at: uint              ;; Update block height
}
```

## Deployment Guide

### Devnet Deployment

1. Start a local devnet:
```bash
clarinet integrate
```

2. Deploy the contract:
```bash
clarinet deploy --devnet
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

3. Verify deployment:
```bash
clarinet console --testnet
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml`

2. Ensure thorough testing on testnet

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Important: Note the deployed contract address for integration

### Post-Deployment

After deployment, verify:
- Contract is callable
- Error constants are working correctly
- Initial state variables are set properly
- Read-only functions return expected data

## Security Considerations

### Access Control
- Only the contract owner (deployer) can manually update credit scores
- Only borrowers can repay their own loans
- Only lenders can record defaults, and only after the due date has passed

### Immutability
- Credit score updates are permanently recorded and cannot be modified
- All score changes include timestamp and reason for full transparency
- Historical data provides auditable trail for dispute resolution

### Collateral Management
- Collateral is automatically locked when loans are created
- Collateral is only released upon successful repayment
- Insufficient collateral checks prevent over-leveraging

### Score Boundaries
- Credit scores are bounded between 0 and 1000
- Automatic clamping prevents overflow/underflow issues
- Score calculations use safe arithmetic operations

### Known Limitations
- Manual credit score updates require contract owner intervention
- No partial loan repayments (full repayment only)
- Defaulted loans do not automatically liquidate collateral
- Interest calculations must be performed off-chain

### Best Practices
1. Always register as a participant before attempting other operations
2. Ensure sufficient collateral is deposited before loan creation
3. Monitor block heights to avoid late payments
4. Verify loan details before creation
5. Keep track of loan IDs for repayment

### Audit Recommendations
- Independent security audit recommended before mainnet deployment
- Test all edge cases with comprehensive unit tests
- Verify arithmetic operations for potential overflow scenarios
- Review access control patterns
- Test collateral locking/unlocking mechanisms

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u100 | ERR_UNAUTHORIZED | Caller lacks permission for this operation |
| u101 | ERR_PARTICIPANT_NOT_FOUND | Participant not registered in system |
| u102 | ERR_PARTICIPANT_ALREADY_EXISTS | Participant already registered |
| u103 | ERR_INVALID_SCORE | Invalid credit score value |
| u104 | ERR_INVALID_AMOUNT | Amount must be greater than zero |
| u105 | ERR_LOAN_NOT_FOUND | Loan ID does not exist |
| u106 | ERR_LOAN_ALREADY_REPAID | Loan has already been repaid |
| u107 | ERR_COLLATERAL_INSUFFICIENT | Insufficient available collateral |

## Development

### Project Structure
```
BorrowIndex/
├── BorrowIndex_contract/
│   ├── contracts/
│   │   └── BorrowIndex.clar        # Main contract
│   ├── settings/
│   │   ├── Devnet.toml             # Devnet configuration
│   │   ├── Testnet.toml            # Testnet configuration
│   │   └── Mainnet.toml            # Mainnet configuration
│   ├── Clarinet.toml               # Project configuration
│   ├── package.json                # Node.js dependencies
│   └── tsconfig.json               # TypeScript configuration
└── README.md                        # This file
```

### Running Tests
```bash
cd BorrowIndex_contract
clarinet test
```

### Contract Analysis
```bash
clarinet check
```

### Local Console
```bash
clarinet console
```

## Contributing

Contributions are welcome. Please ensure:
- All tests pass before submitting
- Code follows Clarity best practices
- Documentation is updated for new features
- Security implications are considered

## License

License information not specified in contract. Please contact the project maintainer for licensing details.

## Support

For issues, questions, or contributions, please refer to the project repository or contact the contract owner.

## Version History

- **v1.0.0**: Initial release with core lending reputation oracle functionality
