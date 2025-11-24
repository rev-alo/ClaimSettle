# ClaimSettle

A secure, automated escrow smart contract for insurance claims on the Stacks blockchain. ClaimSettle enables instant, trustless settlement of tokenized insurance funds upon verified on-chain claim approval, eliminating delays and reducing administrative overhead in the claims process.

## Overview

ClaimSettle provides a decentralized escrow mechanism that holds insurance settlement funds and automatically releases them to claimants upon approval by authorized verifiers. The contract ensures transparency, immutability, and instant settlement while maintaining security through role-based access control.

## Features

- **Automated Escrow Management**: Secure holding of STX tokens for insurance claims with transparent on-chain tracking
- **Role-Based Access Control**: Authorized approvers can verify and approve claims, with contract owner managing approver permissions
- **Multi-Stage Claim Lifecycle**: Complete workflow from submission through approval/rejection to settlement
- **Instant Settlement**: Automatic fund release upon claim approval without manual intervention
- **Escrow Balance Tracking**: Real-time visibility of escrowed funds for each claim
- **Excess Fund Management**: Insurers can withdraw excess escrow funds while maintaining required claim amounts
- **Claim Rejection with Refunds**: Rejected claims automatically return escrowed funds to insurers
- **Comprehensive Audit Trail**: Block height timestamps for claim creation, approval, and settlement events
- **Read-Only Query Functions**: Easy access to claim details, escrow balances, and authorization status

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks
- **Language**: Clarity v3
- **Token Standard**: Native STX

### Contract Architecture

#### Data Structures

**Claims Map**
```clarity
{
  claim-id: uint,
  claimant: principal,
  insurer: principal,
  amount: uint,
  status: uint,
  created-at: uint,
  approved-at: (optional uint),
  settled-at: (optional uint),
  description: (string-ascii 256)
}
```

**Claim Status Values**
- `STATUS-PENDING (0)`: Claim submitted, awaiting approval
- `STATUS-APPROVED (1)`: Claim verified and approved
- `STATUS-REJECTED (2)`: Claim denied
- `STATUS-SETTLED (3)`: Funds released to claimant

#### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-CLAIM-NOT-FOUND | Claim ID does not exist |
| u102 | ERR-CLAIM-ALREADY-EXISTS | Claim ID already in use |
| u103 | ERR-INSUFFICIENT-FUNDS | Escrow balance too low |
| u104 | ERR-CLAIM-ALREADY-APPROVED | Claim already approved |
| u105 | ERR-CLAIM-ALREADY-REJECTED | Claim already rejected |
| u106 | ERR-CLAIM-ALREADY-SETTLED | Claim already settled |
| u107 | ERR-CLAIM-NOT-APPROVED | Claim must be approved before settlement |
| u108 | ERR-INVALID-AMOUNT | Amount must be greater than zero |
| u109 | ERR-TRANSFER-FAILED | STX transfer failed |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.5.0 or higher
- [Node.js](https://nodejs.org/) v16 or higher (for testing)
- [Stacks CLI](https://docs.stacks.co/references/stacks-cli) (for deployment)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/yourusername/ClaimSettle.git
cd ClaimSettle
```

2. Navigate to the contract directory:
```bash
cd ClaimSettle_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify contract syntax:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### Initialization

After deployment, the contract owner must initialize the contract to set themselves as the first authorized approver:

```clarity
(contract-call? .ClaimSettle initialize)
```

### Adding Authorized Approvers

Contract owner can authorize additional verifiers (e.g., oracles, auditors):

```clarity
(contract-call? .ClaimSettle add-approver 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Submitting a Claim

Claimants submit insurance claims with description and amount:

```clarity
(contract-call? .ClaimSettle submit-claim
  'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG  ;; insurer address
  u1000000                                      ;; claim amount (1 STX = 1,000,000 microSTX)
  "Vehicle accident claim - Policy #12345"      ;; description
)
```

Returns the new claim ID for tracking.

### Depositing Escrow Funds

Insurers deposit STX into escrow for specific claims:

```clarity
(contract-call? .ClaimSettle deposit-escrow
  u1           ;; claim-id
  u1000000     ;; amount in microSTX
)
```

### Approving a Claim

Authorized approvers verify and approve claims:

```clarity
(contract-call? .ClaimSettle approve-claim u1)
```

### Settling a Claim

Anyone can trigger settlement of an approved claim once sufficient escrow funds are available:

```clarity
(contract-call? .ClaimSettle settle-claim u1)
```

Funds are automatically transferred from escrow to the claimant.

### Rejecting a Claim

Authorized approvers can reject claims, which automatically refunds escrowed funds to the insurer:

```clarity
(contract-call? .ClaimSettle reject-claim u1)
```

### Withdrawing Excess Escrow

Insurers can withdraw excess funds not needed for pending or approved claims:

```clarity
(contract-call? .ClaimSettle withdraw-excess-escrow
  u1        ;; claim-id
  u500000   ;; amount to withdraw
)
```

### Querying Claim Information

```clarity
;; Get full claim details
(contract-call? .ClaimSettle get-claim u1)

;; Check escrow balance
(contract-call? .ClaimSettle get-escrow-balance u1)

;; Verify approver authorization
(contract-call? .ClaimSettle is-authorized-approver 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get current claim counter
(contract-call? .ClaimSettle get-claim-nonce)
```

## Contract Functions Documentation

### Public Functions

#### `initialize()`
Initializes the contract by setting the deployer as the first authorized approver.
- **Access**: Contract owner only
- **Returns**: `(response bool uint)`

#### `add-approver(approver: principal)`
Authorizes a new address to approve/reject claims.
- **Access**: Contract owner only
- **Parameters**:
  - `approver`: Principal address to authorize
- **Returns**: `(response bool uint)`

#### `remove-approver(approver: principal)`
Revokes approver authorization from an address.
- **Access**: Contract owner only
- **Parameters**:
  - `approver`: Principal address to deauthorize
- **Returns**: `(response bool uint)`

#### `submit-claim(insurer: principal, amount: uint, description: string-ascii)`
Creates a new insurance claim.
- **Access**: Any user (becomes claimant)
- **Parameters**:
  - `insurer`: Principal address of the insurance company
  - `amount`: Claim amount in microSTX
  - `description`: ASCII string description (max 256 characters)
- **Returns**: `(response uint uint)` - New claim ID on success
- **Requirements**: Amount must be greater than zero

#### `deposit-escrow(claim-id: uint, amount: uint)`
Deposits STX into escrow for a specific claim.
- **Access**: Insurer associated with the claim
- **Parameters**:
  - `claim-id`: Unique claim identifier
  - `amount`: Amount to deposit in microSTX
- **Returns**: `(response bool uint)`
- **Requirements**: Caller must be claim insurer, amount > 0

#### `approve-claim(claim-id: uint)`
Approves a pending claim, enabling settlement.
- **Access**: Authorized approvers only
- **Parameters**:
  - `claim-id`: Unique claim identifier
- **Returns**: `(response bool uint)`
- **Requirements**: Claim must be in PENDING status

#### `reject-claim(claim-id: uint)`
Rejects a claim and refunds escrowed funds to insurer.
- **Access**: Authorized approvers only
- **Parameters**:
  - `claim-id`: Unique claim identifier
- **Returns**: `(response bool uint)`
- **Requirements**: Claim must be in PENDING status

#### `settle-claim(claim-id: uint)`
Releases escrowed funds to the claimant for an approved claim.
- **Access**: Any user
- **Parameters**:
  - `claim-id`: Unique claim identifier
- **Returns**: `(response bool uint)`
- **Requirements**:
  - Claim must be APPROVED
  - Escrow balance must be >= claim amount

#### `withdraw-excess-escrow(claim-id: uint, amount: uint)`
Allows insurers to withdraw excess escrow funds.
- **Access**: Insurer associated with the claim
- **Parameters**:
  - `claim-id`: Unique claim identifier
  - `amount`: Amount to withdraw in microSTX
- **Returns**: `(response bool uint)`
- **Requirements**:
  - Sufficient escrow balance
  - For approved/settled claims, minimum required amount must remain

### Read-Only Functions

#### `get-claim(claim-id: uint)`
Retrieves complete claim information.
- **Parameters**:
  - `claim-id`: Unique claim identifier
- **Returns**: `(optional claim-data)` - Claim details or none if not found

#### `get-escrow-balance(claim-id: uint)`
Returns the current escrow balance for a claim.
- **Parameters**:
  - `claim-id`: Unique claim identifier
- **Returns**: `(response uint uint)` - Escrow balance in microSTX

#### `is-authorized-approver(approver: principal)`
Checks if an address is an authorized approver.
- **Parameters**:
  - `approver`: Principal address to check
- **Returns**: `bool` - true if authorized, false otherwise

#### `get-claim-nonce()`
Returns the current claim ID counter.
- **Returns**: `(response uint uint)` - Next available claim ID minus 1

#### `get-claim-status-string(status: uint)`
Converts numeric status code to human-readable string.
- **Parameters**:
  - `status`: Numeric status code (0-3)
- **Returns**: `(response string-ascii uint)` - Status name

## Deployment Guide

### Testnet Deployment

1. Configure your Stacks wallet and testnet STX:
```bash
stacks-cli setup
```

2. Update the testnet configuration in `settings/Testnet.toml` with your deployer address.

3. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

4. Initialize the contract:
```bash
stacks-cli contract-call <contract-address> ClaimSettle initialize
```

### Mainnet Deployment

1. Ensure you have sufficient STX for deployment fees.

2. Update mainnet settings in `settings/Mainnet.toml`.

3. Generate mainnet deployment plan:
```bash
clarinet deployments generate --mainnet
```

4. Review the generated plan carefully.

5. Deploy to mainnet:
```bash
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

6. Initialize and configure approvers immediately after deployment.

### Post-Deployment Configuration

1. Initialize the contract
2. Add authorized approvers (oracles, verifiers)
3. Document contract address for integration
4. Test with small amounts before production use

## Security Considerations

### Access Control
- **Contract Owner**: Only the deployer can manage authorized approvers
- **Authorized Approvers**: Only designated addresses can approve/reject claims
- **Insurers**: Only the insurer for a specific claim can deposit escrow or withdraw excess funds
- **Public Settlement**: Any user can trigger settlement of approved claims (permissionless execution)

### Fund Safety
- Escrow funds are held by the contract principal, not individuals
- STX transfers use Clarity's built-in `stx-transfer?` function with error handling
- Excess withdrawal logic prevents insurers from withdrawing required claim amounts
- Rejected claims automatically refund escrowed funds

### State Integrity
- Claims can only transition through valid state changes (PENDING -> APPROVED/REJECTED, APPROVED -> SETTLED)
- Once settled or rejected, claims cannot be modified
- Timestamps are immutable and recorded at block height
- Claim IDs are sequential and cannot be reused

### Best Practices
- Always verify approver authorization before adding to production systems
- Test thoroughly on testnet before mainnet deployment
- Monitor escrow balances to ensure sufficient funding for approved claims
- Implement off-chain verification before on-chain approval
- Consider multi-signature requirements for large claim amounts
- Regular audits of authorized approvers list
- Implement rate limiting or claim amount caps for additional security

### Known Limitations
- No built-in dispute resolution mechanism
- Single-approver system (consider implementing multi-sig for production)
- No automatic escrow timeout or expiration
- Description field limited to 256 ASCII characters
- No partial claim settlements (full amount only)

## Testing

Run the test suite:
```bash
clarinet test
```

Run specific test files:
```bash
clarinet test tests/ClaimSettle_test.ts
```

Check contract for syntax and analysis warnings:
```bash
clarinet check
```

## Integration Examples

### JavaScript/TypeScript Integration

```typescript
import { makeContractCall, broadcastTransaction } from '@stacks/transactions';

// Submit a claim
const txOptions = {
  contractAddress: 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM',
  contractName: 'ClaimSettle',
  functionName: 'submit-claim',
  functionArgs: [
    principalCV(insurerAddress),
    uintCV(1000000),
    stringAsciiCV('Claim description')
  ],
  network,
  anchorMode: AnchorMode.Any,
  postConditionMode: PostConditionMode.Deny,
  senderKey: privateKey
};

const transaction = await makeContractCall(txOptions);
const broadcastResponse = await broadcastTransaction(transaction, network);
```

### Oracle Integration

Authorized approvers should implement off-chain verification before calling approval functions:

```typescript
async function verifyAndApproveClaim(claimId: number) {
  // 1. Fetch claim details from blockchain
  const claim = await readContractCall('get-claim', [uintCV(claimId)]);

  // 2. Perform off-chain verification
  const isValid = await externalVerificationAPI(claim);

  // 3. Approve on-chain if verified
  if (isValid) {
    await makeContractCall({
      functionName: 'approve-claim',
      functionArgs: [uintCV(claimId)]
    });
  }
}
```

## License

This project is licensed under the MIT License. See LICENSE file for details.

## Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/improvement`)
3. Write tests for new functionality
4. Ensure all tests pass (`clarinet test`)
5. Commit changes (`git commit -am 'Add new feature'`)
6. Push to branch (`git push origin feature/improvement`)
7. Open a Pull Request

## Support

For issues, questions, or contributions:
- Open an issue on GitHub
- Review existing documentation
- Check the CONTRACT_SUMMARY.md for additional technical details

## Version History

- **v1.0.0** (Current)
  - Initial release
  - Basic claim submission and approval workflow
  - Escrow management
  - Role-based access control
  - STX settlement functionality

## Acknowledgments

Built on the Stacks blockchain using Clarity smart contract language. Special thanks to the Stacks community and Hiro Systems for development tools and documentation.
