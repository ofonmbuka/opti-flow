;; OPTIFLOW - NEXT-GENERATION DECENTRALIZED OPTIONS MARKETPLACE

;; Title: OptiFlow - Institutional-Grade Options Trading Infrastructure
;;
;; Summary: A sophisticated decentralized derivatives platform empowering traders with 
;; advanced options strategies, leveraging Bitcoin's security model through Stacks L2 
;; for enterprise-level financial instruments trading.
;;
;; Description: OptiFlow transforms traditional options trading by delivering a 
;; permissionless, transparent, and highly efficient marketplace for digital asset 
;; derivatives. Our protocol seamlessly integrates automated market making, real-time 
;; oracle feeds, and risk-calibrated collateralization to create the premier destination 
;; for sophisticated DeFi options trading. Built with institutional requirements in mind, 
;; OptiFlow offers unparalleled capital efficiency, seamless settlement mechanics, and 
;; comprehensive portfolio management tools for the modern decentralized finance ecosystem.

;; CORE INTERFACES & TRAIT DEFINITIONS

;; Standard SIP-010 Fungible Token Interface Implementation
(define-trait sip-010-trait (
  (transfer
    (uint principal principal (optional (buff 34)))
    (response bool uint)
  )
  (get-balance
    (principal)
    (response uint uint)
  )
  (get-total-supply
    ()
    (response uint uint)
  )
  (get-decimals
    ()
    (response uint uint)
  )
  (get-token-uri
    ()
    (response (optional (string-utf8 256)) uint)
  )
  (get-name
    ()
    (response (string-ascii 32) uint)
  )
  (get-symbol
    ()
    (response (string-ascii 32) uint)
  )
))

;; ERROR CODE REGISTRY

;; Core Trading & Settlement Errors
(define-constant ERR-NOT-AUTHORIZED (err u1000))
(define-constant ERR-INSUFFICIENT-BALANCE (err u1001))
(define-constant ERR-INVALID-EXPIRY (err u1002))
(define-constant ERR-INVALID-STRIKE-PRICE (err u1003))
(define-constant ERR-OPTION-NOT-FOUND (err u1004))
(define-constant ERR-OPTION-EXPIRED (err u1005))
(define-constant ERR-INSUFFICIENT-COLLATERAL (err u1006))
(define-constant ERR-ALREADY-EXERCISED (err u1007))
(define-constant ERR-INVALID-PREMIUM (err u1008))

;; Input Validation & Security Errors
(define-constant ERR-INVALID-TOKEN (err u1009))
(define-constant ERR-INVALID-SYMBOL (err u1010))
(define-constant ERR-INVALID-TIMESTAMP (err u1011))
(define-constant ERR-INVALID-ADDRESS (err u1012))
(define-constant ERR-ZERO-ADDRESS (err u1013))
(define-constant ERR-EMPTY-SYMBOL (err u1014))

;; UTILITY FUNCTION LIBRARY

;; Mathematical utility for minimum value calculation
(define-private (get-min
    (a uint)
    (b uint)
  )
  (if (< a b)
    a
    b
  )
)

;; CORE DATA STRUCTURES & STORAGE MAPS

;; Primary Options Registry - Core contract storage
(define-map options
  uint
  {
    writer: principal, ;; Option creator/seller
    holder: (optional principal), ;; Option buyer/holder
    collateral-amount: uint, ;; Locked collateral amount
    strike-price: uint, ;; Exercise price threshold
    premium: uint, ;; Option purchase cost
    expiry: uint, ;; Expiration block height
    is-exercised: bool, ;; Exercise status flag
    option-type: (string-ascii 4), ;; "CALL" or "PUT" designation
    state: (string-ascii 9), ;; "ACTIVE" or "EXERCISED" status
  }
)

;; User Portfolio & Position Management System
(define-map user-positions
  principal
  {
    written-options: (list 10 uint), ;; Created option contracts
    held-options: (list 10 uint), ;; Purchased option contracts
    total-collateral-locked: uint, ;; Total locked collateral
  }
)

;; Token Security Whitelist Registry
(define-map approved-tokens
  principal
  bool
)

