(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-insufficient-payment (err u102))
(define-constant err-license-expired (err u103))
(define-constant err-license-inactive (err u104))
(define-constant err-already-exists (err u105))

(define-map licenses 
  { license-id: uint } 
  { 
    name: (string-ascii 50),
    price-per-hour: uint,
    max-duration: uint,
    active: bool,
    created-at: uint
  })

(define-map user-subscriptions
  { user: principal, license-id: uint }
  {
    expires-at: uint,
    purchased-at: uint,
    total-paid: uint,
    usage-hours: uint
  })

(define-map license-stats
  { license-id: uint }
  {
    total-users: uint,
    total-revenue: uint,
    total-hours-used: uint
  })

(define-data-var next-license-id uint u1)
(define-data-var platform-fee-rate uint u5)

(define-public (create-license (name (string-ascii 50)) (price-per-hour uint) (max-duration uint))
  (let ((license-id (var-get next-license-id)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (begin
      (map-set licenses 
        { license-id: license-id }
        {
          name: name,
          price-per-hour: price-per-hour,
          max-duration: max-duration,
          active: true,
          created-at: stacks-block-height
        })
      (map-set license-stats
        { license-id: license-id }
        {
          total-users: u0,
          total-revenue: u0,
          total-hours-used: u0
        })
      (var-set next-license-id (+ license-id u1))
      (ok license-id))))

(define-public (purchase-license (license-id uint) (hours uint))
  (let (
    (license (unwrap! (map-get? licenses { license-id: license-id }) err-not-found))
    (current-sub (map-get? user-subscriptions { user: tx-sender, license-id: license-id }))
    (total-cost (* (get price-per-hour license) hours))
    (platform-fee (/ (* total-cost (var-get platform-fee-rate)) u100))
    (stats (unwrap! (map-get? license-stats { license-id: license-id }) err-not-found))
  )
    (asserts! (get active license) err-license-inactive)
    (asserts! (<= hours (get max-duration license)) err-insufficient-payment)
    (try! (stx-transfer? total-cost tx-sender contract-owner))
    (let ((expires-at (+ stacks-block-height (* hours u144))))
      (map-set user-subscriptions
        { user: tx-sender, license-id: license-id }
        (match current-sub
          existing-sub {
            expires-at: (if (> (get expires-at existing-sub) stacks-block-height)
                          (+ (get expires-at existing-sub) (* hours u144))
                          expires-at),
            purchased-at: stacks-block-height,
            total-paid: (+ (get total-paid existing-sub) total-cost),
            usage-hours: (get usage-hours existing-sub)
          }
          {
            expires-at: expires-at,
            purchased-at: stacks-block-height,
            total-paid: total-cost,
            usage-hours: u0
          }))
      (map-set license-stats
        { license-id: license-id }
        {
          total-users: (if (is-none current-sub) (+ (get total-users stats) u1) (get total-users stats)),
          total-revenue: (+ (get total-revenue stats) total-cost),
          total-hours-used: (get total-hours-used stats)
        }))
    (ok true)))

(define-public (use-license (license-id uint))
  (let (
    (license (unwrap! (map-get? licenses { license-id: license-id }) err-not-found))
    (subscription (unwrap! (map-get? user-subscriptions { user: tx-sender, license-id: license-id }) err-not-found))
  )
    (asserts! (get active license) err-license-inactive)
    (asserts! (> (get expires-at subscription) stacks-block-height) err-license-expired)
    (map-set user-subscriptions
      { user: tx-sender, license-id: license-id }
      (merge subscription { usage-hours: (+ (get usage-hours subscription) u1) }))
    (let ((stats (unwrap! (map-get? license-stats { license-id: license-id }) err-not-found)))
      (map-set license-stats
        { license-id: license-id }
        (merge stats { total-hours-used: (+ (get total-hours-used stats) u1) })))
    (ok true)))

(define-public (toggle-license (license-id uint))
  (let ((license (unwrap! (map-get? licenses { license-id: license-id }) err-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set licenses
      { license-id: license-id }
      (merge license { active: (not (get active license)) }))
    (ok true)))

(define-public (update-platform-fee (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set platform-fee-rate new-rate)
    (ok true)))

(define-read-only (get-license (license-id uint))
  (map-get? licenses { license-id: license-id }))

(define-read-only (get-user-subscription (user principal) (license-id uint))
  (map-get? user-subscriptions { user: user, license-id: license-id }))

(define-read-only (get-license-stats (license-id uint))
  (map-get? license-stats { license-id: license-id }))

(define-read-only (is-license-valid (user principal) (license-id uint))
  (match (map-get? user-subscriptions { user: user, license-id: license-id })
    subscription (> (get expires-at subscription) stacks-block-height)
    false))

(define-read-only (get-remaining-time (user principal) (license-id uint))
  (match (map-get? user-subscriptions { user: user, license-id: license-id })
    subscription (if (> (get expires-at subscription) stacks-block-height)
                   (some (- (get expires-at subscription) stacks-block-height))
                   none)
    none))

(define-read-only (get-next-license-id)
  (var-get next-license-id))

(define-read-only (get-platform-fee-rate)
  (var-get platform-fee-rate))

(define-public (withdraw-earnings (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (as-contract (stx-transfer? amount (as-contract tx-sender) contract-owner))))
