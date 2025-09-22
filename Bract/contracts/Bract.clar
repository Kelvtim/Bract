;; =====================================================
;; BRACT - Blockchain Domain Name System
;; A novel DeFi-enabled DNS with liquidity provision,
;; governance, and advanced domain management
;; =====================================================

;; =====================================================
;; CONSTANTS & ERRORS
;; =====================================================

;; Contract constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant DOMAIN_MAX_LENGTH u63)
(define-constant DOMAIN_MIN_LENGTH u3)
(define-constant MIN_REGISTRATION_PERIOD u1) ;; 1 block minimum
(define-constant MAX_REGISTRATION_PERIOD u525600) ;; ~1 year in blocks
(define-constant BASE_REGISTRATION_COST u1000000) ;; 1 STX in microSTX
(define-constant RENEWAL_GRACE_PERIOD u14400) ;; ~1 month in blocks
(define-constant LIQUIDITY_REWARD_RATE u500) ;; 5% in basis points

;; Error constants
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_DOMAIN_TAKEN (err u101))
(define-constant ERR_DOMAIN_NOT_FOUND (err u102))
(define-constant ERR_DOMAIN_EXPIRED (err u103))
(define-constant ERR_INVALID_DOMAIN_LENGTH (err u104))
(define-constant ERR_INVALID_REGISTRATION_PERIOD (err u105))
(define-constant ERR_INSUFFICIENT_PAYMENT (err u106))
(define-constant ERR_DOMAIN_NOT_EXPIRED (err u107))
(define-constant ERR_INVALID_RESOLVER (err u108))
(define-constant ERR_LIQUIDITY_INSUFFICIENT (err u109))
(define-constant ERR_INVALID_AMOUNT (err u110))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u111))
(define-constant ERR_ALREADY_VOTED (err u112))
(define-constant ERR_VOTING_ENDED (err u113))

;; =====================================================
;; DATA STRUCTURES
;; =====================================================

;; Domain registration data
(define-map domains
  { domain: (string-ascii 64) }
  {
    owner: principal,
    resolver: (string-ascii 256),
    expiry-block: uint,
    registration-block: uint,
    renewal-count: uint,
    liquidity-staked: uint,
    metadata: (optional (string-utf8 512))
  }
)

;; Domain pricing tiers based on length
(define-map pricing-tiers
  { tier: uint }
  { 
    min-length: uint,
    max-length: uint,
    base-cost: uint,
    multiplier: uint
  }
)

;; Liquidity provider data
(define-map liquidity-providers
  { provider: principal }
  {
    stx-provided: uint,
    domains-backed: (list 50 (string-ascii 64)),
    rewards-earned: uint,
    entry-block: uint
  }
)

;; Governance proposals
(define-map governance-proposals
  { proposal-id: uint }
  {
    proposer: principal,
    title: (string-utf8 256),
    description: (string-utf8 1024),
    proposal-type: (string-ascii 32),
    new-value: uint,
    votes-for: uint,
    votes-against: uint,
    voting-end-block: uint,
    executed: bool
  }
)

;; Voting records
(define-map votes
  { proposal-id: uint, voter: principal }
  { vote: bool, voting-power: uint }
)

;; Subdomain support
(define-map subdomains
  { parent-domain: (string-ascii 64), subdomain: (string-ascii 32) }
  {
    owner: principal,
    resolver: (string-ascii 256),
    authorized-by-parent: bool
  }
)

;; Domain transfer approvals
(define-map transfer-approvals
  { domain: (string-ascii 64) }
  { approved-to: principal, approval-expiry: uint }
)

;; =====================================================
;; DATA VARIABLES
;; =====================================================

(define-data-var total-domains uint u0)
(define-data-var total-liquidity uint u0)
(define-data-var treasury-balance uint u0)
(define-data-var next-proposal-id uint u1)
(define-data-var governance-enabled bool true)
(define-data-var contract-paused bool false)

;; =====================================================
;; INITIALIZATION
;; =====================================================

;; Initialize pricing tiers
(map-set pricing-tiers { tier: u1 } { min-length: u3, max-length: u5, base-cost: u5000000, multiplier: u200 })
(map-set pricing-tiers { tier: u2 } { min-length: u6, max-length: u10, base-cost: u2000000, multiplier: u150 })
(map-set pricing-tiers { tier: u3 } { min-length: u11, max-length: u20, base-cost: u1000000, multiplier: u100 })
(map-set pricing-tiers { tier: u4 } { min-length: u21, max-length: u63, base-cost: u500000, multiplier: u50 })