;; Oracle Price Feed Management System
(define-map price-feeds
  (string-ascii 10)
  {
    price: uint, ;; Current market price
    timestamp: uint, ;; Price update timestamp
    source: principal, ;; Oracle source address
  }
)

;; Trading Symbol Authorization Registry
(define-map allowed-symbols
  (string-ascii 10)
  bool
)

;; PROTOCOL STATE VARIABLES

;; Sequential Option Contract Identifier
(define-data-var next-option-id uint u1)

;; Protocol Governance & Configuration
(define-data-var contract-owner principal tx-sender)
(define-data-var protocol-fee-rate uint u100) ;; 1% = 100 basis points

;; CORE TRADING FUNCTIONS

;; CREATE NEW OPTION CONTRACT
;; Enables users to write (create) new option contracts with specified parameters
(define-public (write-option
    (token <sip-010-trait>)
    (collateral-amount uint)
    (strike-price uint)
    (premium uint)
    (expiry uint)
    (option-type (string-ascii 4))
  )
  (let (
      (option-id (var-get next-option-id))
      (current-time stacks-block-height)
      (token-principal (contract-of token))
    )
    ;; Comprehensive Input Validation Suite
    (asserts! (is-approved-token token-principal) ERR-INVALID-TOKEN)
    (asserts! (> expiry current-time) ERR-INVALID-EXPIRY)
    (asserts! (> strike-price u0) ERR-INVALID-STRIKE-PRICE)
    (asserts! (> premium u0) ERR-INVALID-PREMIUM)
    (asserts!
      (check-collateral-requirement collateral-amount strike-price option-type)
      ERR-INSUFFICIENT-COLLATERAL
    )

    ;; Secure Collateral Lock Mechanism
    (try! (contract-call? token transfer collateral-amount tx-sender
      (as-contract tx-sender) none
    ))

    ;; Create & Store Option Contract Record
    (map-set options option-id {
      writer: tx-sender,
      holder: none,
      collateral-amount: collateral-amount,
      strike-price: strike-price,
      premium: premium,
      expiry: expiry,
      is-exercised: false,
      option-type: option-type,
      state: "ACTIVE",
    })

    ;; Update Writer's Portfolio Tracking
    (let ((current-position (default-to {
        written-options: (list),
        held-options: (list),
        total-collateral-locked: u0,
      }
        (map-get? user-positions tx-sender)
      )))
      (map-set user-positions tx-sender
        (merge current-position {
          written-options: (unwrap-panic (as-max-len? (append (get written-options current-position) option-id)
            u10
          )),
          total-collateral-locked: (+ (get total-collateral-locked current-position) collateral-amount),
        })
      )
    )

    ;; Increment Global Option Counter
    (var-set next-option-id (+ option-id u1))
    (ok option-id)
  )
)

;; PURCHASE OPTION CONTRACT
;; Allows users to buy existing option contracts from writers
(define-public (buy-option
    (token <sip-010-trait>)
    (option-id uint)
  )
  (let (
      (option (unwrap! (map-get? options option-id) ERR-OPTION-NOT-FOUND))
      (premium (get premium option))
      (token-principal (contract-of token))
    )
    ;; Security & Validity Validation
    (asserts! (is-approved-token token-principal) ERR-INVALID-TOKEN)
    (asserts! (is-none (get holder option)) ERR-ALREADY-EXERCISED)
    (asserts! (< stacks-block-height (get expiry option)) ERR-OPTION-EXPIRED)

    ;; Execute Premium Payment to Writer
    (try! (contract-call? token transfer premium tx-sender (get writer option) none))

    ;; Transfer Option Ownership to Buyer
    (map-set options option-id (merge option { holder: (some tx-sender) }))

    ;; Update Buyer's Portfolio Records
    (let ((current-position (default-to {
        written-options: (list),
        held-options: (list),
        total-collateral-locked: u0,
      }
        (map-get? user-positions tx-sender)
      )))
      (map-set user-positions tx-sender
        (merge current-position { held-options: (unwrap-panic (as-max-len? (append (get held-options current-position) option-id) u10)) })
      )
    )

    (ok true)
  )
)

