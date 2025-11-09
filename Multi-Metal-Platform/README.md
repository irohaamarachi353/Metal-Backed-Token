# Physical Precious Metal Tokenization Platform

A comprehensive smart contract system for tokenizing physically-stored precious metals on the Stacks blockchain. This platform enables fractional ownership of audited gold, silver, platinum, and palladium reserves with complete custody management and audit trails.

## Overview

This smart contract provides a secure infrastructure for creating digital tokens backed by physical precious metal reserves stored in audited vault facilities. Each token represents ownership of a specific quantity of physical metal, enabling fractional ownership, trading, and transparent custody tracking.

## Key Features

### Multi-Asset Support
- Support for four precious metal types: Gold, Silver, Platinum, and Palladium
- Each asset can be configured with custom purity levels (50% to 100%)
- Configurable decimal precision up to 8 decimal places
- Real-time price updates per gram for each metal type

### Vault Custody Management
- Register and track multiple physical vault facilities
- Record vault location, custodian information, and metal quantities
- Audit trail with blockchain-recorded verification timestamps
- Access control system for vault operations
- Support for vault-backed token minting

### Role-Based Permissions
- Contract Owner: Full administrative control
- Minters: Authorized to create new tokens
- Auditors: Authorized to verify and audit vault contents
- Vault Access: Granular permissions for vault operations

### Security Features
- Emergency pause mechanism to halt all operations
- Asset suspension capability for individual metals
- Transfer restrictions to prevent self-transfers
- Allowance system for delegated transfers
- Comprehensive input validation

### Platform Economics
- Configurable platform fee (maximum 10%)
- Fee collection on token minting operations
- Transparent fee calculation
- Owner receives collected fees

## Contract Constants

### Metal Type Identifiers
- Gold: 1
- Silver: 2
- Platinum: 3
- Palladium: 4

### Configuration Limits
- Maximum fee: 1000 basis points (10%)
- Minimum purity: 5000 basis points (50%)
- Maximum purity: 10000 basis points (100%)
- Maximum decimals: 8
- Maximum string length: 100 characters
- Hash length: 32 bytes

## Error Codes

### Authorization Errors (100-104)
- ERR-OWNER-ONLY (100): Operation requires contract owner
- ERR-UNAUTHORIZED (101): Caller lacks required permissions
- ERR-NOT-MINTER (102): Caller is not an authorized minter
- ERR-NOT-AUDITOR (103): Caller is not an authorized auditor
- ERR-NO-VAULT-ACCESS (104): Caller lacks vault access permission

### Balance Errors (200-204)
- ERR-INSUFFICIENT-BALANCE (200): Insufficient token balance
- ERR-INSUFFICIENT-VAULT-METAL (201): Insufficient metal in vault
- ERR-CANNOT-TRANSFER-TO-SELF (202): Cannot transfer to self
- ERR-TRANSFER-FAILED (203): Transfer operation failed
- ERR-ALLOWANCE-EXCEEDED (204): Amount exceeds allowance

### Validation Errors (300-306)
- ERR-INVALID-AMOUNT (300): Invalid amount provided
- ERR-INVALID-RECIPIENT (301): Invalid recipient address
- ERR-INVALID-PRINCIPAL (302): Invalid principal address
- ERR-INVALID-STRING (303): Invalid string parameter
- ERR-INVALID-BUFFER (304): Invalid buffer parameter
- ERR-INVALID-PRICE (305): Invalid price value
- ERR-INVALID-VAULT-ID (306): Invalid vault identifier

### Resource Errors (400-405)
- ERR-ASSET-NOT-FOUND (400): Asset does not exist
- ERR-VAULT-NOT-FOUND (401): Vault does not exist
- ERR-ALREADY-EXISTS (402): Resource already exists
- ERR-ASSET-SUSPENDED (403): Asset is suspended
- ERR-VAULT-INACTIVE (404): Vault is inactive
- ERR-CONTRACT-PAUSED (405): Contract is paused

## Core Functions

### Administrative Functions

**pause-contract()**
- Pauses all contract operations
- Only callable by contract owner
- Used for emergency situations

**unpause-contract()**
- Resumes contract operations
- Only callable by contract owner

**set-platform-fee(new-fee: uint)**
- Updates the platform fee rate
- Fee must not exceed maximum (10%)
- Only callable by contract owner

**add-minter(minter: principal)**
- Grants minting privileges to an address
- Only callable by contract owner

**remove-minter(minter: principal)**
- Revokes minting privileges from an address
- Only callable by contract owner

**add-auditor(auditor: principal)**
- Grants auditing privileges to an address
- Only callable by contract owner

**remove-auditor(auditor: principal)**
- Revokes auditing privileges from an address
- Only callable by contract owner

### Asset Management Functions

**create-asset(name, symbol, metal-type, purity-basis-points, decimals, initial-price)**
- Registers a new tokenized metal asset
- Parameters:
  - name: Asset name (max 50 characters)
  - symbol: Trading symbol (max 10 characters)
  - metal-type: Metal type identifier (1-4)
  - purity-basis-points: Purity level (5000-10000)
  - decimals: Decimal precision (0-8)
  - initial-price: Initial price per gram
- Returns: New asset ID
- Only callable by contract owner

**update-price(asset-id: uint, new-price: uint)**
- Updates the price per gram for an asset
- Only callable by contract owner

**suspend-asset(asset-id: uint)**
- Suspends trading for an asset
- Only callable by contract owner

**activate-asset(asset-id: uint)**
- Resumes trading for an asset
- Only callable by contract owner

