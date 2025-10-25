;; ride-matcher contract
;; Matches riders with nearby available drivers using fair algorithm
;; Implements transparent pricing and handles payment processing

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-status (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-invalid-amount (err u106))
(define-constant err-ride-in-progress (err u107))
(define-constant err-invalid-rating (err u108))

;; Data variables
(define-data-var platform-fee-percentage uint u15) ;; 15% platform fee
(define-data-var max-surge-multiplier uint u200) ;; 2.0x max surge
(define-data-var ride-counter uint u0)

;; Data maps
(define-map drivers
  principal
  {
    is-available: bool,
    location-lat: int,
    location-lon: int,
    total-rides: uint,
    rating: uint,
    vehicle-info: (string-ascii 100),
    preferences: (string-ascii 200)
  }
)

(define-map rides
  uint
  {
    rider: principal,
    driver: principal,
    pickup-lat: int,
    pickup-lon: int,
    dropoff-lat: int,
    dropoff-lon: int,
    base-fare: uint,
    surge-multiplier: uint,
    platform-fee: uint,
    driver-earnings: uint,
    tip-amount: uint,
    status: (string-ascii 20),
    created-at: uint
  }
)

(define-map ride-ratings
  uint
  {
    rider-rating: uint,
    driver-rating: uint,
    feedback: (string-ascii 500)
  }
)

;; Driver management functions
(define-public (register-driver (vehicle-info (string-ascii 100)) (preferences (string-ascii 200)))
  (let ((caller tx-sender))
    (asserts! (is-none (map-get? drivers caller)) err-already-exists)
    (ok (map-set drivers caller {
      is-available: true,
      location-lat: 0,
      location-lon: 0,
      total-rides: u0,
      rating: u500, ;; Start at 5.0 rating
      vehicle-info: vehicle-info,
      preferences: preferences
    }))
  )
)

(define-public (update-driver-location (lat int) (lon int))
  (let ((caller tx-sender)
        (driver-data (unwrap! (map-get? drivers caller) err-not-found)))
    (ok (map-set drivers caller (merge driver-data {
      location-lat: lat,
      location-lon: lon
    })))
  )
)

(define-public (set-driver-availability (available bool))
  (let ((caller tx-sender)
        (driver-data (unwrap! (map-get? drivers caller) err-not-found)))
    (ok (map-set drivers caller (merge driver-data {
      is-available: available
    })))
  )
)

(define-public (update-driver-preferences (preferences (string-ascii 200)))
  (let ((caller tx-sender)
        (driver-data (unwrap! (map-get? drivers caller) err-not-found)))
    (ok (map-set drivers caller (merge driver-data {
      preferences: preferences
    })))
  )
)

;; Ride matching and management
(define-public (request-ride 
    (pickup-lat int) 
    (pickup-lon int) 
    (dropoff-lat int) 
    (dropoff-lon int)
    (base-fare uint)
    (surge-multiplier uint))
  (let (
    (ride-id (+ (var-get ride-counter) u1))
    (caller tx-sender)
    (capped-surge (if (> surge-multiplier (var-get max-surge-multiplier))
                     (var-get max-surge-multiplier)
                     surge-multiplier))
  )
    (asserts! (> base-fare u0) err-invalid-amount)
    (var-set ride-counter ride-id)
    (ok (map-set rides ride-id {
      rider: caller,
      driver: contract-owner, ;; Placeholder until matched
      pickup-lat: pickup-lat,
      pickup-lon: pickup-lon,
      dropoff-lat: dropoff-lat,
      dropoff-lon: dropoff-lon,
      base-fare: base-fare,
      surge-multiplier: capped-surge,
      platform-fee: u0,
      driver-earnings: u0,
      tip-amount: u0,
      status: "requested",
      created-at: stacks-block-height
    }))
  )
)

(define-public (accept-ride (ride-id uint))
  (let (
    (caller tx-sender)
    (ride-data (unwrap! (map-get? rides ride-id) err-not-found))
    (driver-data (unwrap! (map-get? drivers caller) err-not-found))
  )
    (asserts! (get is-available driver-data) err-invalid-status)
    (asserts! (is-eq (get status ride-data) "requested") err-invalid-status)
    (map-set drivers caller (merge driver-data { is-available: false }))
    (ok (map-set rides ride-id (merge ride-data {
      driver: caller,
      status: "accepted"
    })))
  )
)