;; EXERCISE OPTION CONTRACT
;; Enables option holders to exercise their contracts for profit
(define-public (exercise-option
    (token <sip-010-trait>)
    (option-id uint)
  )
  (let (
      (option (unwrap! (map-get? options option-id) ERR-OPTION-NOT-FOUND))
      (current-price (get-current-price))
      (token-principal (contract-of token))
    )
    ;; Authorization & Validation Checks
    (asserts! (is-approved-token token-principal) ERR-INVALID-TOKEN)
    (asserts! (is-eq (some tx-sender) (get holder option)) ERR-NOT-AUTHORIZED)
    (asserts! (not (get is-exercised option)) ERR-ALREADY-EXERCISED)
    (asserts! (< stacks-block-height (get expiry option)) ERR-OPTION-EXPIRED)

    ;; Route to Option-Type Specific Exercise Logic
    (if (is-eq (get option-type option) "CALL")
      (exercise-call token option current-price)
      (exercise-put token option current-price)
    )
  )
)

;; PRIVATE HELPER FUNCTIONS

;; COLLATERAL REQUIREMENT VALIDATION
;; Ensures adequate collateral backing for option contracts
(define-private (check-collateral-requirement
    (amount uint)
    (strike uint)
    (option-type (string-ascii 4))
  )
  (if (is-eq option-type "CALL")
    (>= amount strike)
    (>= amount (/ (* strike u100000000) (get-current-price)))
  )
)

;; CALL OPTION EXERCISE EXECUTION
;; Handles the settlement mechanics for call option exercises
(define-private (exercise-call
    (token <sip-010-trait>)
    (option {
      writer: principal,
      holder: (optional principal),
      collateral-amount: uint,
      strike-price: uint,
      premium: uint,
      expiry: uint,
      is-exercised: bool,
      option-type: (string-ascii 4),
      state: (string-ascii 9),
    })
    (current-price uint)
  )
  (let (
      (profit (- current-price (get strike-price option)))
      (payout (get-min profit (get collateral-amount option)))
    )
    ;; Transfer Profit Payout to Option Holder
    (try! (as-contract (contract-call? token transfer payout tx-sender
      (unwrap! (get holder option) ERR-NOT-AUTHORIZED) none
    )))

    ;; Return Remaining Collateral to Option Writer
    (try! (as-contract (contract-call? token transfer (- (get collateral-amount option) payout)
      tx-sender (get writer option) none
    )))

    ;; Update Option Status to Exercised
    (map-set options (get-option-id option)
      (merge option {
        is-exercised: true,
        state: "EXERCISED",
      })
    )

    (ok true)
  )
)

;; PUT OPTION EXERCISE EXECUTION
;; Handles the settlement mechanics for put option exercises
(define-private (exercise-put
    (token <sip-010-trait>)
    (option {
      writer: principal,
      holder: (optional principal),
      collateral-amount: uint,
      strike-price: uint,
      premium: uint,
      expiry: uint,
      is-exercised: bool,
      option-type: (string-ascii 4),
      state: (string-ascii 9),
    })
    (current-price uint)
  )
  (let (
      (profit (- (get strike-price option) current-price))
      (payout (get-min profit (get collateral-amount option)))
    )
    ;; Transfer Profit Payout to Option Holder
    (try! (as-contract (contract-call? token transfer payout tx-sender
      (unwrap! (get holder option) ERR-NOT-AUTHORIZED) none
    )))

    ;; Return Remaining Collateral to Option Writer
    (try! (as-contract (contract-call? token transfer (- (get collateral-amount option) payout)
      tx-sender (get writer option) none
    )))

    ;; Update Option Status to Exercised
    (map-set options (get-option-id option)
      (merge option {
        is-exercised: true,
        state: "EXERCISED",
      })
    )

    (ok true)
  )
)

;; ORACLE & PRICING INFRASTRUCTURE

;; MARKET PRICE ORACLE INTEGRATION
;; Retrieves current market prices from trusted oracle sources
(define-private (get-current-price)
  (get price (unwrap! (map-get? price-feeds "BTC-USD") u0))
)

;; OPTION ID UTILITY FUNCTION
;; Helper function for option identification (placeholder implementation)
(define-private (get-option-id (option {
  writer: principal,
  holder: (optional principal),
  collateral-amount: uint,
  strike-price: uint,
  premium: uint,
  expiry: uint,
  is-exercised: bool,
  option-type: (string-ascii 4),
  state: (string-ascii 9),
}))
  (var-get next-option-id)
)

