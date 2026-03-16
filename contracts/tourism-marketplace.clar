;; Tourism Experience Marketplace Smart Contract
;; A decentralized platform for tour guides and travelers

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-insufficient-funds (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-invalid-params (err u105))
(define-constant err-tour-full (err u106))
(define-constant err-tour-unavailable (err u107))
(define-constant err-booking-not-found (err u108))
(define-constant err-invalid-status (err u109))
(define-constant err-already-reviewed (err u110))
(define-constant err-not-participant (err u111))
(define-constant err-contract-paused (err u112))
(define-constant err-invalid-rating (err u113))
(define-constant err-refund-not-allowed (err u114))

;; Platform fee (5% = 500 basis points)
(define-constant platform-fee-bps u500)
(define-constant bps-denominator u10000)

;; Booking status constants
(define-constant status-pending u1)
(define-constant status-confirmed u2)
(define-constant status-completed u3)
(define-constant status-cancelled u4)
(define-constant status-refunded u5)

;; Data Variables
(define-data-var tour-package-nonce uint u0)
(define-data-var booking-nonce uint u0)
(define-data-var review-nonce uint u0)
(define-data-var contract-paused bool false)
(define-data-var platform-wallet principal contract-owner)

;; Data Maps

;; Tour Guide Registry
(define-map guides
  principal
  {
    registered: bool,
    total-tours: uint,
    total-earnings: uint,
    rating-sum: uint,
    rating-count: uint,
    active-packages: uint
  }
)

;; Tour Packages
(define-map tour-packages
  uint
  {
    guide: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    price: uint,
    duration-hours: uint,
    max-capacity: uint,
    current-bookings: uint,
    is-active: bool,
    created-at: uint,
    location: (string-ascii 100),
    category: (string-ascii 50)
  }
)

;; Bookings
(define-map bookings
  uint
  {
    tour-id: uint,
    traveler: principal,
    guide: principal,
    amount-paid: uint,
    status: uint,
    booking-date: uint,
    tour-date: uint,
    participants: uint,
    has-reviewed: bool
  }
)

;; Reviews
(define-map reviews
  uint
  {
    booking-id: uint,
    tour-id: uint,
    reviewer: principal,
    guide: principal,
    rating: uint,
    comment: (string-ascii 500),
    created-at: uint,
    verified: bool
  }
)

;; Escrow - holds funds until tour completion
(define-map escrow
  uint
  { amount: uint }
)

;; User bookings tracking
(define-map user-booking-ids
  { user: principal, index: uint }
  uint
)

(define-map user-booking-count
  principal
  uint
)

;; Guide package tracking
(define-map guide-package-ids
  { guide: principal, index: uint }
  uint
)

;; Private Functions

(define-private (calculate-platform-fee (amount uint))
  (/ (* amount platform-fee-bps) bps-denominator)
)

(define-private (calculate-guide-payment (amount uint))
  (- amount (calculate-platform-fee amount))
)

(define-private (increment-tour-nonce)
  (let ((current (var-get tour-package-nonce)))
    (var-set tour-package-nonce (+ current u1))
    current
  )
)

(define-private (increment-booking-nonce)
  (let ((current (var-get booking-nonce)))
    (var-set booking-nonce (+ current u1))
    current
  )
)

(define-private (increment-review-nonce)
  (let ((current (var-get review-nonce)))
    (var-set review-nonce (+ current u1))
    current
  )
)

;; Read-only Functions

(define-read-only (get-guide-info (guide principal))
  (map-get? guides guide)
)

(define-read-only (get-tour-package (tour-id uint))
  (map-get? tour-packages tour-id)
)

(define-read-only (get-booking (booking-id uint))
  (map-get? bookings booking-id)
)

(define-read-only (get-review (review-id uint))
  (map-get? reviews review-id)
)

(define-read-only (get-guide-rating (guide principal))
  (match (map-get? guides guide)
    guide-data
      (if (> (get rating-count guide-data) u0)
        (ok (/ (get rating-sum guide-data) (get rating-count guide-data)))
        (ok u0)
      )
    (err err-not-found)
  )
)

(define-read-only (is-contract-paused)
  (var-get contract-paused)
)

(define-read-only (get-platform-wallet)
  (var-get platform-wallet)
)

(define-read-only (get-user-booking-count (user principal))
  (default-to u0 (map-get? user-booking-count user))
)

(define-read-only (get-user-booking-at-index (user principal) (index uint))
  (map-get? user-booking-ids { user: user, index: index })
)

(define-read-only (get-guide-package-at-index (guide principal) (index uint))
  (map-get? guide-package-ids { guide: guide, index: index })
)

;; Public Functions

