;; ChainReceipt - Immutable Receipt Generation System
;; An immutable receipt generation system with tax authority integration and audit trail verification

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-receipt-not-found (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-already-verified (err u104))
(define-constant err-not-tax-authority (err u105))
(define-constant err-receipt-already-exists (err u106))

;; Data Variables
(define-data-var receipt-nonce uint u0)
(define-data-var tax-authority-enabled bool true)

;; Data Maps

;; Store receipt details
(define-map receipts
  { receipt-id: uint }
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
)

;; Track authorized tax authorities
(define-map tax-authorities
  { authority: principal }
  { authorized: bool, name: (string-utf8 64) }
)

;; Audit trail for each receipt
(define-map audit-trail
  { receipt-id: uint, entry-index: uint }
  {
    action: (string-utf8 64),
    actor: principal,
    timestamp: uint,
    details: (string-utf8 256)
  }
)

;; Track audit trail entry count per receipt
(define-map receipt-audit-count
  { receipt-id: uint }
  { count: uint }
)

;; Track receipts by merchant
(define-map merchant-receipt-count
  { merchant: principal }
  { count: uint }
)

;; Track receipts by customer
(define-map customer-receipt-count
  { customer: principal }
  { count: uint }
)

;; Private Functions

;; Add an audit trail entry
(define-private (add-audit-entry (receipt-id uint) (action (string-utf8 64)) (details (string-utf8 256)))
  (let
    (
      (current-count (default-to u0 (get count (map-get? receipt-audit-count { receipt-id: receipt-id }))))
    )
    (map-set audit-trail
      { receipt-id: receipt-id, entry-index: current-count }
      {
        action: action,
        actor: tx-sender,
        timestamp: stacks-block-height,
        details: details
      }
    )
    (map-set receipt-audit-count
      { receipt-id: receipt-id }
      { count: (+ current-count u1) }
    )
    true
  )
)

;; Read-Only Functions

;; Get receipt details
(define-read-only (get-receipt (receipt-id uint))
  (ok (map-get? receipts { receipt-id: receipt-id }))
)

;; Get audit trail entry
(define-read-only (get-audit-entry (receipt-id uint) (entry-index uint))
  (ok (map-get? audit-trail { receipt-id: receipt-id, entry-index: entry-index }))
)

;; Get total audit entries for a receipt
(define-read-only (get-audit-entry-count (receipt-id uint))
  (ok (default-to u0 (get count (map-get? receipt-audit-count { receipt-id: receipt-id }))))
)

;; Check if principal is a tax authority
(define-read-only (is-tax-authority (authority principal))
  (default-to false (get authorized (map-get? tax-authorities { authority: authority })))
)

;; Get tax authority details
(define-read-only (get-tax-authority (authority principal))
  (ok (map-get? tax-authorities { authority: authority }))
)

;; Get merchant receipt count
(define-read-only (get-merchant-receipt-count (merchant principal))
  (ok (default-to u0 (get count (map-get? merchant-receipt-count { merchant: merchant }))))
)

;; Get customer receipt count
(define-read-only (get-customer-receipt-count (customer principal))
  (ok (default-to u0 (get count (map-get? customer-receipt-count { customer: customer }))))
)

;; Get current receipt nonce
(define-read-only (get-receipt-nonce)
  (ok (var-get receipt-nonce))
)

;; Public Functions

;; Register a new tax authority (owner only)
(define-public (register-tax-authority (authority principal) (name (string-utf8 64)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set tax-authorities
      { authority: authority }
      { authorized: true, name: name }
    ))
  )
)

;; Revoke tax authority (owner only)
(define-public (revoke-tax-authority (authority principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set tax-authorities
      { authority: authority }
      { authorized: false, name: u"" }
    ))
  )
)

;; Generate a new receipt
(define-public (generate-receipt
    (customer principal)
    (amount uint)
    (tax-amount uint)
    (description (string-utf8 256)))
  (let
    (
      (receipt-id (var-get receipt-nonce))
      (merchant tx-sender)
      (merchant-count (default-to u0 (get count (map-get? merchant-receipt-count { merchant: merchant }))))
      (customer-count (default-to u0 (get count (map-get? customer-receipt-count { customer: customer }))))
    )
    ;; Validate amount
    (asserts! (> amount u0) err-invalid-amount)

    ;; Check receipt doesn't already exist
    (asserts! (is-none (map-get? receipts { receipt-id: receipt-id })) err-receipt-already-exists)

    ;; Create receipt
    (map-set receipts
      { receipt-id: receipt-id }
      {
        merchant: merchant,
        customer: customer,
        amount: amount,
        tax-amount: tax-amount,
        description: description,
        timestamp: stacks-block-height,
        verified-by-tax-authority: false,
        tax-authority-verifier: none,
        verification-timestamp: none
      }
    )

    ;; Update counters
    (map-set merchant-receipt-count
      { merchant: merchant }
      { count: (+ merchant-count u1) }
    )

    (map-set customer-receipt-count
      { customer: customer }
      { count: (+ customer-count u1) }
    )

    ;; Add audit trail entry
    (add-audit-entry receipt-id u"CREATED" u"Receipt generated")

    ;; Increment nonce
    (var-set receipt-nonce (+ receipt-id u1))

    (ok receipt-id)
  )
)

;; Verify receipt by tax authority
(define-public (verify-receipt (receipt-id uint))
  (let
    (
      (receipt (unwrap! (map-get? receipts { receipt-id: receipt-id }) err-receipt-not-found))
    )
    ;; Check if sender is authorized tax authority
    (asserts! (is-tax-authority tx-sender) err-not-tax-authority)

    ;; Check if already verified
    (asserts! (not (get verified-by-tax-authority receipt)) err-already-verified)

    ;; Update receipt with verification
    (map-set receipts
      { receipt-id: receipt-id }
      (merge receipt {
        verified-by-tax-authority: true,
        tax-authority-verifier: (some tx-sender),
        verification-timestamp: (some stacks-block-height)
      })
    )

    ;; Add audit trail entry
    (add-audit-entry receipt-id u"VERIFIED" u"Verified by tax authority")

    (ok true)
  )
)

;; Add a note to receipt audit trail (merchant or customer only)
(define-public (add-receipt-note (receipt-id uint) (note (string-utf8 256)))
  (let
    (
      (receipt (unwrap! (map-get? receipts { receipt-id: receipt-id }) err-receipt-not-found))
    )
    ;; Check if sender is merchant or customer
    (asserts!
      (or
        (is-eq tx-sender (get merchant receipt))
        (is-eq tx-sender (get customer receipt))
      )
      err-not-authorized
    )

    ;; Add audit trail entry
    (add-audit-entry receipt-id u"NOTE_ADDED" note)

    (ok true)
  )
)

;; Toggle tax authority system (owner only)
(define-public (toggle-tax-authority-system (enabled bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (var-set tax-authority-enabled enabled))
  )
)