;; SECURITY & VALIDATION UTILITIES

;; TOKEN APPROVAL STATUS CHECKER
(define-private (is-approved-token (token principal))
  (default-to false (map-get? approved-tokens token))
)

;; SYMBOL AUTHORIZATION VALIDATOR
(define-private (is-allowed-symbol (symbol (string-ascii 10)))
  (default-to false (map-get? allowed-symbols symbol))
)

;; PRINCIPAL ADDRESS VALIDATION
(define-private (is-valid-principal (address principal))
  (and
    (not (is-eq address (as-contract tx-sender)))
    (not (is-eq address .base))
    (not (is-eq address tx-sender))
    true
  )
)

;; TRADING SYMBOL VALIDATION
(define-private (is-valid-symbol (symbol (string-ascii 10)))
  (and
    (not (is-eq symbol ""))
    (not (is-eq symbol " "))
    (>= (len symbol) u2)
  )
)

;; CRITICAL TOKEN PROTECTION
(define-private (is-critical-token (token principal))
  (or
    (is-eq token .wrapped-btc)
    (is-eq token .wrapped-stx)
  )
)

;; CRITICAL SYMBOL PROTECTION
(define-private (is-critical-symbol (symbol (string-ascii 10)))
  (or
    (is-eq symbol "BTC-USD")
    (is-eq symbol "STX-USD")
  )
)

;; PUBLIC READ-ONLY QUERY FUNCTIONS

;; OPTION CONTRACT DETAILS RETRIEVAL
(define-read-only (get-option (option-id uint))
  (map-get? options option-id)
)

;; USER PORTFOLIO INFORMATION QUERY
(define-read-only (get-user-position (user principal))
  (map-get? user-positions user)
)

;; PROTOCOL FEE RATE QUERY
(define-read-only (get-protocol-fee-rate)
  (var-get protocol-fee-rate)
)

;; ADMINISTRATIVE & GOVERNANCE FUNCTIONS

;; PROTOCOL FEE RATE MANAGEMENT
;; Allows contract owner to adjust protocol fee structure
(define-public (set-protocol-fee-rate (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (asserts! (<= new-rate u1000) ERR-INVALID-PREMIUM) ;; Maximum 10% fee cap
    (var-set protocol-fee-rate new-rate)
    (ok true)
  )
)

;; ORACLE PRICE FEED MANAGEMENT
;; Updates market price feeds from authorized oracle sources
(define-public (update-price-feed
    (symbol (string-ascii 10))
    (price uint)
    (timestamp uint)
  )
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (asserts! (is-allowed-symbol symbol) ERR-INVALID-SYMBOL)
    (asserts! (>= timestamp stacks-block-height) ERR-INVALID-TIMESTAMP)
    (asserts! (> price u0) ERR-INVALID-STRIKE-PRICE)

    (map-set price-feeds symbol {
      price: price,
      timestamp: timestamp,
      source: tx-sender,
    })
    (ok true)
  )
)

;; TOKEN WHITELIST MANAGEMENT
;; Controls which tokens are approved for options trading
(define-public (set-approved-token
    (token principal)
    (approved bool)
  )
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (asserts! (is-valid-principal token) ERR-INVALID-ADDRESS)
    (asserts! (not (is-eq token .base)) ERR-INVALID-TOKEN)

    ;; Critical Token Protection Mechanism
    (asserts! (or
      approved
      (not (is-critical-token token))
    )
      ERR-NOT-AUTHORIZED
    )

    (map-set approved-tokens token approved)
    (ok true)
  )
)

;; TRADING SYMBOL WHITELIST MANAGEMENT
;; Controls which trading symbols are authorized for price feeds
(define-public (set-allowed-symbol
    (symbol (string-ascii 10))
    (allowed bool)
  )
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (asserts! (is-valid-symbol symbol) ERR-EMPTY-SYMBOL)

    ;; Critical Symbol Protection Mechanism
    (asserts! (or
      allowed
      (not (is-critical-symbol symbol))
    )
      ERR-NOT-AUTHORIZED
    )

    (map-set allowed-symbols symbol allowed)
    (ok true)
  )
)
