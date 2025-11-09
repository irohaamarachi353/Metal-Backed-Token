;; Physical Precious Metal Tokenization Platform Smart Contract
;; A comprehensive smart contract system for tokenizing physically-stored precious metals
;; Enables fractional ownership of audited gold, silver, platinum, and palladium reserves
;; Features include multi-asset support, vault custody management, role-based permissions, and audit trails

;; Contract owner with complete administrative control
(define-constant contract-owner tx-sender)

;; Authorization and permission errors
(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-UNAUTHORIZED (err u101))
(define-constant ERR-NOT-MINTER (err u102))
(define-constant ERR-NOT-AUDITOR (err u103))
(define-constant ERR-NO-VAULT-ACCESS (err u104))

;; Token balance and transaction errors
(define-constant ERR-INSUFFICIENT-BALANCE (err u200))
(define-constant ERR-INSUFFICIENT-VAULT-METAL (err u201))
(define-constant ERR-CANNOT-TRANSFER-TO-SELF (err u202))
(define-constant ERR-TRANSFER-FAILED (err u203))
(define-constant ERR-ALLOWANCE-EXCEEDED (err u204))

;; Input validation errors
(define-constant ERR-INVALID-AMOUNT (err u300))
(define-constant ERR-INVALID-RECIPIENT (err u301))
(define-constant ERR-INVALID-PRINCIPAL (err u302))
(define-constant ERR-INVALID-STRING (err u303))
(define-constant ERR-INVALID-BUFFER (err u304))
(define-constant ERR-INVALID-PRICE (err u305))
(define-constant ERR-INVALID-VAULT-ID (err u306))

;; Resource and state errors
(define-constant ERR-ASSET-NOT-FOUND (err u400))
(define-constant ERR-VAULT-NOT-FOUND (err u401))
(define-constant ERR-ALREADY-EXISTS (err u402))
(define-constant ERR-ASSET-SUSPENDED (err u403))
(define-constant ERR-VAULT-INACTIVE (err u404))
(define-constant ERR-CONTRACT-PAUSED (err u405))

;; Precious metal type identifiers
(define-constant metal-type-gold u1)
(define-constant metal-type-silver u2)
(define-constant metal-type-platinum u3)
(define-constant metal-type-palladium u4)

;; Platform configuration constants
(define-constant max-fee-basis-points u1000)
(define-constant min-purity-basis-points u5000)
(define-constant max-purity-basis-points u10000)
(define-constant max-decimals u8)
(define-constant basis-point-divisor u10000)
(define-constant max-string-length u100)
(define-constant hash-length u32)

;; Contract state variables
(define-data-var contract-paused bool false)
(define-data-var total-assets-registered uint u0)
(define-data-var platform-fee-basis-points uint u250)

;; Metal asset configuration registry
(define-map metal-assets
  { asset-id: uint }
  {
    name: (string-ascii 50),
    symbol: (string-ascii 10),
    metal-type: uint,
    purity-basis-points: uint,
    total-supply: uint,
    decimals: uint,
    price-per-gram: uint,
    is-active: bool
  }
)

;; User token balances per asset
(define-map balances
  { asset-id: uint, owner: principal }
  uint
)

;; Token spending allowances for delegated transfers
(define-map allowances
  { asset-id: uint, owner: principal, spender: principal }
  uint
)

;; Physical vault facility records
(define-map vaults
  { vault-id: uint }
  {
    metal-type: uint,
    metal-grams: uint,
    location: (string-ascii 100),
    custodian: (string-ascii 100),
    audit-hash: (buff 32),
    last-audit-height: uint,
    is-active: bool
  }
)

;; Authorized token minters
(define-map minters
  principal
  bool
)

;; Authorized vault auditors
(define-map auditors
  principal
  bool
)

;; Vault access control per user
(define-map vault-permissions
  { user: principal, vault-id: uint }
  bool
)

;; Retrieves asset configuration details
(define-read-only (get-asset (asset-id uint))
  (map-get? metal-assets { asset-id: asset-id })
)

;; Gets token balance for an account
(define-read-only (get-balance (asset-id uint) (owner principal))
  (default-to u0 (map-get? balances { asset-id: asset-id, owner: owner }))
)