;; =====================================================
;; HELPER FUNCTIONS
;; =====================================================

;; Validate domain name format
(define-private (is-valid-domain (domain (string-ascii 64)))
  (let ((domain-length (len domain)))
    (and
      (>= domain-length DOMAIN_MIN_LENGTH)
      (<= domain-length DOMAIN_MAX_LENGTH)
      (is-eq (index-of domain ".") none) ;; No dots allowed in base domains
    )
  )
)

;; Get pricing tier for domain length
(define-private (get-pricing-tier (domain-length uint))
  (if (<= domain-length u5) u1
    (if (<= domain-length u10) u2
      (if (<= domain-length u20) u3 u4)
    )
  )
)

;; Calculate registration cost
(define-private (calculate-registration-cost (domain (string-ascii 64)) (periods uint))
  (let (
    (domain-length (len domain))
    (tier (get-pricing-tier domain-length))
    (tier-data (unwrap-panic (map-get? pricing-tiers { tier: tier })))
  )
    (* (get base-cost tier-data) 
       periods 
       (get multiplier tier-data)
       (/ u1 u100))
  )
)

;; Check if domain is expired
(define-private (is-domain-expired (domain (string-ascii 64)))
  (match (map-get? domains { domain: domain })
    domain-data (< (get expiry-block domain-data) stacks-block-height)
    true
  )
)

;; Calculate liquidity rewards
(define-private (calculate-liquidity-rewards (provider principal) (blocks-elapsed uint))
  (match (map-get? liquidity-providers { provider: provider })
    provider-data 
      (/ (* (get stx-provided provider-data) LIQUIDITY_REWARD_RATE blocks-elapsed) u1000000)
    u0
  )
)

;; =====================================================
;; DOMAIN REGISTRATION FUNCTIONS
;; =====================================================

;; Register a new domain
(define-public (register-domain 
  (domain (string-ascii 64)) 
  (periods uint) 
  (resolver (string-ascii 256))
  (metadata (optional (string-utf8 512))))
  (let (
    (registration-cost (calculate-registration-cost domain periods))
    (expiry-block (+ stacks-block-height (* periods MIN_REGISTRATION_PERIOD)))
  )
    ;; Input validation
    (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)
    (asserts! (is-valid-domain domain) ERR_INVALID_DOMAIN_LENGTH)
    (asserts! (and (>= periods MIN_REGISTRATION_PERIOD) 
                   (<= periods MAX_REGISTRATION_PERIOD)) ERR_INVALID_REGISTRATION_PERIOD)
    (asserts! (is-none (map-get? domains { domain: domain })) ERR_DOMAIN_TAKEN)
    
    ;; Payment handling
    (try! (stx-transfer? registration-cost tx-sender (as-contract tx-sender)))
    
    ;; Register domain
    (map-set domains { domain: domain }
      {
        owner: tx-sender,
        resolver: resolver,
        expiry-block: expiry-block,
        registration-block: stacks-block-height,
        renewal-count: u0,
        liquidity-staked: u0,
        metadata: metadata
      }
    )
    
    ;; Update contract state
    (var-set total-domains (+ (var-get total-domains) u1))
    (var-set treasury-balance (+ (var-get treasury-balance) registration-cost))
    
    (ok { domain: domain, expiry-block: expiry-block, cost: registration-cost })
  )
)

;; Renew domain registration
(define-public (renew-domain (domain (string-ascii 64)) (periods uint))
  (let (
    (domain-data (unwrap! (map-get? domains { domain: domain }) ERR_DOMAIN_NOT_FOUND))
    (renewal-cost (calculate-registration-cost domain periods))
    (current-expiry (get expiry-block domain-data))
    (new-expiry (+ current-expiry (* periods MIN_REGISTRATION_PERIOD)))
  )
    ;; Validation
    (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get owner domain-data) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (and (>= periods MIN_REGISTRATION_PERIOD) 
                   (<= periods MAX_REGISTRATION_PERIOD)) ERR_INVALID_REGISTRATION_PERIOD)
    
    ;; Payment
    (try! (stx-transfer? renewal-cost tx-sender (as-contract tx-sender)))
    
    ;; Update domain
    (map-set domains { domain: domain }
      (merge domain-data {
        expiry-block: new-expiry,
        renewal-count: (+ (get renewal-count domain-data) u1)
      })
    )
    
    (var-set treasury-balance (+ (var-get treasury-balance) renewal-cost))
    (ok { domain: domain, new-expiry: new-expiry, cost: renewal-cost })
  )
)

