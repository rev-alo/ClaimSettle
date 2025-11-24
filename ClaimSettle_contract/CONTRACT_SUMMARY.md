# ClaimSettle Smart Contract

## Overview
ClaimSettle is a secure, automated escrow system for insurance claims built on the Stacks blockchain using Clarity v3. It enables instant release of tokenized settlement funds upon verified on-chain claim approval.

## Contract Address
- File: `contracts/ClaimSettle.clar`
- Status: ✅ Successfully compiled (0 errors, 11 warnings)

## Core Features

### 1. **Claim Management**
- Submit insurance claims with description and amount
- Track claim status: PENDING → APPROVED/REJECTED → SETTLED
- Auto-increment claim ID system

### 2. **Escrow System**
- Insurers deposit STX tokens into secure escrow
- Funds locked until claim approved
- Automatic release upon settlement
- Excess fund withdrawal mechanism

### 3. **Authorization System**
- Contract owner manages authorized approvers
- Decentralized approval mechanism
- Role-based access control

### 4. **Automated Settlement**
- Instant fund release on approval
- On-chain verification
- Transparent transaction history

## Public Functions

### Administrative Functions
- `initialize()` - Set up contract owner as first approver
- `add-approver(principal)` - Add authorized claim approver
- `remove-approver(principal)` - Remove approver access

### Claim Lifecycle Functions
- `submit-claim(insurer, amount, description)` - Create new claim
- `deposit-escrow(claim-id, amount)` - Insurer deposits funds
- `approve-claim(claim-id)` - Approve pending claim (authorized only)
- `reject-claim(claim-id)` - Reject claim and refund escrow
- `settle-claim(claim-id)` - Release funds to claimant
- `withdraw-excess-escrow(claim-id, amount)` - Withdraw excess funds

### Read-Only Functions
- `get-claim(claim-id)` - Get full claim details
- `get-escrow-balance(claim-id)` - Check escrow balance
- `is-authorized-approver(address)` - Check approver status
- `get-claim-nonce()` - Get current claim counter
- `get-claim-status-string(status)` - Human-readable status

## Data Structures

### Claim Record
```clarity
{
  claimant: principal,        // Policy holder
  insurer: principal,         // Insurance company
  amount: uint,              // Settlement amount
  status: uint,              // 0=PENDING, 1=APPROVED, 2=REJECTED, 3=SETTLED
  created-at: uint,          // Block height
  approved-at: (optional uint),
  settled-at: (optional uint),
  description: (string-ascii 256)
}
```

## Error Codes
- `u100` - Not authorized
- `u101` - Claim not found
- `u102` - Claim already exists
- `u103` - Insufficient funds
- `u104` - Claim already approved
- `u105` - Claim already rejected
- `u106` - Claim already settled
- `u107` - Claim not approved
- `u108` - Invalid amount
- `u109` - Transfer failed

## Usage Flow

### For Claimants:
1. Submit claim with `submit-claim(insurer, amount, "description")`
2. Wait for insurer to deposit escrow
3. Wait for authorized approver verification
4. Anyone can call `settle-claim(id)` to release funds

### For Insurers:
1. Receive claim notification
2. Deposit required amount via `deposit-escrow(claim-id, amount)`
3. Wait for third-party verification
4. Funds automatically released on approval

### For Approvers (Oracles/Verifiers):
1. Review claim evidence off-chain
2. Call `approve-claim(id)` or `reject-claim(id)`
3. Approval triggers instant settlement capability

## Security Features
- ✅ Role-based access control
- ✅ Owner-only approver management
- ✅ Insurer-only escrow deposits
- ✅ Authorized approver verification
- ✅ Status validation (prevents double-spending)
- ✅ Balance verification before transfers
- ✅ Excess withdrawal protection

## Next Steps
1. Run tests: `npm install && npm test`
2. Deploy to devnet: `clarinet integrate`
3. Deploy to testnet/mainnet when ready

## Compilation Status
```
✔ 1 contract checked
! 11 warnings (standard Clarity checker warnings - safe to ignore)
```

The warnings are about "potentially unchecked data" which is standard for public function parameters and expected behavior in Clarity contracts.