;; Gets spending allowance between owner and spender
(define-read-only (get-allowance (asset-id uint) (owner principal) (spender principal))
  (default-to u0 (map-get? allowances { asset-id: asset-id, owner: owner, spender: spender }))
)

;; Retrieves vault facility information
(define-read-only (get-vault (vault-id uint))
  (map-get? vaults { vault-id: vault-id })
)

;; Gets total circulating supply for an asset
(define-read-only (get-total-supply (asset-id uint))
  (match (map-get? metal-assets { asset-id: asset-id })
    asset (get total-supply asset)
    u0
  )
)

;; Checks if contract is paused
(define-read-only (is-paused)
  (var-get contract-paused)
)

;; Checks if address is authorized minter
(define-read-only (is-minter (user principal))
  (default-to false (map-get? minters user))
)

;; Checks if address is authorized auditor
(define-read-only (is-auditor (user principal))
  (default-to false (map-get? auditors user))
)

;; Gets current platform fee rate
(define-read-only (get-platform-fee)
  (var-get platform-fee-basis-points)
)

;; Calculates fee for mint amount
(define-read-only (calculate-fee (amount uint))
  (/ (* amount (var-get platform-fee-basis-points)) basis-point-divisor)
)

;; Checks vault access permission
(define-read-only (has-vault-access (user principal) (vault-id uint))
  (default-to false (map-get? vault-permissions { user: user, vault-id: vault-id }))
)

;; Gets total registered asset count
(define-read-only (get-asset-count)
  (var-get total-assets-registered)
)

;; Validates metal type identifier
(define-private (is-valid-metal-type (metal-type uint))
  (or (is-eq metal-type metal-type-gold)
      (or (is-eq metal-type metal-type-silver)
          (or (is-eq metal-type metal-type-platinum)
              (is-eq metal-type metal-type-palladium))))
)