;; Transfer domain ownership
(define-public (transfer-domain (domain (string-ascii 64)) (new-owner principal))
  (let (
    (domain-data (unwrap! (map-get? domains { domain: domain }) ERR_DOMAIN_NOT_FOUND))
  )
    ;; Validation
    (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get owner domain-data) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (not (is-domain-expired domain)) ERR_DOMAIN_EXPIRED)
    
    ;; Transfer domain
    (map-set domains { domain: domain }
      (merge domain-data { owner: new-owner })
    )
    
    ;; Clear any transfer approvals
    (map-delete transfer-approvals { domain: domain })
    
    (ok true)
  )
)

;; Update domain resolver
(define-public (update-resolver (domain (string-ascii 64)) (new-resolver (string-ascii 256)))
  (let (
    (domain-data (unwrap! (map-get? domains { domain: domain }) ERR_DOMAIN_NOT_FOUND))
  )
    ;; Validation
    (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get owner domain-data) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (not (is-domain-expired domain)) ERR_DOMAIN_EXPIRED)
    (asserts! (> (len new-resolver) u0) ERR_INVALID_RESOLVER)
    
    ;; Update resolver
    (map-set domains { domain: domain }
      (merge domain-data { resolver: new-resolver })
    )
    
    (ok true)
  )
)

;; =====================================================
;; LIQUIDITY PROVISION FUNCTIONS
;; =====================================================

;; Provide liquidity to back domains
(define-public (provide-liquidity (amount uint) (domains-to-back (list 10 (string-ascii 64))))
  (let (
    (provider-data (default-to 
      { stx-provided: u0, domains-backed: (list), rewards-earned: u0, entry-block: stacks-block-height }
      (map-get? liquidity-providers { provider: tx-sender })
    ))
  )
    ;; Validation
    (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Update provider data
    (map-set liquidity-providers { provider: tx-sender }
      {
        stx-provided: (+ (get stx-provided provider-data) amount),
        domains-backed: domains-to-back,
        rewards-earned: (get rewards-earned provider-data),
        entry-block: (get entry-block provider-data)
      }
    )
    
    ;; Update total liquidity
    (var-set total-liquidity (+ (var-get total-liquidity) amount))
    
    (ok amount)
  )
)

;; Claim liquidity rewards
(define-public (claim-liquidity-rewards)
  (let (
    (provider-data (unwrap! (map-get? liquidity-providers { provider: tx-sender }) ERR_UNAUTHORIZED))
    (blocks-elapsed (- stacks-block-height (get entry-block provider-data)))
    (rewards (calculate-liquidity-rewards tx-sender blocks-elapsed))
  )
    ;; Validation
    (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)
    (asserts! (> rewards u0) ERR_INVALID_AMOUNT)
    
    ;; Transfer rewards
    (try! (as-contract (stx-transfer? rewards tx-sender (as-contract tx-sender))))
    
    ;; Update provider data
    (map-set liquidity-providers { provider: tx-sender }
      (merge provider-data {
        rewards-earned: (+ (get rewards-earned provider-data) rewards),
        entry-block: stacks-block-height
      })
    )
    
    (ok rewards)
  )
)

;; =====================================================
;; GOVERNANCE FUNCTIONS
;; =====================================================

;; Create governance proposal
(define-public (create-proposal 
  (title (string-utf8 256))
  (description (string-utf8 1024))
  (proposal-type (string-ascii 32))
  (new-value uint))
  (let (
    (proposal-id (var-get next-proposal-id))
    (voting-end (+ stacks-block-height u14400)) ;; 1 month voting period
  )
    ;; Validation
    (asserts! (var-get governance-enabled) ERR_UNAUTHORIZED)
    (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)
    
    ;; Require domain ownership for proposal creation
    (asserts! (> (get-voting-power tx-sender) u0) ERR_UNAUTHORIZED)
    
    ;; Create proposal
    (map-set governance-proposals { proposal-id: proposal-id }
      {
        proposer: tx-sender,
        title: title,
        description: description,
        proposal-type: proposal-type,
        new-value: new-value,
        votes-for: u0,
        votes-against: u0,
        voting-end-block: voting-end,
        executed: false
      }
    )
    
    (var-set next-proposal-id (+ proposal-id u1))
    (ok proposal-id)
  )
)

;; Vote on proposal
(define-public (vote-on-proposal (proposal-id uint) (vote bool))
  (let (
    (proposal (unwrap! (map-get? governance-proposals { proposal-id: proposal-id }) ERR_PROPOSAL_NOT_FOUND))
    (voting-power (get-voting-power tx-sender))
  )
    ;; Validation
    (asserts! (var-get governance-enabled) ERR_UNAUTHORIZED)
    (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)
    (asserts! (< stacks-block-height (get voting-end-block proposal)) ERR_VOTING_ENDED)
    (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender })) ERR_ALREADY_VOTED)
    (asserts! (> voting-power u0) ERR_UNAUTHORIZED)
    
    ;; Record vote
    (map-set votes { proposal-id: proposal-id, voter: tx-sender }
      { vote: vote, voting-power: voting-power }
    )
    
    ;; Update proposal vote counts
    (map-set governance-proposals { proposal-id: proposal-id }
      (merge proposal {
        votes-for: (if vote (+ (get votes-for proposal) voting-power) (get votes-for proposal)),
        votes-against: (if vote (get votes-against proposal) (+ (get votes-against proposal) voting-power))
      })
    )
    
    (ok true)
  )
)

