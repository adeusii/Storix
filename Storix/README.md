# VaultKeeper Smart Contract

A secure, user-friendly smart contract for managing personal asset vaults on the Stacks blockchain. VaultKeeper allows users to store and retrieve STX tokens in individual vaults with detailed tracking and customizable metadata.

## Overview

VaultKeeper provides a decentralized vault system where each user can create their own secure vault to store STX tokens. The contract tracks comprehensive statistics including lifetime deposits, withdrawals, and access patterns.

## Features

- **Individual User Vaults**: Each user can open one personal vault with custom labels and notes
- **Secure Storage**: Store STX tokens securely in your vault
- **Flexible Withdrawals**: Retrieve assets from your vault at any time
- **Comprehensive Tracking**: Monitor lifetime stored, retrieved amounts, and access history
- **Customizable Metadata**: Add labels and notes to your vault for organization
- **System-Wide Controls**: Admin functions for emergency system locking
- **Global Statistics**: Track total vaults created and cumulative stored amounts

## Contract Architecture

### Data Structures

**Vault Data**
```clarity
{
    holdings: uint,              // Current balance in vault
    lifetime-stored: uint,       // Total amount ever stored
    lifetime-retrieved: uint,    // Total amount ever withdrawn
    opened-at: uint,            // Block height when vault was created
    last-accessed: uint         // Block height of last activity
}
```

**Vault Details**
```clarity
{
    label: (string-ascii 50),   // Custom vault name
    notes: (string-ascii 200)   // Additional notes/description
}
```

### Constants

| Constant | Value | Description |
|----------|-------|-------------|
| `vault-master` | Contract deployer | Administrator address |
| `err-master-only` | u100 | Only vault master can execute |
| `err-insufficient-funds` | u101 | Insufficient balance in vault |
| `err-invalid-value` | u102 | Invalid amount specified |
| `err-vault-missing` | u103 | Vault doesn't exist |
| `err-operation-failed` | u104 | Operation failed |
| `err-duplicate-vault` | u105 | Vault already exists |
| `err-access-denied` | u106 | System is locked |

## Functions

### User Functions

#### `open-vault`
Creates a new vault for the caller.

**Parameters:**
- `label` (string-ascii 50): Custom name for your vault
- `notes` (string-ascii 200): Description or notes about the vault

**Returns:** `(response bool uint)`

**Example:**
```clarity
(contract-call? .vaultkeeper open-vault "My Savings" "Emergency fund vault")
```

**Requirements:**
- Caller must not already have a vault
- System must not be locked

---

#### `store-assets`
Deposit STX tokens into your vault.

**Parameters:**
- `value` (uint): Amount of STX (in microSTX) to deposit

**Returns:** `(response uint uint)`

**Example:**
```clarity
;; Store 100 STX (100000000 microSTX)
(contract-call? .vaultkeeper store-assets u100000000)
```

**Requirements:**
- Vault must exist
- Value must be greater than 0
- System must not be locked
- Caller must have sufficient STX balance

---

#### `retrieve-assets`
Withdraw STX tokens from your vault.

**Parameters:**
- `value` (uint): Amount of STX (in microSTX) to withdraw

**Returns:** `(response uint uint)`

**Example:**
```clarity
;; Retrieve 50 STX (50000000 microSTX)
(contract-call? .vaultkeeper retrieve-assets u50000000)
```

**Requirements:**
- Vault must exist
- Value must be greater than 0
- Vault must have sufficient holdings
- System must not be locked

---

#### `update-vault-details`
Update the label and notes for your vault.

**Parameters:**
- `label` (string-ascii 50): New vault name
- `notes` (string-ascii 200): New description

**Returns:** `(response bool uint)`

**Example:**
```clarity
(contract-call? .vaultkeeper update-vault-details "Investment Fund" "Long-term holdings")
```

**Requirements:**
- Vault must exist

---

### Read-Only Functions

#### `get-vault`
Retrieve complete vault information for an address.

**Parameters:**
- `owner` (principal): Address to query

**Returns:** `(optional vault-data)`

---

#### `get-vault-holdings`
Get the current balance of a vault.

**Parameters:**
- `owner` (principal): Address to query

**Returns:** `(response uint uint)`

---

#### `get-vault-details`
Retrieve vault metadata (label and notes).

**Parameters:**
- `owner` (principal): Address to query

**Returns:** `(optional vault-details)`

---

#### `get-vault-count`
Get total number of vaults created.

**Returns:** `(response uint uint)`

---

#### `get-cumulative-stored`
Get total amount ever stored across all vaults.

**Returns:** `(response uint uint)`

---

#### `is-system-locked`
Check if the system is currently locked.

**Returns:** `(response bool uint)`

---

#### `get-vault-master`
Get the contract administrator address.

**Returns:** `(response principal uint)`

---

### Admin Functions

#### `toggle-system-lock`
Enable or disable the system lock (emergency use).

**Returns:** `(response bool uint)`

**Requirements:**
- Caller must be vault-master

---

#### `master-withdrawal`
Emergency withdrawal function for contract administrator.

**Parameters:**
- `value` (uint): Amount to withdraw
- `destination` (principal): Recipient address

**Returns:** `(response uint uint)`

**Requirements:**
- Caller must be vault-master
- Value must be greater than 0

---

## Usage Examples

### Complete Workflow

```clarity
;; 1. Open a new vault
(contract-call? .vaultkeeper open-vault "Savings Account" "Personal savings vault")

;; 2. Deposit 1000 STX
(contract-call? .vaultkeeper store-assets u1000000000)

;; 3. Check vault balance
(contract-call? .vaultkeeper get-vault-holdings tx-sender)

;; 4. Retrieve vault information
(contract-call? .vaultkeeper get-vault tx-sender)

;; 5. Withdraw 500 STX
(contract-call? .vaultkeeper retrieve-assets u500000000)

;; 6. Update vault details
(contract-call? .vaultkeeper update-vault-details "Investment Vault" "Updated strategy")
```

## Security Considerations

1. **One Vault Per User**: Each principal can only create one vault to prevent abuse
2. **System Lock**: Admin can lock the entire system in emergencies
3. **Balance Validation**: Withdrawals are validated against available holdings
4. **Access Control**: Admin functions are restricted to vault-master
5. **STX Transfers**: All token transfers use built-in Stacks functions with proper error handling

## Error Handling

All functions return `response` types that should be properly handled:

```clarity
(match (contract-call? .vaultkeeper store-assets u100000000)
    success (print "Deposit successful!")
    error (print (concat "Error: " (to-string error))))
```

## Deployment

1. Deploy the contract to the Stacks blockchain
2. The deployer becomes the `vault-master`
3. Users can immediately begin opening vaults

## Statistics Tracking

The contract maintains several global statistics:

- **Vault Count**: Total number of vaults created
- **Cumulative Stored**: Sum of all deposits ever made
- **Per-Vault Metrics**: Individual lifetime stored and retrieved amounts

## Limitations

- Maximum 50 characters for vault labels
- Maximum 200 characters for vault notes
- One vault per principal address
- ASCII characters only for metadata

## Testing

Recommended test cases:

1. ✅ Open vault with valid parameters
2. ✅ Attempt to open duplicate vault (should fail)
3. ✅ Store assets successfully
4. ✅ Attempt to store zero or negative value (should fail)
5. ✅ Retrieve assets within available balance
6. ✅ Attempt to overdraw vault (should fail)
7. ✅ Update vault details
8. ✅ Toggle system lock (admin only)
9. ✅ Verify access denied when system is locked
10. ✅ Master withdrawal (admin only)