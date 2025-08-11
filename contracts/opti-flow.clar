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