;; =====================================================
;; SUBDOMAIN FUNCTIONS
;; =====================================================

;; Create subdomain
(define-public (create-subdomain 
  (parent-domain (string-ascii 64))
  (subdomain-name (string-ascii 32))
  (subdomain-owner principal)
  (resolver (string-ascii 256)))
  (let (
    (parent-data (unwrap! (map-get? domains { domain: parent-domain }) ERR_DOMAIN_NOT_FOUND))
  )
    ;; Validation
    (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get owner parent-data) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (not (is-domain-expired parent-domain)) ERR_DOMAIN_EXPIRED)
    (asserts! (> (len subdomain-name) u0) ERR_INVALID_DOMAIN_LENGTH)
    
    ;; Create subdomain
    (map-set subdomains { parent-domain: parent-domain, subdomain: subdomain-name }
      {
        owner: subdomain-owner,
        resolver: resolver,
        authorized-by-parent: true
      }
    )
    
    (ok true)
  )
)

;; =====================================================
;; READ-ONLY FUNCTIONS
;; =====================================================

;; Get domain information
(define-read-only (get-domain-info (domain (string-ascii 64)))
  (map-get? domains { domain: domain })
)

;; Resolve domain to address
(define-read-only (resolve-domain (domain (string-ascii 64)))
  (match (map-get? domains { domain: domain })
    domain-data 
      (if (is-domain-expired domain)
        none
        (some (get resolver domain-data))
      )
    none
  )
)

;; Get voting power (based on domains owned + liquidity provided)
(define-read-only (get-voting-power (user principal))
  (let (
    (domains-owned (fold count-owned-domains (list 
      "example1" "example2" "example3" "example4" "example5"
    ) { user: user, count: u0 }))
    (liquidity-provided (default-to u0 
      (get stx-provided (map-get? liquidity-providers { provider: user }))
    ))
  )
    (+ (get count domains-owned) (/ liquidity-provided u1000000))
  )
)

;; Helper function for counting owned domains
(define-private (count-owned-domains (domain (string-ascii 64)) (acc { user: principal, count: uint }))
  (match (map-get? domains { domain: domain })
    domain-data
      (if (is-eq (get owner domain-data) (get user acc))
        { user: (get user acc), count: (+ (get count acc) u1) }
        acc
      )
    acc
  )
)

;; Get contract stats
(define-read-only (get-contract-stats)
  {
    total-domains: (var-get total-domains),
    total-liquidity: (var-get total-liquidity),
    treasury-balance: (var-get treasury-balance),
    contract-paused: (var-get contract-paused),
    governance-enabled: (var-get governance-enabled)
  }
)

;; Get liquidity provider info
(define-read-only (get-liquidity-provider-info (provider principal))
  (map-get? liquidity-providers { provider: provider })
)

;; Get proposal info
(define-read-only (get-proposal-info (proposal-id uint))
  (map-get? governance-proposals { proposal-id: proposal-id })
)

;; =====================================================
;; ADMIN FUNCTIONS
;; =====================================================

;; Emergency pause
(define-public (set-contract-paused (paused bool))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set contract-paused paused)
    (ok true)
  )
)

;; Toggle governance
(define-public (set-governance-enabled (enabled bool))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set governance-enabled enabled)
    (ok true)
  )
)

;; Update pricing tier (governance function)
(define-public (update-pricing-tier (tier uint) (min-length uint) (max-length uint) (base-cost uint) (multiplier uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (map-set pricing-tiers { tier: tier }
      { min-length: min-length, max-length: max-length, base-cost: base-cost, multiplier: multiplier }
    )
    (ok true)
  )
)