;; CollectiveEngine - Democratic Resource Allocation Protocol
;; A quadratic funding system for grassroots empowerment on Stacks

;; Constants
(define-constant governance-authority tx-sender)
(define-constant err-authority-required (err u100))
(define-constant err-record-missing (err u101))
(define-constant err-record-conflict (err u102))
(define-constant err-value-rejected (err u103))
(define-constant err-cycle-paused (err u104))
(define-constant err-cycle-complete (err u105))
(define-constant err-allocation-exists (err u106))
(define-constant err-authorization-failed (err u107))

;; Data Variables
(define-data-var cycle-tracker uint u0)
(define-data-var network-fee-bps uint u200) ;; 2% (in basis points)

;; Data Maps
(define-map allocation-cycles
  uint
  {
    cycle-name: (string-ascii 50),
    cycle-overview: (string-ascii 500),
    steward: principal,
    boost-treasury: uint,
    total-allocations: uint,
    start-height: uint,
    end-height: uint,
    is-active: bool,
    is-finalized: bool
  }
)

(define-map proposals
  { cycle-id: uint, proposal-id: uint }
  {
    proposer: principal,
    proposal-name: (string-ascii 50),
    proposal-overview: (string-ascii 500),
    allocations-total: uint,
    supporter-count: uint,
    is-active: bool
  }
)

(define-map proposal-tracker
  uint
  uint
)

(define-map allocation-ledger
  { cycle-id: uint, proposal-id: uint, supporter: principal }
  {
    allocation-amount: uint,
    allocation-height: uint
  }
)

(define-map proposal-supporters
  { cycle-id: uint, proposal-id: uint }
  (list 1000 principal)
)

;; Read-only functions
(define-read-only (get-allocation-cycle (cycle-id uint))
  (map-get? allocation-cycles cycle-id)
)

(define-read-only (get-proposal (cycle-id uint) (proposal-id uint))
  (map-get? proposals { cycle-id: cycle-id, proposal-id: proposal-id })
)

(define-read-only (get-allocation-ledger (cycle-id uint) (proposal-id uint) (supporter principal))
  (map-get? allocation-ledger { cycle-id: cycle-id, proposal-id: proposal-id, supporter: supporter })
)

(define-read-only (get-cycle-tracker)
  (var-get cycle-tracker)
)

(define-read-only (get-proposal-count (cycle-id uint))
  (default-to u0 (map-get? proposal-tracker cycle-id))
)

;; Helper function for square root using lookup table approach
;; This calculates sqrt for common supporter count values
(define-read-only (calculate-sqrt (n uint))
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

;; Calculate boost reward for a proposal using quadratic formula
(define-read-only (compute-boost-reward (cycle-id uint) (proposal-id uint))
  (let
    (
      (cycle-data (unwrap! (get-allocation-cycle cycle-id) u0))
      (proposal-data (unwrap! (get-proposal cycle-id proposal-id) u0))
      (treasury-balance (get boost-treasury cycle-data))
      (supporter-total (get supporter-count proposal-data))
    )
    ;; Quadratic funding formula: sqrt(supporter-count) * base-amount
    ;; In production, calculate sum of sqrt of individual allocations
    (if (> supporter-total u0)
      (* (calculate-sqrt supporter-total) u1000000) ;; 1 STX per sqrt of supporters
      u0
    )
  )
)

;; Public functions

;; Initialize a new allocation cycle
(define-public (initiate-cycle 
  (cycle-name (string-ascii 50))
  (cycle-overview (string-ascii 500))
  (duration-blocks uint))
  (let
    (
      (new-cycle-id (+ (var-get cycle-tracker) u1))
      (start-height stacks-block-height)
      (end-height (+ stacks-block-height duration-blocks))
    )
    (map-set allocation-cycles new-cycle-id {
      cycle-name: cycle-name,
      cycle-overview: cycle-overview,
      steward: tx-sender,
      boost-treasury: u0,
      total-allocations: u0,
      start-height: start-height,
      end-height: end-height,
      is-active: true,
      is-finalized: false
    })
    (var-set cycle-tracker new-cycle-id)
    (map-set proposal-tracker new-cycle-id u0)
    (ok new-cycle-id)
  )
)

;; Contribute to boost treasury
(define-public (fund-treasury (cycle-id uint) (amount uint))
  (let
    (
      (cycle-data (unwrap! (get-allocation-cycle cycle-id) err-record-missing))
    )
    (asserts! (> amount u0) err-value-rejected)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set allocation-cycles cycle-id
      (merge cycle-data { boost-treasury: (+ (get boost-treasury cycle-data) amount) })
    )
    (ok true)
  )
)