;; Guide Registration
(define-public (register-as-guide)
  (let ((existing (map-get? guides tx-sender)))
    (if (is-some existing)
      (err err-already-exists)
      (begin
        (map-set guides tx-sender {
          registered: true,
          total-tours: u0,
          total-earnings: u0,
          rating-sum: u0,
          rating-count: u0,
          active-packages: u0
        })
        (ok true)
      )
    )
  )
)

;; Create Tour Package
(define-public (create-tour-package
  (title (string-ascii 100))
  (description (string-ascii 500))
  (price uint)
  (duration-hours uint)
  (max-capacity uint)
  (location (string-ascii 100))
  (category (string-ascii 50))
)
  (let
    (
      (guide-info (unwrap! (map-get? guides tx-sender) (err err-unauthorized)))
      (tour-id (increment-tour-nonce))
    )
    (asserts! (not (var-get contract-paused)) (err err-contract-paused))
    (asserts! (> price u0) (err err-invalid-params))
    (asserts! (> max-capacity u0) (err err-invalid-params))
    (asserts! (> duration-hours u0) (err err-invalid-params))
    
    (map-set tour-packages tour-id {
      guide: tx-sender,
      title: title,
      description: description,
      price: price,
      duration-hours: duration-hours,
      max-capacity: max-capacity,
      current-bookings: u0,
      is-active: true,
      created-at: stacks-block-height,
      location: location,
      category: category
    })
    
    (map-set guides tx-sender
      (merge guide-info { active-packages: (+ (get active-packages guide-info) u1) })
    )
    
    (let ((package-index (get active-packages guide-info)))
      (map-set guide-package-ids { guide: tx-sender, index: package-index } tour-id)
    )
    
    (ok tour-id)
  )
)

;; Update Tour Availability
(define-public (toggle-tour-availability (tour-id uint))
  (let
    (
      (tour (unwrap! (map-get? tour-packages tour-id) (err err-not-found)))
    )
    (asserts! (is-eq (get guide tour) tx-sender) (err err-unauthorized))
    
    (map-set tour-packages tour-id
      (merge tour { is-active: (not (get is-active tour)) })
    )
    (ok true)
  )
)

;; Book Tour
(define-public (book-tour (tour-id uint) (tour-date uint) (participants uint))
  (let
    (
      (tour (unwrap! (map-get? tour-packages tour-id) (err err-not-found)))
      (booking-id (increment-booking-nonce))
      (total-amount (* (get price tour) participants))
      (user-booking-idx (get-user-booking-count tx-sender))
    )
    (asserts! (not (var-get contract-paused)) (err err-contract-paused))
    (asserts! (get is-active tour) (err err-tour-unavailable))
    (asserts! (<= (+ (get current-bookings tour) participants) (get max-capacity tour)) (err err-tour-full))
    (asserts! (> participants u0) (err err-invalid-params))
    
    ;; Transfer funds to escrow
    (unwrap! (stx-transfer? total-amount tx-sender (as-contract tx-sender)) (err err-insufficient-funds))
    
    (map-set bookings booking-id {
      tour-id: tour-id,
      traveler: tx-sender,
      guide: (get guide tour),
      amount-paid: total-amount,
      status: status-pending,
      booking-date: stacks-block-height,
      tour-date: tour-date,
      participants: participants,
      has-reviewed: false
    })
    
    (map-set escrow booking-id { amount: total-amount })
    
    (map-set tour-packages tour-id
      (merge tour { current-bookings: (+ (get current-bookings tour) participants) })
    )
    
    (map-set user-booking-ids { user: tx-sender, index: user-booking-idx } booking-id)
    (map-set user-booking-count tx-sender (+ user-booking-idx u1))
    
    (ok booking-id)
  )
)

;; Confirm Booking (by guide)
(define-public (confirm-booking (booking-id uint))
  (let
    (
      (booking (unwrap! (map-get? bookings booking-id) (err err-booking-not-found)))
    )
    (asserts! (is-eq (get guide booking) tx-sender) (err err-unauthorized))
    (asserts! (is-eq (get status booking) status-pending) (err err-invalid-status))
    
    (map-set bookings booking-id
      (merge booking { status: status-confirmed })
    )
    (ok true)
  )
)

