;; Generator DAO - Community Power Generation Governance
;; A decentralized autonomous organization for funding and managing rural power generators

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u401))
(define-constant ERR-NOT-FOUND (err u404))
(define-constant ERR-INVALID-AMOUNT (err u400))
(define-constant ERR-PROPOSAL-EXISTS (err u409))
(define-constant ERR-ALREADY-VOTED (err u410))
(define-constant ERR-INSUFFICIENT-FUNDS (err u411))
(define-constant ERR-PROPOSAL-NOT-PASSED (err u412))
(define-constant ERR-ALREADY-EXECUTED (err u413))

;; Voting constants
(define-constant MIN-PROPOSAL-DEPOSIT u1000000) ;; 1 STX in microSTX
(define-constant VOTING-PERIOD u1440) ;; ~10 days in blocks
(define-constant QUORUM-THRESHOLD u51) ;; 51% quorum required
(define-constant PASSING-THRESHOLD u60) ;; 60% approval required

;; Data Variables
(define-data-var proposal-counter uint u0)
(define-data-var total-members uint u0)
(define-data-var treasury-balance uint u0)

;; Data Maps

;; Member registry
(define-map members
  principal
  {
    voting-power: uint,
    join-height: uint,
    total-contributions: uint,
    is-active: bool
  }
)

;; Proposal data
(define-map proposals
  uint
  {
    proposer: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    funding-amount: uint,
    generator-location: (string-ascii 200),
    generator-specs: (string-ascii 300),
    beneficiary-community: (string-ascii 100),
    start-height: uint,
    end-height: uint,
    yes-votes: uint,
    no-votes: uint,
    total-voted: uint,
    executed: bool,
    deposit: uint
  }
)

;; Vote tracking
(define-map votes
  { proposal-id: uint, voter: principal }
  { vote: bool, voting-power: uint }
)

;; Generator funding allocations
(define-map funded-generators
  uint
  {
    proposal-id: uint,
    allocated-amount: uint,
    disbursed-amount: uint,
    status: (string-ascii 20)
  }
)

;; Public Functions

;; Join the DAO as a member
(define-public (join-dao)
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? members caller)) ERR-PROPOSAL-EXISTS)
    (map-set members caller {
      voting-power: u1,
      join-height: u1,
      total-contributions: u0,
      is-active: true
    })
    (var-set total-members (+ (var-get total-members) u1))
    (ok true)
  )
)

;; Contribute funds to the DAO treasury
(define-public (contribute-funds (amount uint))
  (let
    (
      (caller tx-sender)
      (member-data (unwrap! (map-get? members caller) ERR-NOT-FOUND))
    )
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (try! (stx-transfer? amount caller (as-contract tx-sender)))
    (var-set treasury-balance (+ (var-get treasury-balance) amount))
    (map-set members caller {
      voting-power: (+ (get voting-power member-data) (/ amount u1000000)),
      join-height: (get join-height member-data),
      total-contributions: (+ (get total-contributions member-data) amount),
      is-active: (get is-active member-data)
    })
    (ok amount)
  )
)

;; Create a new generator funding proposal
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-ascii 500))
    (funding-amount uint)
    (generator-location (string-ascii 200))
    (generator-specs (string-ascii 300))
    (beneficiary-community (string-ascii 100))
  )
  (let
    (
      (caller tx-sender)
      (proposal-id (+ (var-get proposal-counter) u1))
      (member-data (unwrap! (map-get? members caller) ERR-NOT-FOUND))
    )
    (asserts! (>= funding-amount u1000000) ERR-INVALID-AMOUNT) ;; Min 1 STX
    (asserts! (get is-active member-data) ERR-UNAUTHORIZED)
    (try! (stx-transfer? MIN-PROPOSAL-DEPOSIT caller (as-contract tx-sender)))
    
    (map-set proposals proposal-id {
      proposer: caller,
      title: title,
      description: description,
      funding-amount: funding-amount,
      generator-location: generator-location,
      generator-specs: generator-specs,
      beneficiary-community: beneficiary-community,
      start-height: u1,
      end-height: (+ u1 VOTING-PERIOD),
      yes-votes: u0,
      no-votes: u0,
      total-voted: u0,
      executed: false,
      deposit: MIN-PROPOSAL-DEPOSIT
    })
    
    (var-set proposal-counter proposal-id)
    (ok proposal-id)
  )
)