;; Add a proposal to an allocation cycle
(define-public (submit-proposal
  (cycle-id uint)
  (proposal-name (string-ascii 50))
  (proposal-overview (string-ascii 500)))
  (let
    (
      (cycle-data (unwrap! (get-allocation-cycle cycle-id) err-record-missing))
      (current-proposal-count (get-proposal-count cycle-id))
      (new-proposal-id (+ current-proposal-count u1))
    )
    (asserts! (get is-active cycle-data) err-cycle-paused)
    (asserts! (< stacks-block-height (get end-height cycle-data)) err-cycle-complete)
    
    (map-set proposals 
      { cycle-id: cycle-id, proposal-id: new-proposal-id }
      {
        proposer: tx-sender,
        proposal-name: proposal-name,
        proposal-overview: proposal-overview,
        allocations-total: u0,
        supporter-count: u0,
        is-active: true
      }
    )
    (map-set proposal-tracker cycle-id new-proposal-id)
    (ok new-proposal-id)
  )
)

;; Make allocation to a proposal
(define-public (allocate-resources (cycle-id uint) (proposal-id uint) (amount uint))
  (let
    (
      (cycle-data (unwrap! (get-allocation-cycle cycle-id) err-record-missing))
      (proposal-data (unwrap! (get-proposal cycle-id proposal-id) err-record-missing))
      (prior-allocation (get-allocation-ledger cycle-id proposal-id tx-sender))
    )
    (asserts! (get is-active cycle-data) err-cycle-paused)
    (asserts! (>= stacks-block-height (get start-height cycle-data)) err-cycle-paused)
    (asserts! (< stacks-block-height (get end-height cycle-data)) err-cycle-complete)
    (asserts! (> amount u0) err-value-rejected)
    (asserts! (is-none prior-allocation) err-allocation-exists)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Record allocation
    (map-set allocation-ledger
      { cycle-id: cycle-id, proposal-id: proposal-id, supporter: tx-sender }
      { allocation-amount: amount, allocation-height: stacks-block-height }
    )
    
    ;; Update proposal stats
    (map-set proposals
      { cycle-id: cycle-id, proposal-id: proposal-id }
      (merge proposal-data {
        allocations-total: (+ (get allocations-total proposal-data) amount),
        supporter-count: (+ (get supporter-count proposal-data) u1)
      })
    )
    
    ;; Update cycle stats
    (map-set allocation-cycles cycle-id
      (merge cycle-data {
        total-allocations: (+ (get total-allocations cycle-data) amount)
      })
    )
    
    (ok true)
  )
)

;; Finalize allocation cycle and enable distributions
(define-public (finalize-cycle (cycle-id uint))
  (let
    (
      (cycle-data (unwrap! (get-allocation-cycle cycle-id) err-record-missing))
    )
    (asserts! (is-eq tx-sender (get steward cycle-data)) err-authorization-failed)
    (asserts! (>= stacks-block-height (get end-height cycle-data)) err-cycle-paused)
    (asserts! (not (get is-finalized cycle-data)) err-record-conflict)
    
    (map-set allocation-cycles cycle-id
      (merge cycle-data { is-finalized: true, is-active: false })
    )
    (ok true)
  )
)

;; Claim funds (for proposers after cycle finalizes)
(define-public (claim-distribution (cycle-id uint) (proposal-id uint))
  (let
    (
      (cycle-data (unwrap! (get-allocation-cycle cycle-id) err-record-missing))
      (proposal-data (unwrap! (get-proposal cycle-id proposal-id) err-record-missing))
      (boost-reward (compute-boost-reward cycle-id proposal-id))
      (total-distribution (+ (get allocations-total proposal-data) boost-reward))
    )
    (asserts! (is-eq tx-sender (get proposer proposal-data)) err-authorization-failed)
    (asserts! (get is-finalized cycle-data) err-cycle-paused)
    
    ;; Transfer funds from contract to proposer
    (try! (as-contract (stx-transfer? total-distribution tx-sender (get proposer proposal-data))))
    
    ;; Mark proposal as finalized
    (map-set proposals
      { cycle-id: cycle-id, proposal-id: proposal-id }
      (merge proposal-data { is-active: false })
    )
    
    (ok total-distribution)
  )
)

;; Admin function to modify network fee
(define-public (update-network-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender governance-authority) err-authority-required)
    (asserts! (<= new-fee u1000) err-value-rejected) ;; Max 10%
    (var-set network-fee-bps new-fee)
    (ok true)
  )
)