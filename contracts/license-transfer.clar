(define-constant contract-owner tx-sender)
(define-constant err-transfer-not-found (err u200))
(define-constant err-insufficient-hours (err u201))
(define-constant err-invalid-price (err u202))
(define-constant err-own-transfer (err u203))
(define-constant err-expired-license (err u204))

(define-map transfer-offers
  { offer-id: uint }
  {
    seller: principal,
    license-id: uint,
    hours-available: uint,
    price-per-hour: uint,
    created-at: uint,
    expires-at: uint
  })

(define-map user-transfer-count { user: principal } { count: uint })
(define-data-var next-offer-id uint u1)
(define-data-var transfer-fee-rate uint u3)

(define-public (create-transfer-offer (license-id uint) (hours uint) (price-per-hour uint))
  (let (
    (offer-id (var-get next-offer-id))
    (subscription (unwrap! (contract-call? .Pay-Per-Use-Tokenized-Licenses get-user-subscription tx-sender license-id) err-transfer-not-found))
    (remaining-blocks (- (get expires-at subscription) stacks-block-height))
    (remaining-hours (/ remaining-blocks u144))
    (user-count (default-to { count: u0 } (map-get? user-transfer-count { user: tx-sender })))
  )
    (asserts! (> remaining-blocks u0) err-expired-license)
    (asserts! (<= hours remaining-hours) err-insufficient-hours)
    (asserts! (> price-per-hour u0) err-invalid-price)
    (map-set transfer-offers
      { offer-id: offer-id }
      {
        seller: tx-sender,
        license-id: license-id,
        hours-available: hours,
        price-per-hour: price-per-hour,
        created-at: stacks-block-height,
        expires-at: (+ stacks-block-height u1440)
      })
    (map-set user-transfer-count
      { user: tx-sender }
      { count: (+ (get count user-count) u1) })
    (var-set next-offer-id (+ offer-id u1))
    (ok offer-id)))

(define-public (execute-transfer (offer-id uint))
  (let (
    (offer (unwrap! (map-get? transfer-offers { offer-id: offer-id }) err-transfer-not-found))
    (seller (get seller offer))
    (total-cost (* (get hours-available offer) (get price-per-hour offer)))
    (transfer-fee (/ (* total-cost (var-get transfer-fee-rate)) u100))
    (seller-amount (- total-cost transfer-fee))
  )
    (asserts! (not (is-eq tx-sender seller)) err-own-transfer)
    (asserts! (> (get expires-at offer) stacks-block-height) err-transfer-not-found)
    (try! (stx-transfer? seller-amount tx-sender seller))
    (try! (stx-transfer? transfer-fee tx-sender contract-owner))
    (try! (contract-call? .Pay-Per-Use-Tokenized-Licenses purchase-license 
           (get license-id offer) (get hours-available offer)))
    (map-delete transfer-offers { offer-id: offer-id })
    (ok true)))

(define-public (cancel-transfer-offer (offer-id uint))
  (let ((offer (unwrap! (map-get? transfer-offers { offer-id: offer-id }) err-transfer-not-found)))
    (asserts! (is-eq tx-sender (get seller offer)) err-transfer-not-found)
    (map-delete transfer-offers { offer-id: offer-id })
    (ok true)))

(define-read-only (get-transfer-offer (offer-id uint))
  (map-get? transfer-offers { offer-id: offer-id }))

(define-read-only (get-user-transfer-count (user principal))
  (default-to { count: u0 } (map-get? user-transfer-count { user: user })))