;; Complete Tour (by traveler)
(define-public (complete-tour (booking-id uint))
  (let
    (
      (booking (unwrap! (map-get? bookings booking-id) (err err-booking-not-found)))
      (guide-info (unwrap! (map-get? guides (get guide booking)) (err err-not-found)))
      (escrow-amount (unwrap! (map-get? escrow booking-id) (err err-not-found)))
      (platform-fee (calculate-platform-fee (get amount escrow-amount)))
      (guide-payment (calculate-guide-payment (get amount escrow-amount)))
    )
    (asserts! (is-eq (get traveler booking) tx-sender) (err err-unauthorized))
    (asserts! (is-eq (get status booking) status-confirmed) (err err-invalid-status))
    
    ;; Release funds from escrow
    (unwrap! (as-contract (stx-transfer? guide-payment tx-sender (get guide booking))) (err err-insufficient-funds))
    (unwrap! (as-contract (stx-transfer? platform-fee tx-sender (var-get platform-wallet))) (err err-insufficient-funds))
    
    (map-set bookings booking-id
      (merge booking { status: status-completed })
    )
    
    (map-delete escrow booking-id)
    
    (map-set guides (get guide booking)
      (merge guide-info {
        total-tours: (+ (get total-tours guide-info) u1),
        total-earnings: (+ (get total-earnings guide-info) guide-payment)
      })
    )
    
    (ok true)
  )
)

;; Cancel Booking (before confirmation)
(define-public (cancel-booking (booking-id uint))
  (let
    (
      (booking (unwrap! (map-get? bookings booking-id) (err err-booking-not-found)))
      (tour (unwrap! (map-get? tour-packages (get tour-id booking)) (err err-not-found)))
      (escrow-amount (unwrap! (map-get? escrow booking-id) (err err-not-found)))
    )
    (asserts! (is-eq (get traveler booking) tx-sender) (err err-unauthorized))
    (asserts! (is-eq (get status booking) status-pending) (err err-refund-not-allowed))
    
    ;; Refund from escrow
    (unwrap! (as-contract (stx-transfer? (get amount escrow-amount) tx-sender (get traveler booking))) (err err-insufficient-funds))
    
    (map-set bookings booking-id
      (merge booking { status: status-cancelled })
    )
    
    (map-delete escrow booking-id)
    
    (map-set tour-packages (get tour-id booking)
      (merge tour { current-bookings: (- (get current-bookings tour) (get participants booking)) })
    )
    
    (ok true)
  )
)

;; Submit Review
(define-public (submit-review (booking-id uint) (rating uint) (comment (string-ascii 500)))
  (let
    (
      (booking (unwrap! (map-get? bookings booking-id) (err err-booking-not-found)))
      (guide-info (unwrap! (map-get? guides (get guide booking)) (err err-not-found)))
      (review-id (increment-review-nonce))
    )
    (asserts! (is-eq (get traveler booking) tx-sender) (err err-unauthorized))
    (asserts! (is-eq (get status booking) status-completed) (err err-invalid-status))
    (asserts! (not (get has-reviewed booking)) (err err-already-reviewed))
    (asserts! (and (>= rating u1) (<= rating u5)) (err err-invalid-rating))
    
    (map-set reviews review-id {
      booking-id: booking-id,
      tour-id: (get tour-id booking),
      reviewer: tx-sender,
      guide: (get guide booking),
      rating: rating,
      comment: comment,
      created-at: stacks-block-height,
      verified: true
    })
    
    (map-set bookings booking-id
      (merge booking { has-reviewed: true })
    )
    
    (map-set guides (get guide booking)
      (merge guide-info {
        rating-sum: (+ (get rating-sum guide-info) rating),
        rating-count: (+ (get rating-count guide-info) u1)
      })
    )
    
    (ok review-id)
  )
)

;; Update Tour Package Details
(define-public (update-tour-package
  (tour-id uint)
  (title (string-ascii 100))
  (description (string-ascii 500))
  (price uint)
)
  (let
    (
      (tour (unwrap! (map-get? tour-packages tour-id) (err err-not-found)))
    )
    (asserts! (is-eq (get guide tour) tx-sender) (err err-unauthorized))
    (asserts! (> price u0) (err err-invalid-params))
    
    (map-set tour-packages tour-id
      (merge tour {
        title: title,
        description: description,
        price: price
      })
    )
    (ok true)
  )
)

;; Admin Functions

(define-public (set-platform-wallet (new-wallet principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) (err err-owner-only))
    (var-set platform-wallet new-wallet)
    (ok true)
  )
)

(define-public (toggle-contract-pause)
  (begin
    (asserts! (is-eq tx-sender contract-owner) (err err-owner-only))
    (var-set contract-paused (not (var-get contract-paused)))
    (ok true)
  )
)

(define-public (emergency-refund (booking-id uint))
  (let
    (
      (booking (unwrap! (map-get? bookings booking-id) (err err-booking-not-found)))
      (escrow-amount (unwrap! (map-get? escrow booking-id) (err err-not-found)))
    )
    (asserts! (is-eq tx-sender contract-owner) (err err-owner-only))
    
    (unwrap! (as-contract (stx-transfer? (get amount escrow-amount) tx-sender (get traveler booking))) (err err-insufficient-funds))
    
    (map-set bookings booking-id
      (merge booking { status: status-refunded })
    )
    
    (map-delete escrow booking-id)
    (ok true)
  )
)

;; title: tourism-marketplace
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