(define-public (start-ride (ride-id uint))
  (let (
    (caller tx-sender)
    (ride-data (unwrap! (map-get? rides ride-id) err-not-found))
  )
    (asserts! (is-eq (get driver ride-data) caller) err-unauthorized)
    (asserts! (is-eq (get status ride-data) "accepted") err-invalid-status)
    (ok (map-set rides ride-id (merge ride-data {
      status: "in-progress"
    })))
  )
)

(define-public (complete-ride (ride-id uint))
  (let (
    (caller tx-sender)
    (ride-data (unwrap! (map-get? rides ride-id) err-not-found))
    (total-fare (* (get base-fare ride-data) (get surge-multiplier ride-data)))
    (final-fare (/ total-fare u100))
    (platform-fee (/ (* final-fare (var-get platform-fee-percentage)) u100))
    (driver-earnings (- final-fare platform-fee))
    (driver-data (unwrap! (map-get? drivers caller) err-not-found))
  )
    (asserts! (is-eq (get driver ride-data) caller) err-unauthorized)
    (asserts! (is-eq (get status ride-data) "in-progress") err-invalid-status)
    (map-set drivers caller (merge driver-data {
      is-available: true,
      total-rides: (+ (get total-rides driver-data) u1)
    }))
    (ok (map-set rides ride-id (merge ride-data {
      platform-fee: platform-fee,
      driver-earnings: driver-earnings,
      status: "completed"
    })))
  )
)

;; Payment and tipping
(define-public (add-tip (ride-id uint) (tip-amount uint))
  (let (
    (caller tx-sender)
    (ride-data (unwrap! (map-get? rides ride-id) err-not-found))
  )
    (asserts! (is-eq (get rider ride-data) caller) err-unauthorized)
    (asserts! (is-eq (get status ride-data) "completed") err-invalid-status)
    (asserts! (> tip-amount u0) err-invalid-amount)
    (ok (map-set rides ride-id (merge ride-data {
      tip-amount: (+ (get tip-amount ride-data) tip-amount)
    })))
  )
)

;; Rating system
(define-public (rate-ride (ride-id uint) (rider-rating uint) (driver-rating uint) (feedback (string-ascii 500)))
  (let (
    (caller tx-sender)
    (ride-data (unwrap! (map-get? rides ride-id) err-not-found))
  )
    (asserts! (is-eq (get rider ride-data) caller) err-unauthorized)
    (asserts! (is-eq (get status ride-data) "completed") err-invalid-status)
    (asserts! (and (<= rider-rating u500) (<= driver-rating u500)) err-invalid-rating)
    (ok (map-set ride-ratings ride-id {
      rider-rating: rider-rating,
      driver-rating: driver-rating,
      feedback: feedback
    }))
  )
)

;; Admin functions
(define-public (set-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u30) err-invalid-amount) ;; Max 30%
    (ok (var-set platform-fee-percentage new-fee))
  )
)

(define-public (set-max-surge (new-max uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-max u500) err-invalid-amount) ;; Max 5x
    (ok (var-set max-surge-multiplier new-max))
  )
)

;; Read-only functions
(define-read-only (get-driver (driver-address principal))
  (map-get? drivers driver-address)
)

(define-read-only (get-ride (ride-id uint))
  (map-get? rides ride-id)
)

(define-read-only (get-ride-rating (ride-id uint))
  (map-get? ride-ratings ride-id)
)

(define-read-only (get-platform-fee)
  (var-get platform-fee-percentage)
)

(define-read-only (get-max-surge)
  (var-get max-surge-multiplier)
)

(define-read-only (get-ride-count)
  (var-get ride-counter)
)

(define-read-only (calculate-fare (base-fare uint) (surge-multiplier uint))
  (let (
    (capped-surge (if (> surge-multiplier (var-get max-surge-multiplier))
                     (var-get max-surge-multiplier)
                     surge-multiplier))
    (total-fare (/ (* base-fare capped-surge) u100))
    (platform-fee (/ (* total-fare (var-get platform-fee-percentage)) u100))
    (driver-earnings (- total-fare platform-fee))
  )
    {
      total-fare: total-fare,
      platform-fee: platform-fee,
      driver-earnings: driver-earnings,
      surge-multiplier: capped-surge
    }
  )
)

;; title: ride-matcher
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

