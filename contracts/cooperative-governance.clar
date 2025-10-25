;; cooperative-governance contract
;; Enables driver-members to vote on platform policies and manage benefits
;; Distributes platform profits and handles cooperative governance

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-not-member (err u203))
(define-constant err-already-voted (err u204))
(define-constant err-proposal-ended (err u205))
(define-constant err-proposal-active (err u206))
(define-constant err-insufficient-balance (err u207))
(define-constant err-invalid-amount (err u208))
(define-constant err-not-verified (err u209))
(define-constant err-invalid-status (err u210))

;; Data variables
(define-data-var member-count uint u0)
(define-data-var proposal-count uint u0)
(define-data-var total-profit-pool uint u0)
(define-data-var benefits-pool uint u0)
(define-data-var voting-period uint u1440) ;; blocks (~10 days)

;; Data maps
(define-map members
  principal
  {
    is-verified: bool,
    join-date: uint,
    total-rides: uint,
    total-hours: uint,
    dividends-earned: uint,
    benefits-used: uint,
    reputation-score: uint
  }
)

(define-map proposals
  uint
  {
    proposer: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    proposal-type: (string-ascii 50),
    target-value: uint,
    votes-for: uint,
    votes-against: uint,
    status: (string-ascii 20),
    created-at: uint,
    ends-at: uint
  }
)

(define-map proposal-votes
  { proposal-id: uint, voter: principal }
  { vote: bool, weight: uint }
)

(define-map driver-verification
  principal
  {
    background-check: bool,
    vehicle-inspection: bool,
    insurance-verified: bool,
    training-completed: bool,
    verified-at: uint
  }
)

(define-map benefit-claims
  { member: principal, claim-id: uint }
  {
    benefit-type: (string-ascii 50),
    amount: uint,
    status: (string-ascii 20),
    claimed-at: uint
  }
)

(define-map driver-support-tickets
  { driver: principal, ticket-id: uint }
  {
    issue-type: (string-ascii 50),
    description: (string-ascii 500),
    status: (string-ascii 20),
    created-at: uint,
    resolved-at: uint
  }
)

;; Member management
(define-public (join-cooperative)
  (let ((caller tx-sender))
    (asserts! (is-none (map-get? members caller)) err-already-exists)
    (map-set members caller {
      is-verified: false,
      join-date: stacks-block-height,
      total-rides: u0,
      total-hours: u0,
      dividends-earned: u0,
      benefits-used: u0,
      reputation-score: u100
    })
    (var-set member-count (+ (var-get member-count) u1))
    (ok true)
  )
)

(define-public (verify-driver (driver principal))
  (let ((member-data (unwrap! (map-get? members driver) err-not-member)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set members driver (merge member-data { is-verified: true }))
    (ok (map-set driver-verification driver {
      background-check: true,
      vehicle-inspection: true,
      insurance-verified: true,
      training-completed: true,
      verified-at: stacks-block-height
    }))
  )
)

(define-public (update-member-activity (member principal) (rides uint) (hours uint))
  (let ((member-data (unwrap! (map-get? members member) err-not-member)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set members member (merge member-data {
      total-rides: (+ (get total-rides member-data) rides),
      total-hours: (+ (get total-hours member-data) hours)
    })))
  )
)

;; Governance and voting
(define-public (create-proposal 
    (title (string-ascii 100))
    (description (string-ascii 500))
    (proposal-type (string-ascii 50))
    (target-value uint))
  (let (
    (caller tx-sender)
    (member-data (unwrap! (map-get? members caller) err-not-member))
    (proposal-id (+ (var-get proposal-count) u1))
  )
    (asserts! (get is-verified member-data) err-not-verified)
    (var-set proposal-count proposal-id)
    (ok (map-set proposals proposal-id {
      proposer: caller,
      title: title,
      description: description,
      proposal-type: proposal-type,
      target-value: target-value,
      votes-for: u0,
      votes-against: u0,
      status: "active",
      created-at: stacks-block-height,
      ends-at: (+ stacks-block-height (var-get voting-period))
    }))
  )
)

(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
  (let (
    (caller tx-sender)
    (member-data (unwrap! (map-get? members caller) err-not-member))
    (proposal-data (unwrap! (map-get? proposals proposal-id) err-not-found))
    (vote-weight (+ (get total-rides member-data) u1))
  )
    (asserts! (get is-verified member-data) err-not-verified)
    (asserts! (is-eq (get status proposal-data) "active") err-proposal-ended)
    (asserts! (< stacks-block-height (get ends-at proposal-data)) err-proposal-ended)
    (asserts! (is-none (map-get? proposal-votes { proposal-id: proposal-id, voter: caller })) err-already-voted)
    
    (map-set proposal-votes { proposal-id: proposal-id, voter: caller } {
      vote: vote-for,
      weight: vote-weight
    })
    
    (ok (map-set proposals proposal-id (merge proposal-data {
      votes-for: (if vote-for (+ (get votes-for proposal-data) vote-weight) (get votes-for proposal-data)),
      votes-against: (if vote-for (get votes-against proposal-data) (+ (get votes-against proposal-data) vote-weight))
    })))
  )
)

(define-public (finalize-proposal (proposal-id uint))
  (let (
    (proposal-data (unwrap! (map-get? proposals proposal-id) err-not-found))
    (passed (> (get votes-for proposal-data) (get votes-against proposal-data)))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (>= stacks-block-height (get ends-at proposal-data)) err-proposal-active)
    (ok (map-set proposals proposal-id (merge proposal-data {
      status: (if passed "passed" "rejected")
    })))
  )
)

;; Profit distribution
(define-public (add-to-profit-pool (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> amount u0) err-invalid-amount)
    (var-set total-profit-pool (+ (var-get total-profit-pool) amount))
    (ok true)
  )
)

