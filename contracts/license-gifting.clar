(define-constant err-gift-not-found (err u400))
(define-constant err-voucher-not-found (err u401))
(define-constant err-voucher-expired (err u402))
(define-constant err-voucher-claimed (err u403))
(define-constant err-invalid-hours (err u404))
(define-constant err-self-gift (err u405))
(define-constant err-owner-only (err u406))

(define-map gift-cards
  { gift-id: uint }
  {
    sender: principal,
    recipient: principal,
    license-id: uint,
    hours: uint,
    message: (string-ascii 100),
    created-at: uint,
    claimed: bool
  })

(define-map voucher-codes
  { code: (string-ascii 30) }
  {
    license-id: uint,
    hours: uint,
    max-uses: uint,
    current-uses: uint,
    expires-at: uint,
    creator: principal
  })

(define-map voucher-claims
  { user: principal, code: (string-ascii 30) }
  { claimed-at: uint })

(define-data-var next-gift-id uint u1)

(define-public (create-gift (recipient principal) (license-id uint) (hours uint) (message (string-ascii 100)))
  (let ((gift-id (var-get next-gift-id)))
    (asserts! (not (is-eq tx-sender recipient)) err-self-gift)
    (asserts! (> hours u0) err-invalid-hours)
    (try! (contract-call? .Pay-Per-Use-Tokenized-Licenses purchase-license license-id hours))
    (map-set gift-cards
      { gift-id: gift-id }
      {
        sender: tx-sender,
        recipient: recipient,
        license-id: license-id,
        hours: hours,
        message: message,
        created-at: stacks-block-height,
        claimed: false
      })
    (var-set next-gift-id (+ gift-id u1))
    (ok gift-id)))

(define-public (claim-gift (gift-id uint))
  (let ((gift (unwrap! (map-get? gift-cards { gift-id: gift-id }) err-gift-not-found)))
    (asserts! (is-eq tx-sender (get recipient gift)) err-gift-not-found)
    (asserts! (not (get claimed gift)) err-voucher-claimed)
    (try! (contract-call? .Pay-Per-Use-Tokenized-Licenses purchase-license 
           (get license-id gift) (get hours gift)))
    (map-set gift-cards { gift-id: gift-id } (merge gift { claimed: true }))
    (ok true)))

(define-public (create-voucher (code (string-ascii 30)) (license-id uint) (hours uint) (max-uses uint) (valid-blocks uint))
  (begin
    (asserts! (is-none (map-get? voucher-codes { code: code })) err-voucher-not-found)
    (asserts! (> hours u0) err-invalid-hours)
    (map-set voucher-codes
      { code: code }
      {
        license-id: license-id,
        hours: hours,
        max-uses: max-uses,
        current-uses: u0,
        expires-at: (+ stacks-block-height valid-blocks),
        creator: tx-sender
      })
    (ok true)))

(define-public (redeem-voucher (code (string-ascii 30)))
  (let ((voucher (unwrap! (map-get? voucher-codes { code: code }) err-voucher-not-found)))
    (asserts! (is-none (map-get? voucher-claims { user: tx-sender, code: code })) err-voucher-claimed)
    (asserts! (> (get expires-at voucher) stacks-block-height) err-voucher-expired)
    (asserts! (< (get current-uses voucher) (get max-uses voucher)) err-voucher-claimed)
    (try! (contract-call? .Pay-Per-Use-Tokenized-Licenses purchase-license 
           (get license-id voucher) (get hours voucher)))
    (map-set voucher-codes
      { code: code }
      (merge voucher { current-uses: (+ (get current-uses voucher) u1) }))
    (map-set voucher-claims
      { user: tx-sender, code: code }
      { claimed-at: stacks-block-height })
    (ok true)))

(define-read-only (get-gift (gift-id uint))
  (map-get? gift-cards { gift-id: gift-id }))

(define-read-only (get-voucher (code (string-ascii 30)))
  (map-get? voucher-codes { code: code }))

(define-read-only (has-claimed-voucher (user principal) (code (string-ascii 30)))
  (is-some (map-get? voucher-claims { user: user, code: code })))
