;; ImpactAmplifier - Quadratic Funding Engine for Community Projects
;; A transparent funding protocol that scales support based on community consensus

;; Constants
(define-constant system-controller tx-sender)
(define-constant err-controller-only (err u100))
(define-constant err-data-not-found (err u101))
(define-constant err-data-conflict (err u102))
(define-constant err-value-invalid (err u103))
(define-constant err-pool-locked (err u104))
(define-constant err-pool-expired (err u105))
(define-constant err-vote-duplicate (err u106))
(define-constant err-permission-denied (err u107))

;; Data Variables
(define-data-var pool-sequence uint u0)
(define-data-var service-fee-bps uint u200) ;; 2% (in basis points)

;; Data Maps
(define-map funding-pools
  uint
  {
    pool-name: (string-ascii 50),
    pool-summary: (string-ascii 500),
    facilitator: principal,
    amplification-reserve: uint,
    vote-total: uint,
    activation-height: uint,
    expiration-height: uint,
    vote-enabled: bool,
    finalized: bool
  }
)

(define-map ventures
  { pool-id: uint, venture-id: uint }
  {
    creator: principal,
    venture-name: (string-ascii 50),
    venture-summary: (string-ascii 500),
    votes-accumulated: uint,
    voter-count: uint,
    enabled: bool
  }
)

(define-map venture-sequence
  uint
  uint
)

(define-map vote-registry
  { pool-id: uint, venture-id: uint, voter: principal }
  {
    vote-weight: uint,
    vote-height: uint
  }
)

(define-map venture-voters
  { pool-id: uint, venture-id: uint }
  (list 1000 principal)
)

;; Read-only functions
(define-read-only (get-funding-pool (pool-id uint))
  (map-get? funding-pools pool-id)
)

(define-read-only (get-venture (pool-id uint) (venture-id uint))
  (map-get? ventures { pool-id: pool-id, venture-id: venture-id })
)

(define-read-only (get-vote (pool-id uint) (venture-id uint) (voter principal))
  (map-get? vote-registry { pool-id: pool-id, venture-id: venture-id, voter: voter })
)

(define-read-only (get-pool-sequence)
  (var-get pool-sequence)
)

(define-read-only (get-venture-count (pool-id uint))
  (default-to u0 (map-get? venture-sequence pool-id))
)

;; Helper function for square root using lookup table approach
;; This calculates sqrt for common voter count values
(define-read-only (derive-sqrt (n uint))
  (if (<= n u1)
    n
    (if (<= n u4)
      u2
      (if (<= n u9)
        u3
        (if (<= n u16)
          u4
          (if (<= n u25)
            u5
            (if (<= n u36)
              u6
              (if (<= n u49)
                u7
                (if (<= n u64)
                  u8
                  (if (<= n u81)
                    u9
                    (if (<= n u100)
                      u10
                      (if (<= n u144)
                        u12
                        (if (<= n u196)
                          u14
                          (if (<= n u256)
                            u16
                            (if (<= n u400)
                              u20
                              (if (<= n u625)
                                u25
                                (if (<= n u900)
                                  u30
                                  (if (<= n u1600)
                                    u40
                                    (if (<= n u2500)
                                      u50
                                      (if (<= n u10000)
                                        u100
                                        (if (<= n u40000)
                                          u200
                                          (if (<= n u90000)
                                            u300
                                            (if (<= n u160000)
                                              u400
                                              (if (<= n u1000000)
                                                u1000
                                                u1000
                                              )
                                            )
                                          )
                                        )
                                      )
                                    )
                                  )
                                )
                              )
                            )
                          )
                        )
                      )
                    )
                  )
                )
              )
            )
          )
        )
      )
    )
  )
)

;; Calculate amplification reward for a venture using quadratic formula
(define-read-only (derive-amplification-reward (pool-id uint) (venture-id uint))
  (let
    (
      (pool-details (unwrap! (get-funding-pool pool-id) u0))
      (venture-details (unwrap! (get-venture pool-id venture-id) u0))
      (reserve-balance (get amplification-reserve pool-details))
      (voter-total (get voter-count venture-details))
    )
    ;; Quadratic funding formula: sqrt(voter-count) * base-amount
    ;; In production, calculate sum of sqrt of individual votes
    (if (> voter-total u0)
      (* (derive-sqrt voter-total) u1000000) ;; 1 STX per sqrt of voters
      u0
    )
  )
)

;; Public functions

;; Initialize a new funding pool
(define-public (activate-pool 
  (pool-name (string-ascii 50))
  (pool-summary (string-ascii 500))
  (duration-blocks uint))
  (let
    (
      (new-pool-id (+ (var-get pool-sequence) u1))
      (activation-height stacks-block-height)
      (expiration-height (+ stacks-block-height duration-blocks))
    )
    (map-set funding-pools new-pool-id {
      pool-name: pool-name,
      pool-summary: pool-summary,
      facilitator: tx-sender,
      amplification-reserve: u0,
      vote-total: u0,
      activation-height: activation-height,
      expiration-height: expiration-height,
      vote-enabled: true,
      finalized: false
    })
    (var-set pool-sequence new-pool-id)
    (map-set venture-sequence new-pool-id u0)
    (ok new-pool-id)
  )
)