(define-public (distribute-dividends (member principal) (amount uint))
  (let ((member-data (unwrap! (map-get? members member) err-not-member)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (get is-verified member-data) err-not-verified)
    (asserts! (<= amount (var-get total-profit-pool)) err-insufficient-balance)
    (var-set total-profit-pool (- (var-get total-profit-pool) amount))
    (ok (map-set members member (merge member-data {
      dividends-earned: (+ (get dividends-earned member-data) amount)
    })))
  )
)

;; Benefits management
(define-public (add-to-benefits-pool (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> amount u0) err-invalid-amount)
    (var-set benefits-pool (+ (var-get benefits-pool) amount))
    (ok true)
  )
)

(define-public (claim-benefit (benefit-type (string-ascii 50)) (amount uint) (claim-id uint))
  (let (
    (caller tx-sender)
    (member-data (unwrap! (map-get? members caller) err-not-member))
  )
    (asserts! (get is-verified member-data) err-not-verified)
    (asserts! (<= amount (var-get benefits-pool)) err-insufficient-balance)
    (var-set benefits-pool (- (var-get benefits-pool) amount))
    (map-set members caller (merge member-data {
      benefits-used: (+ (get benefits-used member-data) amount)
    }))
    (ok (map-set benefit-claims { member: caller, claim-id: claim-id } {
      benefit-type: benefit-type,
      amount: amount,
      status: "approved",
      claimed-at: stacks-block-height
    }))
  )
)

;; Driver support
(define-public (create-support-ticket 
    (ticket-id uint)
    (issue-type (string-ascii 50))
    (description (string-ascii 500)))
  (let (
    (caller tx-sender)
    (member-data (unwrap! (map-get? members caller) err-not-member))
  )
    (ok (map-set driver-support-tickets { driver: caller, ticket-id: ticket-id } {
      issue-type: issue-type,
      description: description,
      status: "open",
      created-at: stacks-block-height,
      resolved-at: u0
    }))
  )
)

(define-public (resolve-support-ticket (driver principal) (ticket-id uint))
  (let (
    (ticket-data (unwrap! (map-get? driver-support-tickets { driver: driver, ticket-id: ticket-id }) err-not-found))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set driver-support-tickets { driver: driver, ticket-id: ticket-id } (merge ticket-data {
      status: "resolved",
      resolved-at: stacks-block-height
    })))
  )
)

;; Admin functions
(define-public (set-voting-period (new-period uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (var-set voting-period new-period))
  )
)

(define-public (update-reputation (member principal) (new-score uint))
  (let ((member-data (unwrap! (map-get? members member) err-not-member)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set members member (merge member-data {
      reputation-score: new-score
    })))
  )
)

;; Read-only functions
(define-read-only (get-member (member-address principal))
  (map-get? members member-address)
)

(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? proposal-votes { proposal-id: proposal-id, voter: voter })
)

(define-read-only (get-verification-status (driver principal))
  (map-get? driver-verification driver)
)

(define-read-only (get-benefit-claim (member principal) (claim-id uint))
  (map-get? benefit-claims { member: member, claim-id: claim-id })
)

(define-read-only (get-support-ticket (driver principal) (ticket-id uint))
  (map-get? driver-support-tickets { driver: driver, ticket-id: ticket-id })
)

(define-read-only (get-member-count)
  (var-get member-count)
)

(define-read-only (get-proposal-count)
  (var-get proposal-count)
)

(define-read-only (get-profit-pool)
  (var-get total-profit-pool)
)

(define-read-only (get-benefits-pool)
  (var-get benefits-pool)
)

(define-read-only (get-voting-period)
  (var-get voting-period)
)

;; title: cooperative-governance
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

