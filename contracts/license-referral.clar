(define-constant err-invalid-referral (err u300))
(define-constant err-self-referral (err u301))
(define-constant err-owner-only (err u302))
(define-constant err-already-referred (err u303))

(define-map referral-codes
  { code: (string-ascii 20) }
  { referrer: principal, created-at: uint })

(define-map user-referrer
  { user: principal }
  { referrer: principal, referred-at: uint })

(define-map referrer-stats
  { referrer: principal }
  { 
    total-referrals: uint,
    total-rewards: uint,
    pending-rewards: uint,
    active-referrals: uint
  })

(define-map referral-rewards
  { referrer: principal, referee: principal }
  { total-earned: uint, last-purchase-at: uint })

(define-data-var reward-percentage uint u10)
(define-data-var min-purchase-for-reward uint u100)

(define-public (create-referral-code (code (string-ascii 20)))
  (begin
    (asserts! (is-none (map-get? referral-codes { code: code })) err-invalid-referral)
    (map-set referral-codes
      { code: code }
      { referrer: tx-sender, created-at: stacks-block-height })
    (ok true)))

(define-public (register-referral (code (string-ascii 20)))
  (let (
    (referral-data (unwrap! (map-get? referral-codes { code: code }) err-invalid-referral))
    (referrer (get referrer referral-data))
  )
    (asserts! (not (is-eq tx-sender referrer)) err-self-referral)
    (asserts! (is-none (map-get? user-referrer { user: tx-sender })) err-already-referred)
    (map-set user-referrer
      { user: tx-sender }
      { referrer: referrer, referred-at: stacks-block-height })
    (let ((stats (default-to { total-referrals: u0, total-rewards: u0, pending-rewards: u0, active-referrals: u0 }
                              (map-get? referrer-stats { referrer: referrer }))))
      (map-set referrer-stats
        { referrer: referrer }
        (merge stats { 
          total-referrals: (+ (get total-referrals stats) u1),
          active-referrals: (+ (get active-referrals stats) u1)
        })))
    (ok referrer)))

(define-public (process-referral-reward (referee principal) (purchase-amount uint))
  (match (map-get? user-referrer { user: referee })
    referral-info
      (let (
        (referrer (get referrer referral-info))
        (reward-amount (/ (* purchase-amount (var-get reward-percentage)) u100))
      )
        (if (>= purchase-amount (var-get min-purchase-for-reward))
          (begin
            (let ((stats (default-to { total-referrals: u0, total-rewards: u0, pending-rewards: u0, active-referrals: u0 }
                                     (map-get? referrer-stats { referrer: referrer }))))
              (map-set referrer-stats
                { referrer: referrer }
                (merge stats { 
                  total-rewards: (+ (get total-rewards stats) reward-amount),
                  pending-rewards: (+ (get pending-rewards stats) reward-amount)
                })))
            (let ((reward-data (default-to { total-earned: u0, last-purchase-at: u0 }
                                           (map-get? referral-rewards { referrer: referrer, referee: referee }))))
              (map-set referral-rewards
                { referrer: referrer, referee: referee }
                { total-earned: (+ (get total-earned reward-data) reward-amount),
                  last-purchase-at: stacks-block-height }))
            (ok reward-amount))
          (ok u0)))
    (ok u0)))

(define-public (claim-rewards)
  (let (
    (stats (unwrap! (map-get? referrer-stats { referrer: tx-sender }) err-invalid-referral))
    (pending (get pending-rewards stats))
  )
    (asserts! (> pending u0) err-invalid-referral)
    (try! (as-contract (stx-transfer? pending tx-sender tx-sender)))
    (map-set referrer-stats
      { referrer: tx-sender }
      (merge stats { pending-rewards: u0 }))
    (ok pending)))

(define-read-only (get-referral-code-owner (code (string-ascii 20)))
  (map-get? referral-codes { code: code }))

(define-read-only (get-user-referrer (user principal))
  (map-get? user-referrer { user: user }))

(define-read-only (get-referrer-stats (referrer principal))
  (map-get? referrer-stats { referrer: referrer }))

(define-read-only (get-reward-between (referrer principal) (referee principal))
  (map-get? referral-rewards { referrer: referrer, referee: referee }))