;; Vote on a proposal
(define-public (vote (proposal-id uint) (support bool))
  (let
    (
      (caller tx-sender)
      (proposal-data (unwrap! (map-get? proposals proposal-id) ERR-NOT-FOUND))
      (member-data (unwrap! (map-get? members caller) ERR-NOT-FOUND))
      (voting-power (get voting-power member-data))
    )
    (asserts! (get is-active member-data) ERR-UNAUTHORIZED)
    (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: caller })) ERR-ALREADY-VOTED)
    
    (map-set votes { proposal-id: proposal-id, voter: caller } {
      vote: support,
      voting-power: voting-power
    })
    
    (map-set proposals proposal-id {
      proposer: (get proposer proposal-data),
      title: (get title proposal-data),
      description: (get description proposal-data),
      funding-amount: (get funding-amount proposal-data),
      generator-location: (get generator-location proposal-data),
      generator-specs: (get generator-specs proposal-data),
      beneficiary-community: (get beneficiary-community proposal-data),
      start-height: (get start-height proposal-data),
      end-height: (get end-height proposal-data),
      yes-votes: (if support (+ (get yes-votes proposal-data) voting-power) (get yes-votes proposal-data)),
      no-votes: (if support (get no-votes proposal-data) (+ (get no-votes proposal-data) voting-power)),
      total-voted: (+ (get total-voted proposal-data) voting-power),
      executed: (get executed proposal-data),
      deposit: (get deposit proposal-data)
    })
    
    (ok true)
  )
)

;; Execute a passed proposal
(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal-data (unwrap! (map-get? proposals proposal-id) ERR-NOT-FOUND))
      (funding-amount (get funding-amount proposal-data))
      (total-voting-power (var-get total-members))
      (quorum-met (>= (* (get total-voted proposal-data) u100) (* total-voting-power QUORUM-THRESHOLD)))
      (proposal-passed (and quorum-met 
        (>= (* (get yes-votes proposal-data) u100) 
            (* (+ (get yes-votes proposal-data) (get no-votes proposal-data)) PASSING-THRESHOLD))))
    )
    (asserts! (not (get executed proposal-data)) ERR-ALREADY-EXECUTED)
    (asserts! proposal-passed ERR-PROPOSAL-NOT-PASSED)
    (asserts! (>= (var-get treasury-balance) funding-amount) ERR-INSUFFICIENT-FUNDS)
    
    ;; Mark proposal as executed
    (map-set proposals proposal-id (merge proposal-data { executed: true }))
    
    ;; Record funded generator
    (map-set funded-generators proposal-id {
      proposal-id: proposal-id,
      allocated-amount: funding-amount,
      disbursed-amount: u0,
      status: "approved"
    })
    
    ;; Update treasury
    (var-set treasury-balance (- (var-get treasury-balance) funding-amount))
    
    ;; Return deposit to proposer
    (try! (as-contract (stx-transfer? (get deposit proposal-data) tx-sender (get proposer proposal-data))))
    
    (ok funding-amount)
  )
)

;; Disburse funds for approved generator
(define-public (disburse-funds (proposal-id uint) (recipient principal) (amount uint))
  (let
    (
      (generator-data (unwrap! (map-get? funded-generators proposal-id) ERR-NOT-FOUND))
      (remaining-funds (- (get allocated-amount generator-data) (get disbursed-amount generator-data)))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (>= remaining-funds amount) ERR-INSUFFICIENT-FUNDS)
    (asserts! (is-eq (get status generator-data) "approved") ERR-UNAUTHORIZED)
    
    (try! (as-contract (stx-transfer? amount tx-sender recipient)))
    
    (map-set funded-generators proposal-id {
      proposal-id: proposal-id,
      allocated-amount: (get allocated-amount generator-data),
      disbursed-amount: (+ (get disbursed-amount generator-data) amount),
      status: (if (is-eq (+ (get disbursed-amount generator-data) amount) (get allocated-amount generator-data))
                "completed" "approved")
    })
    
    (ok amount)
  )
)

;; Read-only Functions

;; Get member information
(define-read-only (get-member-info (member principal))
  (map-get? members member)
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

;; Get vote information
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get funded generator info
(define-read-only (get-funded-generator (proposal-id uint))
  (map-get? funded-generators proposal-id)
)

;; Get DAO stats
(define-read-only (get-dao-stats)
  {
    total-members: (var-get total-members),
    treasury-balance: (var-get treasury-balance),
    total-proposals: (var-get proposal-counter)
  }
)

;; Check if proposal is active
(define-read-only (is-proposal-active (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal-data (not (get executed proposal-data))
    false
  )
)