;; Contribute to amplification reserve
(define-public (fund-reserve (pool-id uint) (amount uint))
  (let
    (
      (pool-details (unwrap! (get-funding-pool pool-id) err-data-not-found))
    )
    (asserts! (> amount u0) err-value-invalid)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set funding-pools pool-id
      (merge pool-details { amplification-reserve: (+ (get amplification-reserve pool-details) amount) })
    )
    (ok true)
  )
)

;; Submit a venture to a funding pool
(define-public (propose-venture
  (pool-id uint)
  (venture-name (string-ascii 50))
  (venture-summary (string-ascii 500)))
  (let
    (
      (pool-details (unwrap! (get-funding-pool pool-id) err-data-not-found))
      (current-venture-count (get-venture-count pool-id))
      (new-venture-id (+ current-venture-count u1))
    )
    (asserts! (get vote-enabled pool-details) err-pool-locked)
    (asserts! (< stacks-block-height (get expiration-height pool-details)) err-pool-expired)
    
    (map-set ventures 
      { pool-id: pool-id, venture-id: new-venture-id }
      {
        creator: tx-sender,
        venture-name: venture-name,
        venture-summary: venture-summary,
        votes-accumulated: u0,
        voter-count: u0,
        enabled: true
      }
    )
    (map-set venture-sequence pool-id new-venture-id)
    (ok new-venture-id)
  )
)

;; Cast vote for a venture
(define-public (cast-vote (pool-id uint) (venture-id uint) (amount uint))
  (let
    (
      (pool-details (unwrap! (get-funding-pool pool-id) err-data-not-found))
      (venture-details (unwrap! (get-venture pool-id venture-id) err-data-not-found))
      (existing-vote (get-vote pool-id venture-id tx-sender))
    )
    (asserts! (get vote-enabled pool-details) err-pool-locked)
    (asserts! (>= stacks-block-height (get activation-height pool-details)) err-pool-locked)
    (asserts! (< stacks-block-height (get expiration-height pool-details)) err-pool-expired)
    (asserts! (> amount u0) err-value-invalid)
    (asserts! (is-none existing-vote) err-vote-duplicate)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Record vote
    (map-set vote-registry
      { pool-id: pool-id, venture-id: venture-id, voter: tx-sender }
      { vote-weight: amount, vote-height: stacks-block-height }
    )
    
    ;; Update venture stats
    (map-set ventures
      { pool-id: pool-id, venture-id: venture-id }
      (merge venture-details {
        votes-accumulated: (+ (get votes-accumulated venture-details) amount),
        voter-count: (+ (get voter-count venture-details) u1)
      })
    )
    
    ;; Update pool stats
    (map-set funding-pools pool-id
      (merge pool-details {
        vote-total: (+ (get vote-total pool-details) amount)
      })
    )
    
    (ok true)
  )
)

;; Finalize funding pool and enable distributions
(define-public (conclude-pool (pool-id uint))
  (let
    (
      (pool-details (unwrap! (get-funding-pool pool-id) err-data-not-found))
    )
    (asserts! (is-eq tx-sender (get facilitator pool-details)) err-permission-denied)
    (asserts! (>= stacks-block-height (get expiration-height pool-details)) err-pool-locked)
    (asserts! (not (get finalized pool-details)) err-data-conflict)
    
    (map-set funding-pools pool-id
      (merge pool-details { finalized: true, vote-enabled: false })
    )
    (ok true)
  )
)

;; Claim funds (for creators after pool finalizes)
(define-public (collect-distribution (pool-id uint) (venture-id uint))
  (let
    (
      (pool-details (unwrap! (get-funding-pool pool-id) err-data-not-found))
      (venture-details (unwrap! (get-venture pool-id venture-id) err-data-not-found))
      (amplification-reward (derive-amplification-reward pool-id venture-id))
      (total-payout (+ (get votes-accumulated venture-details) amplification-reward))
    )
    (asserts! (is-eq tx-sender (get creator venture-details)) err-permission-denied)
    (asserts! (get finalized pool-details) err-pool-locked)
    
    ;; Transfer funds from contract to creator
    (try! (as-contract (stx-transfer? total-payout tx-sender (get creator venture-details))))
    
    ;; Mark venture as finalized
    (map-set ventures
      { pool-id: pool-id, venture-id: venture-id }
      (merge venture-details { enabled: false })
    )
    
    (ok total-payout)
  )
)

;; Admin function to modify service fee
(define-public (modify-service-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender system-controller) err-controller-only)
    (asserts! (<= new-fee u1000) err-value-invalid) ;; Max 10%
    (var-set service-fee-bps new-fee)
    (ok true)
  )
)