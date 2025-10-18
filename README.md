# Green Yield

A decentralized finance (DeFi) protocol built on the Stacks blockchain for generating yield through carbon credit lending and borrowing. Green Yield enables users to deposit carbon credits to earn interest while allowing others to borrow these credits against STX collateral.

## Overview

Green Yield creates a marketplace for carbon credits where environmental impact meets sustainable finance. The protocol facilitates:

- Lending of carbon credits to generate passive yield
- Borrowing carbon credits against STX collateral
- Automated interest calculations and collateralization requirements
- Liquidation mechanisms to protect lender capital

## Features

- **Carbon Credit Token (CCT)**: Native fungible token representing carbon credits
- **Yield Generation**: Depositors earn interest from borrower repayments
- **Collateralized Lending**: 150% collateralization ratio ensures protocol security
- **Flexible Borrowing**: Borrow carbon credits for environmental projects or trading
- **Automated Interest**: 5% annual interest rate calculated per block
- **Liquidation Protection**: Overdue loans are automatically liquidatable
- **Protocol Statistics**: Real-time metrics on deposits, borrows, and utilization

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity (Version 3)
- **Token Standard**: Fungible Token (FT)
- **Collateral Ratio**: 150%
- **Interest Rate**: 5% annually (calculated as 5 basis points per 1000 blocks)
- **Loan Duration**: 1008 blocks (approximately 1 week, assuming 10-minute blocks)
- **Epoch**: Latest

## Architecture

### Contract Components

**Token Definition**
- `carbon-credit-token`: Fungible token representing carbon credits

**Data Storage**
- `deposits`: Tracks user deposits and deposit blocks
- `collateral`: Tracks STX collateral provided by borrowers
- `loans`: Records all loan details including borrower, amount, and status
- `user-loans`: Maps users to their active loan IDs