;; Checks if caller is contract owner
(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

;; Checks if asset exists
(define-private (asset-exists (asset-id uint))
  (is-some (map-get? metal-assets { asset-id: asset-id }))
)

;; Checks if asset is active for trading
(define-private (is-asset-active (asset-id uint))
  (match (map-get? metal-assets { asset-id: asset-id })
    asset (get is-active asset)
    false
  )
)

;; Updates account balance
(define-private (set-balance (asset-id uint) (owner principal) (new-balance uint))
  (map-set balances { asset-id: asset-id, owner: owner } new-balance)
)

;; Updates total supply for asset
(define-private (set-total-supply (asset-id uint) (new-supply uint))
  (map-set metal-assets 
    { asset-id: asset-id }
    (merge 
      (unwrap-panic (map-get? metal-assets { asset-id: asset-id }))
      { total-supply: new-supply }
    )
  )
)

;; Validates principal is not burn address
(define-private (is-valid-principal (user principal))
  (not (is-eq user 'SP000000000000000000002Q6VF78))
)

;; Checks string is not empty
(define-private (is-non-empty-string (text (string-ascii 100)))
  (> (len text) u0)
)

;; Validates asset name length
(define-private (is-valid-name (name (string-ascii 50)))
  (and (> (len name) u0) (<= (len name) u50))
)

;; Validates symbol length
(define-private (is-valid-symbol (symbol (string-ascii 10)))
  (and (> (len symbol) u0) (<= (len symbol) u10))
)

;; Validates vault identifier
(define-private (is-valid-vault-id (vault-id uint))
  (> vault-id u0)
)

;; Validates amount is positive
(define-private (is-positive-amount (amount uint))
  (> amount u0)
)

;; Validates hash buffer length
(define-private (is-valid-hash (hash (buff 32)))
  (is-eq (len hash) hash-length)
)

;; Pauses all contract operations
(define-public (pause-contract)
  (begin
    (asserts! (is-contract-owner) ERR-OWNER-ONLY)
    (var-set contract-paused true)
    (print { event: "contract-paused", by: tx-sender })
    (ok true)
  )
)

;; Resumes contract operations
(define-public (unpause-contract)
  (begin
    (asserts! (is-contract-owner) ERR-OWNER-ONLY)
    (var-set contract-paused false)
    (print { event: "contract-unpaused", by: tx-sender })
    (ok true)
  )
)

;; Updates platform fee rate
(define-public (set-platform-fee (new-fee uint))
  (begin
    (asserts! (is-contract-owner) ERR-OWNER-ONLY)
    (asserts! (<= new-fee max-fee-basis-points) ERR-INVALID-AMOUNT)
    (var-set platform-fee-basis-points new-fee)
    (print { event: "fee-updated", new-fee: new-fee })
    (ok true)
  )
)

;; Grants minting privileges
(define-public (add-minter (minter principal))
  (begin
    (asserts! (is-contract-owner) ERR-OWNER-ONLY)
    (asserts! (is-valid-principal minter) ERR-INVALID-PRINCIPAL)
    (map-set minters minter true)
    (print { event: "minter-added", minter: minter })
    (ok true)
  )
)

;; Revokes minting privileges
(define-public (remove-minter (minter principal))
  (begin
    (asserts! (is-contract-owner) ERR-OWNER-ONLY)
    (asserts! (is-valid-principal minter) ERR-INVALID-PRINCIPAL)
    (map-delete minters minter)
    (print { event: "minter-removed", minter: minter })
    (ok true)
  )
)

;; Grants auditing privileges
(define-public (add-auditor (auditor principal))
  (begin
    (asserts! (is-contract-owner) ERR-OWNER-ONLY)
    (asserts! (is-valid-principal auditor) ERR-INVALID-PRINCIPAL)
    (map-set auditors auditor true)
    (print { event: "auditor-added", auditor: auditor })
    (ok true)
  )
)

;; Revokes auditing privileges
(define-public (remove-auditor (auditor principal))
  (begin
    (asserts! (is-contract-owner) ERR-OWNER-ONLY)
    (asserts! (is-valid-principal auditor) ERR-INVALID-PRINCIPAL)
    (map-delete auditors auditor)
    (print { event: "auditor-removed", auditor: auditor })
    (ok true)
  )
)

;; Registers new tokenized metal asset
(define-public (create-asset 
  (name (string-ascii 50))
  (symbol (string-ascii 10))
  (metal-type uint)
  (purity-basis-points uint)
  (decimals uint)
  (initial-price uint)
)
  (let
    (
      (new-id (+ (var-get total-assets-registered) u1))
    )
    (asserts! (is-contract-owner) ERR-OWNER-ONLY)
    (asserts! (not (var-get contract-paused)) ERR-CONTRACT-PAUSED)
    (asserts! (is-valid-name name) ERR-INVALID-STRING)
    (asserts! (is-valid-symbol symbol) ERR-INVALID-STRING)
    (asserts! (is-valid-metal-type metal-type) ERR-INVALID-AMOUNT)
    (asserts! (and (>= purity-basis-points min-purity-basis-points) (<= purity-basis-points max-purity-basis-points)) ERR-INVALID-AMOUNT)
    (asserts! (<= decimals max-decimals) ERR-INVALID-AMOUNT)
    (asserts! (> initial-price u0) ERR-INVALID-PRICE)
    
    (map-set metal-assets
      { asset-id: new-id }
      {
        name: name,
        symbol: symbol,
        metal-type: metal-type,
        purity-basis-points: purity-basis-points,
        total-supply: u0,
        decimals: decimals,
        price-per-gram: initial-price,
        is-active: true
      }
    )
    (var-set total-assets-registered new-id)
    
    (print { 
      event: "asset-created", 
      asset-id: new-id,
      name: name,
      symbol: symbol 
    })
    (ok new-id)
  )
)

;; Updates asset price per gram
(define-public (update-price (asset-id uint) (new-price uint))
  (begin
    (asserts! (is-contract-owner) ERR-OWNER-ONLY)
    (asserts! (not (var-get contract-paused)) ERR-CONTRACT-PAUSED)
    (asserts! (asset-exists asset-id) ERR-ASSET-NOT-FOUND)
    (asserts! (> new-price u0) ERR-INVALID-PRICE)
    
    (map-set metal-assets
      { asset-id: asset-id }
      (merge 
        (unwrap-panic (map-get? metal-assets { asset-id: asset-id }))
        { price-per-gram: new-price }
      )
    )
    
    (print { 
      event: "price-updated", 
      asset-id: asset-id, 
      new-price: new-price 
    })
    (ok true)
  )
)

;; Suspends asset trading
(define-public (suspend-asset (asset-id uint))
  (begin
    (asserts! (is-contract-owner) ERR-OWNER-ONLY)
    (asserts! (asset-exists asset-id) ERR-ASSET-NOT-FOUND)
    
    (map-set metal-assets
      { asset-id: asset-id }
      (merge 
        (unwrap-panic (map-get? metal-assets { asset-id: asset-id }))
        { is-active: false }
      )
    )
    
    (print { event: "asset-suspended", asset-id: asset-id })
    (ok true)
  )
)

;; Resumes asset trading
(define-public (activate-asset (asset-id uint))
  (begin
    (asserts! (is-contract-owner) ERR-OWNER-ONLY)
    (asserts! (asset-exists asset-id) ERR-ASSET-NOT-FOUND)
    
    (map-set metal-assets
      { asset-id: asset-id }
      (merge 
        (unwrap-panic (map-get? metal-assets { asset-id: asset-id }))
        { is-active: true }
      )
    )
    
    (print { event: "asset-activated", asset-id: asset-id })
    (ok true)
  )
)

;; Registers new vault facility
(define-public (create-vault
  (vault-id uint)
  (metal-type uint)
  (metal-grams uint)
  (location (string-ascii 100))
  (custodian (string-ascii 100))
  (audit-hash (buff 32))
)
  (begin
    (asserts! (or (is-contract-owner) (is-minter tx-sender)) ERR-UNAUTHORIZED)
    (asserts! (not (var-get contract-paused)) ERR-CONTRACT-PAUSED)
    (asserts! (is-valid-vault-id vault-id) ERR-INVALID-VAULT-ID)
    (asserts! (asset-exists metal-type) ERR-ASSET-NOT-FOUND)
    (asserts! (is-asset-active metal-type) ERR-ASSET-SUSPENDED)
    (asserts! (is-positive-amount metal-grams) ERR-INVALID-AMOUNT)
    (asserts! (is-non-empty-string location) ERR-INVALID-STRING)
    (asserts! (is-non-empty-string custodian) ERR-INVALID-STRING)
    (asserts! (is-valid-hash audit-hash) ERR-INVALID-BUFFER)
    (asserts! (is-none (map-get? vaults { vault-id: vault-id })) ERR-ALREADY-EXISTS)
    
    (map-set vaults
      { vault-id: vault-id }
      {
        metal-type: metal-type,
        metal-grams: metal-grams,
        location: location,
        custodian: custodian,
        audit-hash: audit-hash,
        last-audit-height: block-height,
        is-active: true
      }
    )
    
    (print { 
      event: "vault-created", 
      vault-id: vault-id,
      metal-type: metal-type,
      metal-grams: metal-grams 
    })
    (ok true)
  )
)

;; Records vault audit completion
(define-public (audit-vault (vault-id uint))
  (begin
    (asserts! (is-auditor tx-sender) ERR-NOT-AUDITOR)
    (asserts! (not (var-get contract-paused)) ERR-CONTRACT-PAUSED)
    (asserts! (is-valid-vault-id vault-id) ERR-INVALID-VAULT-ID)
    (asserts! (is-some (map-get? vaults { vault-id: vault-id })) ERR-VAULT-NOT-FOUND)
    
    (map-set vaults
      { vault-id: vault-id }
      (merge 
        (unwrap-panic (map-get? vaults { vault-id: vault-id }))
        { last-audit-height: block-height }
      )
    )
    
    (print { 
      event: "vault-audited", 
      vault-id: vault-id, 
      auditor: tx-sender,
      height: block-height 
    })
    (ok true)
  )
)

;; Grants vault access to user
(define-public (grant-vault-access (user principal) (vault-id uint))
  (begin
    (asserts! (is-contract-owner) ERR-OWNER-ONLY)
    (asserts! (is-valid-principal user) ERR-INVALID-PRINCIPAL)
    (asserts! (is-valid-vault-id vault-id) ERR-INVALID-VAULT-ID)
    (asserts! (is-some (map-get? vaults { vault-id: vault-id })) ERR-VAULT-NOT-FOUND)
    
    (map-set vault-permissions { user: user, vault-id: vault-id } true)
    
    (print { 
      event: "vault-access-granted", 
      user: user, 
      vault-id: vault-id 
    })
    (ok true)
  )
)

;; Revokes vault access from user
(define-public (revoke-vault-access (user principal) (vault-id uint))
  (begin
    (asserts! (is-contract-owner) ERR-OWNER-ONLY)
    (asserts! (is-valid-principal user) ERR-INVALID-PRINCIPAL)
    (asserts! (is-valid-vault-id vault-id) ERR-INVALID-VAULT-ID)
    
    (map-delete vault-permissions { user: user, vault-id: vault-id })
    
    (print { 
      event: "vault-access-revoked", 
      user: user, 
      vault-id: vault-id 
    })
    (ok true)
  )
)

;; Mints new tokens with fee deduction
(define-public (mint (asset-id uint) (gross-amount uint) (recipient principal))
  (let
    (
      (current-balance (get-balance asset-id recipient))
      (current-supply (get-total-supply asset-id))
      (fee (calculate-fee gross-amount))
      (net-amount (- gross-amount fee))
    )
    (asserts! (or (is-contract-owner) (is-minter tx-sender)) ERR-NOT-MINTER)
    (asserts! (not (var-get contract-paused)) ERR-CONTRACT-PAUSED)
    (asserts! (asset-exists asset-id) ERR-ASSET-NOT-FOUND)
    (asserts! (is-asset-active asset-id) ERR-ASSET-SUSPENDED)
    (asserts! (is-positive-amount gross-amount) ERR-INVALID-AMOUNT)
    (asserts! (is-valid-principal recipient) ERR-INVALID-RECIPIENT)
    
    (set-balance asset-id recipient (+ current-balance net-amount))
    (set-total-supply asset-id (+ current-supply gross-amount))
    
    (if (> fee u0)
      (set-balance asset-id contract-owner 
        (+ (get-balance asset-id contract-owner) fee))
      true
    )
    
    (print { 
      event: "tokens-minted", 
      asset-id: asset-id, 
      gross-amount: gross-amount,
      net-amount: net-amount, 
      fee: fee, 
      recipient: recipient,
      minter: tx-sender
    })
    (ok net-amount)
  )
)

;; Burns tokens from circulation
(define-public (burn (asset-id uint) (amount uint))
  (let
    (
      (current-balance (get-balance asset-id tx-sender))
      (current-supply (get-total-supply asset-id))
    )
    (asserts! (not (var-get contract-paused)) ERR-CONTRACT-PAUSED)
    (asserts! (asset-exists asset-id) ERR-ASSET-NOT-FOUND)
    (asserts! (is-positive-amount amount) ERR-INVALID-AMOUNT)
    (asserts! (>= current-balance amount) ERR-INSUFFICIENT-BALANCE)
    
    (set-balance asset-id tx-sender (- current-balance amount))
    (set-total-supply asset-id (- current-supply amount))
    
    (print { 
      event: "tokens-burned", 
      asset-id: asset-id, 
      amount: amount, 
      burner: tx-sender 
    })
    (ok true)
  )
)

;; Transfers tokens to recipient
(define-public (transfer (asset-id uint) (amount uint) (recipient principal))
  (let
    (
      (sender-balance (get-balance asset-id tx-sender))
      (recipient-balance (get-balance asset-id recipient))
    )
    (asserts! (not (var-get contract-paused)) ERR-CONTRACT-PAUSED)
    (asserts! (asset-exists asset-id) ERR-ASSET-NOT-FOUND)
    (asserts! (is-asset-active asset-id) ERR-ASSET-SUSPENDED)
    (asserts! (is-positive-amount amount) ERR-INVALID-AMOUNT)
    (asserts! (>= sender-balance amount) ERR-INSUFFICIENT-BALANCE)
    (asserts! (not (is-eq recipient tx-sender)) ERR-CANNOT-TRANSFER-TO-SELF)
    (asserts! (is-valid-principal recipient) ERR-INVALID-RECIPIENT)
    
    (set-balance asset-id tx-sender (- sender-balance amount))
    (set-balance asset-id recipient (+ recipient-balance amount))
    
    (print { 
      event: "tokens-transferred", 
      asset-id: asset-id, 
      amount: amount, 
      sender: tx-sender, 
      recipient: recipient 
    })
    (ok true)
  )
)

;; Approves spender to use tokens
(define-public (approve (asset-id uint) (spender principal) (amount uint))
  (begin
    (asserts! (not (var-get contract-paused)) ERR-CONTRACT-PAUSED)
    (asserts! (asset-exists asset-id) ERR-ASSET-NOT-FOUND)
    (asserts! (not (is-eq spender tx-sender)) ERR-CANNOT-TRANSFER-TO-SELF)
    (asserts! (is-valid-principal spender) ERR-INVALID-PRINCIPAL)
    (asserts! (>= amount u0) ERR-INVALID-AMOUNT)
    
    (map-set allowances 
      { asset-id: asset-id, owner: tx-sender, spender: spender }
      amount
    )
    
    (print { 
      event: "approval-set", 
      asset-id: asset-id, 
      owner: tx-sender, 
      spender: spender, 
      amount: amount 
    })
    (ok true)
  )
)

;; Transfers tokens using allowance
(define-public (transfer-from (asset-id uint) (owner principal) (recipient principal) (amount uint))
  (let
    (
      (owner-balance (get-balance asset-id owner))
      (recipient-balance (get-balance asset-id recipient))
      (current-allowance (get-allowance asset-id owner tx-sender))
    )
    (asserts! (not (var-get contract-paused)) ERR-CONTRACT-PAUSED)
    (asserts! (asset-exists asset-id) ERR-ASSET-NOT-FOUND)
    (asserts! (is-asset-active asset-id) ERR-ASSET-SUSPENDED)
    (asserts! (is-positive-amount amount) ERR-INVALID-AMOUNT)
    (asserts! (>= owner-balance amount) ERR-INSUFFICIENT-BALANCE)
    (asserts! (>= current-allowance amount) ERR-ALLOWANCE-EXCEEDED)
    (asserts! (not (is-eq recipient owner)) ERR-CANNOT-TRANSFER-TO-SELF)
    (asserts! (is-valid-principal owner) ERR-INVALID-PRINCIPAL)
    (asserts! (is-valid-principal recipient) ERR-INVALID-RECIPIENT)
    
    (set-balance asset-id owner (- owner-balance amount))
    (set-balance asset-id recipient (+ recipient-balance amount))
    
    (map-set allowances 
      { asset-id: asset-id, owner: owner, spender: tx-sender }
      (- current-allowance amount)
    )
    
    (print { 
      event: "tokens-transferred-from", 
      asset-id: asset-id, 
      amount: amount, 
      owner: owner, 
      recipient: recipient, 
      spender: tx-sender 
    })
    (ok true)
  )
)

;; Mints tokens backed by vault reserves
(define-public (mint-from-vault (vault-id uint) (amount uint) (recipient principal))
  (let
    (
      (vault-data (unwrap! (map-get? vaults { vault-id: vault-id }) ERR-VAULT-NOT-FOUND))
      (asset-id (get metal-type vault-data))
      (available-metal (get metal-grams vault-data))
    )
    (asserts! (or (is-contract-owner) (has-vault-access tx-sender vault-id)) ERR-NO-VAULT-ACCESS)
    (asserts! (not (var-get contract-paused)) ERR-CONTRACT-PAUSED)
    (asserts! (is-valid-vault-id vault-id) ERR-INVALID-VAULT-ID)
    (asserts! (is-positive-amount amount) ERR-INVALID-AMOUNT)
    (asserts! (is-valid-principal recipient) ERR-INVALID-RECIPIENT)
    (asserts! (get is-active vault-data) ERR-VAULT-INACTIVE)
    (asserts! (>= available-metal amount) ERR-INSUFFICIENT-VAULT-METAL)
    
    (map-set vaults
      { vault-id: vault-id }
      (merge vault-data { metal-grams: (- available-metal amount) })
    )
    
    (try! (mint asset-id amount recipient))
    
    (print { 
      event: "vault-backed-mint", 
      vault-id: vault-id, 
      asset-id: asset-id, 
      amount: amount, 
      recipient: recipient,
      operator: tx-sender
    })
    (ok true)
  )
)

;; Initialize contract with owner permissions
(map-set minters contract-owner true)
(map-set auditors contract-owner true)