### Vault Management Functions

**create-vault(vault-id, metal-type, metal-grams, location, custodian, audit-hash)**
- Registers a new physical vault facility
- Parameters:
  - vault-id: Unique vault identifier
  - metal-type: Type of metal stored
  - metal-grams: Quantity of metal in grams
  - location: Physical location (max 100 characters)
  - custodian: Custodian name (max 100 characters)
  - audit-hash: SHA-256 hash of audit documentation
- Callable by contract owner or authorized minters

**audit-vault(vault-id: uint)**
- Records vault audit completion
- Updates last audit block height
- Only callable by authorized auditors

**grant-vault-access(user: principal, vault-id: uint)**
- Grants vault access permissions to a user
- Only callable by contract owner

**revoke-vault-access(user: principal, vault-id: uint)**
- Revokes vault access permissions from a user
- Only callable by contract owner

### Token Operations

**mint(asset-id: uint, gross-amount: uint, recipient: principal)**
- Mints new tokens with platform fee deduction
- Fee is automatically deducted and sent to contract owner
- Returns net amount minted
- Callable by contract owner or authorized minters

**burn(asset-id: uint, amount: uint)**
- Burns tokens from caller's balance
- Reduces total supply
- Callable by any token holder

**transfer(asset-id: uint, amount: uint, recipient: principal)**
- Transfers tokens to another address
- Cannot transfer to self
- Asset must be active

**approve(asset-id: uint, spender: principal, amount: uint)**
- Approves spender to use caller's tokens
- Sets allowance amount
- Cannot approve self

**transfer-from(asset-id: uint, owner: principal, recipient: principal, amount: uint)**
- Transfers tokens using allowance
- Requires sufficient allowance
- Decreases allowance by transfer amount

**mint-from-vault(vault-id: uint, amount: uint, recipient: principal)**
- Mints tokens backed by specific vault reserves
- Reduces vault metal quantity
- Requires vault access permission
- Callable by contract owner or authorized vault users

### Read-Only Functions

**get-asset(asset-id: uint)**
- Returns asset configuration details

**get-balance(asset-id: uint, owner: principal)**
- Returns token balance for an address

**get-allowance(asset-id: uint, owner: principal, spender: principal)**
- Returns spending allowance

**get-vault(vault-id: uint)**
- Returns vault facility information

**get-total-supply(asset-id: uint)**
- Returns total circulating supply

**is-paused()**
- Returns contract pause status

**is-minter(user: principal)**
- Checks if address is authorized minter

**is-auditor(user: principal)**
- Checks if address is authorized auditor

**get-platform-fee()**
- Returns current platform fee rate

**calculate-fee(amount: uint)**
- Calculates fee for given amount

**has-vault-access(user: principal, vault-id: uint)**
- Checks vault access permission

**get-asset-count()**
- Returns total number of registered assets

## Usage Examples

### Creating a Gold Asset

```clarity
(contract-call? .precious-metal-platform create-asset
  "Gold Token"
  "GOLD"
  u1  ;; gold metal type
  u9999  ;; 99.99% purity
  u8  ;; 8 decimals
  u50000000  ;; $50 per gram
)
```

### Registering a Vault

```clarity
(contract-call? .precious-metal-platform create-vault
  u1  ;; vault ID
  u1  ;; gold
  u100000  ;; 100kg in grams
  "Zurich, Switzerland"
  "SecureVault AG"
  0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef
)
```

### Minting Tokens

```clarity
(contract-call? .precious-metal-platform mint
  u1  ;; asset ID
  u1000000  ;; 1000 tokens (with 8 decimals)
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
)
```

### Transferring Tokens

```clarity
(contract-call? .precious-metal-platform transfer
  u1  ;; asset ID
  u500000  ;; 500 tokens
  'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE
)
```

## Security Considerations

### Access Control
- All administrative functions are protected by owner-only checks
- Minting requires explicit minter authorization
- Vault auditing requires explicit auditor authorization
- Vault operations require specific access permissions

### Input Validation
- All inputs are validated before processing
- Principal addresses are checked for validity
- Amounts must be positive where applicable
- String lengths are enforced
- Hash lengths are validated

### Emergency Controls
- Contract can be paused to halt all operations
- Individual assets can be suspended
- Vaults can be deactivated
- All state-changing operations respect pause status

### Economic Security
- Platform fees are capped at 10%
- Purity levels must be between 50% and 100%
- Prices must be positive
- Balance checks prevent overspending
- Allowance checks prevent unauthorized transfers

## Event Logging

All significant operations emit events for tracking and auditing:
- contract-paused / contract-unpaused
- fee-updated
- minter-added / minter-removed
- auditor-added / auditor-removed
- asset-created / asset-suspended / asset-activated
- price-updated
- vault-created / vault-audited
- vault-access-granted / vault-access-revoked
- tokens-minted / tokens-burned
- tokens-transferred / tokens-transferred-from
- approval-set
- vault-backed-mint

## Initialization

Upon deployment, the contract automatically:
- Sets the deployer as contract owner
- Grants minter privileges to contract owner
- Grants auditor privileges to contract owner
- Initializes contract in unpaused state
- Sets platform fee to 2.5% (250 basis points)

## Best Practices

1. Always verify asset existence before operations
2. Check contract pause status in critical functions
3. Validate all user inputs thoroughly
4. Use events for comprehensive audit trails
5. Implement proper access control checks
6. Handle all potential error cases
7. Test vault operations extensively before deployment
8. Maintain regular vault audits
9. Keep audit documentation hashes secure
10. Monitor platform fee accumulation