# ChainReceipt

ChainReceipt is an immutable receipt generation system built on the Stacks blockchain using Clarity smart contracts. The system provides tax authority integration, comprehensive audit trail verification, and tamper-proof receipt storage for merchants and customers.

## Overview

ChainReceipt enables merchants to generate cryptographically secure, blockchain-based receipts that are permanently stored and verifiable by tax authorities. Each receipt maintains a complete audit trail of all actions, ensuring transparency and compliance with regulatory requirements.

## Features

- **Immutable Receipt Storage**: Receipts are permanently stored on the blockchain and cannot be altered or deleted
- **Tax Authority Integration**: Authorized tax authorities can verify and validate receipts on-chain
- **Comprehensive Audit Trail**: Every action related to a receipt is logged with timestamp, actor, and details
- **Multi-Party Access**: Merchants and customers can both add notes to receipts they are involved in
- **Receipt Tracking**: Automatic tracking of receipt counts per merchant and customer
- **Authorization System**: Role-based access control for tax authorities and contract owner
- **Tax Calculation Support**: Built-in support for tracking base amount and tax amount separately
- **Verification Status**: Clear indication of whether a receipt has been verified by tax authorities

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity 3
- **Contract Name**: ChainReceipt
- **Data Storage**: On-chain using Clarity maps
- **Timestamp Method**: Stacks block height
- **Maximum Description Length**: 256 UTF-8 characters
- **Maximum Note Length**: 256 UTF-8 characters
- **Maximum Authority Name Length**: 64 UTF-8 characters

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime packaged as a CLI tool
- [Stacks CLI](https://docs.stacks.co/docs/gaia/setup-mac) (optional, for deployment)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ChainReceipt
```

2. Navigate to the contract directory:
```bash
cd ChainReceipt_contract
```

3. Verify the installation:
```bash
clarinet check
```

4. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Generating a Receipt

Merchants can generate receipts for transactions:

```clarity
(contract-call? .ChainReceipt generate-receipt
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; customer principal
  u100000                                         ;; amount in micro-units
  u15000                                          ;; tax amount in micro-units
  u"Purchase of office supplies - Invoice #12345" ;; description
)
```

Returns: `(ok u0)` where `u0` is the receipt ID

### Verifying a Receipt (Tax Authority)

Authorized tax authorities can verify receipts:

```clarity
(contract-call? .ChainReceipt verify-receipt u0)
```

Returns: `(ok true)` on successful verification

### Adding Notes to a Receipt

Merchants or customers can add notes to their receipts:

```clarity
(contract-call? .ChainReceipt add-receipt-note
  u0                                    ;; receipt ID
  u"Customer requested itemized copy"   ;; note
)
```

### Retrieving Receipt Information

Read receipt details:

```clarity
(contract-call? .ChainReceipt get-receipt u0)
```

Returns receipt object with all details including verification status.

### Viewing Audit Trail

Get audit trail entry count:

```clarity
(contract-call? .ChainReceipt get-audit-entry-count u0)
```

Get specific audit entry:

```clarity
(contract-call? .ChainReceipt get-audit-entry u0 u0)
```

### Checking Tax Authority Status

Verify if a principal is an authorized tax authority:

```clarity
(contract-call? .ChainReceipt is-tax-authority 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## Contract Functions Documentation

### Public Functions

#### generate-receipt
```clarity
(define-public (generate-receipt
  (customer principal)
  (amount uint)
  (tax-amount uint)
  (description (string-utf8 256)))
)
```
Creates a new receipt on the blockchain.
- **Parameters**:
  - `customer`: Principal address of the customer
  - `amount`: Transaction amount (must be > 0)
  - `tax-amount`: Tax portion of the transaction
  - `description`: UTF-8 string describing the transaction
- **Returns**: `(ok receipt-id)` on success
- **Errors**:
  - `err-invalid-amount (u103)`: Amount is zero
  - `err-receipt-already-exists (u106)`: Receipt ID collision
- **Access**: Any principal (merchant)

#### verify-receipt
```clarity
(define-public (verify-receipt (receipt-id uint)))
```
Marks a receipt as verified by a tax authority.
- **Parameters**:
  - `receipt-id`: ID of the receipt to verify
- **Returns**: `(ok true)` on success
- **Errors**:
  - `err-receipt-not-found (u102)`: Receipt does not exist
  - `err-not-tax-authority (u105)`: Caller is not authorized
  - `err-already-verified (u104)`: Receipt already verified
- **Access**: Authorized tax authorities only

#### add-receipt-note
```clarity
(define-public (add-receipt-note
  (receipt-id uint)
  (note (string-utf8 256)))
)
```
Adds a note to the receipt's audit trail.
- **Parameters**:
  - `receipt-id`: ID of the receipt
  - `note`: UTF-8 string note to add
- **Returns**: `(ok true)` on success
- **Errors**:
  - `err-receipt-not-found (u102)`: Receipt does not exist
  - `err-not-authorized (u101)`: Caller is not merchant or customer
- **Access**: Receipt merchant or customer only

#### register-tax-authority
```clarity
(define-public (register-tax-authority
  (authority principal)
  (name (string-utf8 64)))
)
```
Registers a new tax authority.
- **Parameters**:
  - `authority`: Principal address to authorize
  - `name`: Name of the tax authority
- **Returns**: `(ok true)` on success
- **Errors**:
  - `err-owner-only (u100)`: Caller is not contract owner
- **Access**: Contract owner only

#### revoke-tax-authority
```clarity
(define-public (revoke-tax-authority (authority principal)))
```
Revokes tax authority privileges.
- **Parameters**:
  - `authority`: Principal address to revoke
- **Returns**: `(ok true)` on success
- **Errors**:
  - `err-owner-only (u100)`: Caller is not contract owner
- **Access**: Contract owner only

#### toggle-tax-authority-system
```clarity
(define-public (toggle-tax-authority-system (enabled bool)))
```
Enables or disables the tax authority system.
- **Parameters**:
  - `enabled`: Boolean flag
- **Returns**: `(ok true)` on success
- **Errors**:
  - `err-owner-only (u100)`: Caller is not contract owner
- **Access**: Contract owner only

### Read-Only Functions

#### get-receipt
```clarity
(define-read-only (get-receipt (receipt-id uint)))
```
Retrieves complete receipt information.
- **Returns**: `(ok (some receipt-data))` or `(ok none)`

#### get-audit-entry
```clarity
(define-read-only (get-audit-entry (receipt-id uint) (entry-index uint)))
```
Retrieves a specific audit trail entry.
- **Returns**: `(ok (some audit-data))` or `(ok none)`

#### get-audit-entry-count
```clarity
(define-read-only (get-audit-entry-count (receipt-id uint)))
```
Gets the total number of audit entries for a receipt.
- **Returns**: `(ok count)`

#### is-tax-authority
```clarity
(define-read-only (is-tax-authority (authority principal)))
```
Checks if a principal is an authorized tax authority.
- **Returns**: `true` or `false`

#### get-tax-authority
```clarity
(define-read-only (get-tax-authority (authority principal)))
```
Retrieves tax authority details.
- **Returns**: `(ok (some authority-data))` or `(ok none)`

#### get-merchant-receipt-count
```clarity
(define-read-only (get-merchant-receipt-count (merchant principal)))
```
Gets total receipts generated by a merchant.
- **Returns**: `(ok count)`

#### get-customer-receipt-count
```clarity
(define-read-only (get-customer-receipt-count (customer principal)))
```
Gets total receipts received by a customer.
- **Returns**: `(ok count)`

#### get-receipt-nonce
```clarity
(define-read-only (get-receipt-nonce))
```
Gets the current receipt ID counter.
- **Returns**: `(ok nonce)`

## Data Structures

### Receipt Object
```clarity
{
  merchant: principal,
  customer: principal,
  amount: uint,
  tax-amount: uint,
  description: (string-utf8 256),
  timestamp: uint,
  verified-by-tax-authority: bool,
  tax-authority-verifier: (optional principal),
  verification-timestamp: (optional uint)
}
```

### Audit Trail Entry
```clarity
{
  action: (string-utf8 64),
  actor: principal,
  timestamp: uint,
  details: (string-utf8 256)
}
```

### Tax Authority
```clarity
{
  authorized: bool,
  name: (string-utf8 64)
}
```

## Deployment Guide

### Local Deployment (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
::deploy_contract ChainReceipt
```

### Testnet Deployment

1. Configure your testnet credentials in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Ensure thorough testing on testnet

2. Configure mainnet settings in `settings/Mainnet.toml`

3. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

4. Verify the contract deployment on Stacks Explorer

## Security Notes

### Access Control
- **Contract Owner**: Has exclusive rights to register/revoke tax authorities and toggle system features
- **Tax Authorities**: Can only verify receipts, cannot modify or delete them
- **Merchants**: Can generate receipts and add notes to their own receipts
- **Customers**: Can add notes to receipts where they are listed as the customer

### Immutability
- Receipts cannot be modified after creation
- Verification cannot be reversed once applied
- Audit trail entries are append-only

### Best Practices
1. **Amount Validation**: Always ensure amount > 0 when generating receipts
2. **Principal Verification**: Verify customer principal addresses before receipt generation
3. **Tax Authority Management**: Regularly audit authorized tax authorities
4. **Audit Trail Monitoring**: Review audit trails for suspicious activities
5. **Description Accuracy**: Provide clear, detailed transaction descriptions

### Known Limitations
- Receipt IDs are sequential and predictable
- No built-in mechanism for receipt cancellation or refunds
- Tax authority verification is one-time only (cannot be re-verified)
- Description and note length limits may not accommodate very detailed information
- No built-in support for multi-currency transactions

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action requires contract owner privileges |
| u101 | err-not-authorized | Caller is not authorized for this action |
| u102 | err-receipt-not-found | Receipt ID does not exist |
| u103 | err-invalid-amount | Amount must be greater than zero |
| u104 | err-already-verified | Receipt has already been verified |
| u105 | err-not-tax-authority | Caller is not an authorized tax authority |
| u106 | err-receipt-already-exists | Receipt ID already exists in the system |

## Integration Examples

### JavaScript/TypeScript (using @stacks/transactions)

```javascript
import { makeContractCall, PostConditionMode } from '@stacks/transactions';

async function generateReceipt(customer, amount, taxAmount, description) {
  const txOptions = {
    contractAddress: 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM',
    contractName: 'ChainReceipt',
    functionName: 'generate-receipt',
    functionArgs: [
      principalCV(customer),
      uintCV(amount),
      uintCV(taxAmount),
      stringUtf8CV(description)
    ],
    postConditionMode: PostConditionMode.Allow,
    network: new StacksTestnet()
  };

  const transaction = await makeContractCall(txOptions);
  return broadcastTransaction(transaction);
}
```

## Testing

The contract should be tested for:
- Receipt generation with various amounts
- Tax authority registration and verification workflows
- Audit trail integrity
- Access control enforcement
- Error handling for all error conditions
- Edge cases (zero amounts, duplicate receipts, etc.)

Example test structure:
```bash
clarinet test --coverage
```

## Contributing

Contributions are welcome! Please follow these guidelines:
1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with detailed description

## License

[Specify your license here]

## Support

For issues, questions, or contributions, please [open an issue](link-to-issues) or contact the maintainers.

## Acknowledgments

Built with Clarity on the Stacks blockchain, leveraging Bitcoin's security for tamper-proof receipt storage.