**Key Constants**
- `collateral-ratio`: 150 (representing 150%)
- `interest-rate`: 5 basis points per period
- `loan-duration`: 1008 blocks (~7 days)

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v1.0+)
- [Stacks CLI](https://docs.stacks.co/docs/intro) (optional, for deployment)
- Node.js 16+ (for testing scripts)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/yourusername/green-yield.git
cd green-yield
```

2. Navigate to the contract directory:
```bash
cd green-yield_contract
```

3. Check contract syntax:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

5. Start a local development environment:
```bash
clarinet integrate
```

## Usage Examples

### For Lenders

**Initialize the Contract** (Contract Owner Only)
```clarity
(contract-call? .green-yield initialize u1000000)
```

**Deposit Carbon Credits to Earn Yield**
```clarity
;; Deposit 1000 carbon credits
(contract-call? .green-yield deposit u1000)
```

**Check Your Deposit and Earned Yield**
```clarity
;; Get deposit info
(contract-call? .green-yield get-deposit tx-sender)

;; Calculate earned yield
(contract-call? .green-yield calculate-yield tx-sender)
```

**Withdraw Deposits Plus Yield**
```clarity
;; Withdraw 500 carbon credits (principal + yield)
(contract-call? .green-yield withdraw u500)
```

### For Borrowers

**Calculate Required Collateral**
```clarity
;; Check collateral needed to borrow 1000 carbon credits
(contract-call? .green-yield calculate-required-collateral u1000)
;; Returns: 1500 (150% of borrow amount in STX micro-units)
```

**Borrow Carbon Credits**
```clarity
;; Borrow 1000 carbon credits with 2000 STX collateral
(contract-call? .green-yield borrow u1000 u2000)
;; Returns: loan-id
```

**Check Loan Status**
```clarity
;; Get loan details by loan ID
(contract-call? .green-yield get-loan u0)

;; Get your active loan ID
(contract-call? .green-yield get-user-loan tx-sender)

;; Calculate loan interest
(contract-call? .green-yield calculate-loan-interest u0)
```

**Repay Loan and Retrieve Collateral**
```clarity
;; Repay loan with ID 0
(contract-call? .green-yield repay-loan u0)
```

### Protocol Analytics

**Get Protocol Statistics**
```clarity
(contract-call? .green-yield get-protocol-stats)
;; Returns: { total-deposits, total-borrowed, available-liquidity, utilization-rate }
```

**Check Available Liquidity**
```clarity
(contract-call? .green-yield get-available-liquidity)
```

**Get Your Carbon Credit Balance**
```clarity
(contract-call? .green-yield get-balance tx-sender)
```

## Contract Functions Documentation

### Public Functions

#### Administrative Functions

**`initialize`**
```clarity
(initialize (initial-supply uint)) -> (response bool uint)
```
Initializes the contract and mints initial carbon credit supply to the contract owner.
- **Access**: Contract owner only
- **Parameters**: `initial-supply` - Amount of initial carbon credits to mint
- **Returns**: Success or error code

**`mint-carbon-credits`**
```clarity
(mint-carbon-credits (amount uint) (recipient principal)) -> (response bool uint)
```
Mints new carbon credits to a specified recipient.
- **Access**: Contract owner only
- **Parameters**:
  - `amount` - Number of carbon credits to mint
  - `recipient` - Principal to receive the minted credits
- **Returns**: Success or error code

#### Lender Functions

**`deposit`**
```clarity
(deposit (amount uint)) -> (response bool uint)
```
Deposits carbon credits into the protocol to earn yield.
- **Parameters**: `amount` - Carbon credits to deposit
- **Returns**: Success or error code
- **Effects**: Transfers tokens to contract, updates deposit records

**`withdraw`**
```clarity
(withdraw (amount uint)) -> (response bool uint)
```
Withdraws deposited carbon credits plus earned yield.
- **Parameters**: `amount` - Carbon credits to withdraw (including yield)
- **Returns**: Success or error code
- **Effects**: Transfers tokens to user, updates deposit records

#### Borrower Functions

**`borrow`**
```clarity
(borrow (amount uint) (collateral-stx uint)) -> (response uint uint)
```
Borrows carbon credits by providing STX collateral.
- **Parameters**:
  - `amount` - Carbon credits to borrow
  - `collateral-stx` - STX collateral amount (must be >= 150% of borrow amount)
- **Returns**: Loan ID or error code
- **Requirements**: Sufficient collateral and available liquidity

**`repay-loan`**
```clarity
(repay-loan (loan-id uint)) -> (response bool uint)
```
Repays an active loan (principal + interest) and retrieves collateral.
- **Parameters**: `loan-id` - ID of the loan to repay
- **Returns**: Success or error code
- **Effects**: Transfers carbon credits to contract, returns STX collateral

**`liquidate-loan`**
```clarity
(liquidate-loan (loan-id uint)) -> (response bool uint)
```
Liquidates an overdue loan, transferring collateral to protocol treasury.
- **Parameters**: `loan-id` - ID of the loan to liquidate
- **Returns**: Success or error code
- **Requirements**: Loan must be past due date

### Read-Only Functions

**`get-balance`** - Get user's carbon credit token balance

**`get-deposit`** - Get user's deposit information

**`get-collateral`** - Get user's collateral amount

**`get-loan`** - Get loan details by loan ID

**`get-user-loan`** - Get user's active loan ID

**`get-total-deposits`** - Get total deposits in the protocol

**`get-total-borrowed`** - Get total borrowed from the protocol

**`get-available-liquidity`** - Get available carbon credits for borrowing

**`calculate-yield`** - Calculate earned yield for a depositor

**`calculate-loan-interest`** - Calculate accrued interest on a loan

**`calculate-required-collateral`** - Calculate required STX collateral for a borrow amount

**`get-protocol-stats`** - Get comprehensive protocol statistics

## Deployment Guide

### Devnet Deployment

1. Start local devnet:
```bash
clarinet integrate
```

2. Deploy the contract:
```bash
clarinet deployments apply -p deployments/default.devnet-plan.yaml
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

3. Initialize the contract:
```bash
stacks-cli call <contract-address> green-yield initialize <initial-supply>
```

### Mainnet Deployment

1. Review and configure mainnet settings in `settings/Mainnet.toml`

2. Audit the contract thoroughly before deployment

3. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

4. Initialize with production parameters:
```bash
stacks-cli call <contract-address> green-yield initialize <initial-supply>
```

## Security Notes

### Security Features

- **Collateralization**: 150% collateral ratio protects lenders from default risk
- **Owner Restrictions**: Critical functions (initialize, mint) restricted to contract owner
- **Input Validation**: All user inputs validated for positive amounts and sufficient balances
- **Loan Tracking**: Comprehensive loan state management prevents double-spending
- **Liquidation Mechanism**: Overdue loans can be liquidated to recover value

### Security Considerations

1. **Smart Contract Risks**
   - The contract has not been formally audited
   - Use at your own risk, especially on mainnet
   - Consider conducting a professional security audit before production use

2. **Collateral Management**
   - Borrowers must maintain 150% collateral ratio
   - Price fluctuations in STX could affect collateral value
   - Monitor loan status to avoid liquidation

3. **Interest Rate Model**
   - Fixed 5% annual interest rate
   - Rate does not adjust based on utilization
   - Future versions may implement dynamic rates

4. **Liquidity Risks**
   - Withdrawals depend on available liquidity
   - High utilization may temporarily prevent withdrawals
   - Protocol must maintain sufficient reserves

5. **Access Control**
   - Contract owner has privileged access to mint and initialize
   - Owner key must be secured properly
   - Consider multi-sig for production deployments

6. **Block Time Assumptions**
   - Loan duration assumes 10-minute block times
   - Actual block times may vary on Stacks blockchain
   - Monitor actual time elapsed for critical operations

### Best Practices

- **For Lenders**: Regularly claim yield to compound earnings
- **For Borrowers**: Repay loans before due date to avoid liquidation
- **For Operators**: Monitor protocol utilization and liquidity metrics
- **For All Users**: Test on devnet/testnet before using on mainnet

## Error Codes

- `u100` - Owner-only function called by non-owner
- `u101` - Insufficient balance for operation
- `u102` - Insufficient collateral for borrow
- `u103` - Loan not found or already repaid
- `u104` - Loan not yet due for liquidation
- `u105` - Invalid amount (zero or negative)
- `u106` - Contract already initialized
- `u107` - Contract not initialized

## Protocol Economics

### Interest Model

- **Lender APY**: Earned from borrower interest payments, proportional to deposit share
- **Borrower APR**: Fixed 5% annually, calculated per block
- **Interest Calculation**: `(amount * rate * blocks_elapsed) / (denominator * loan_duration)`

### Utilization Rate

```
Utilization Rate = (Total Borrowed / Total Deposits) * 100
```

Higher utilization means more yield for lenders but less available liquidity.

## Development

### Project Structure

```
green-yield/
├── README.md
└── green-yield_contract/
    ├── Clarinet.toml
    ├── contracts/
    │   └── green-yield.clar
    └── settings/
        ├── Devnet.toml
        ├── Testnet.toml
        └── Mainnet.toml
```

### Testing

Create test files in `tests/` directory and run:

```bash
clarinet test
```

### Contributing

Contributions are welcome! Please:

1. Fork the repository
2. Create a feature branch
3. Make your changes with tests
4. Submit a pull request

## License

This project is open source. Please review the LICENSE file for details.

## Disclaimer

This smart contract is provided as-is without warranties. Users should conduct their own security audits and due diligence before using this protocol with real funds. The developers are not responsible for any losses incurred through the use of this software.

## Support

For questions, issues, or contributions, please open an issue on the GitHub repository.

---

Built with Clarity on Stacks blockchain.
