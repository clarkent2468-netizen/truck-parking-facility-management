(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-insufficient-payment (err u104))
(define-constant err-space-occupied (err u105))

(define-map facility-operators principal
  {
    facility-name: (string-ascii 100),
    total-spaces: uint,
    available-spaces: uint,
    active: bool
  }
)

(define-map parking-spaces uint
  {
    operator: principal,
    space-number: uint,
    occupied: bool,
    current-tenant: (optional principal),
    daily-rate: uint,
    has-security: bool,
    amenities: (string-ascii 100)
  }
)

(define-map reservations uint
  {
    space-id: uint,
    tenant: principal,
    check-in-block: uint,
    duration-days: uint,
    total-payment: uint,
    active: bool
  }
)

(define-data-var space-nonce uint u0)
(define-data-var reservation-nonce uint u0)

(define-read-only (get-operator (operator principal))
  (map-get? facility-operators operator)
)

(define-read-only (get-parking-space (space-id uint))
  (map-get? parking-spaces space-id)
)

(define-read-only (get-reservation (reservation-id uint))
  (map-get? reservations reservation-id)
)

(define-public (register-operator (facility-name (string-ascii 100)) (total-spaces uint))
  (let ((operator tx-sender))
    (asserts! (is-none (map-get? facility-operators operator)) err-already-exists)
    (ok (map-set facility-operators operator
      {
        facility-name: facility-name,
        total-spaces: total-spaces,
        available-spaces: total-spaces,
        active: true
      }
    ))
  )
)

(define-public (add-parking-space (space-number uint) (daily-rate uint) (has-security bool) (amenities (string-ascii 100)))
  (let
    (
      (operator tx-sender)
      (space-id (+ (var-get space-nonce) u1))
      (operator-data (unwrap! (map-get? facility-operators operator) err-not-found))
    )
    (asserts! (get active operator-data) err-unauthorized)
    (map-set parking-spaces space-id
      {
        operator: operator,
        space-number: space-number,
        occupied: false,
        current-tenant: none,
        daily-rate: daily-rate,
        has-security: has-security,
        amenities: amenities
      }
    )
    (var-set space-nonce space-id)
    (ok space-id)
  )
)

(define-public (create-reservation (space-id uint) (duration-days uint))
  (let
    (
      (tenant tx-sender)
      (reservation-id (+ (var-get reservation-nonce) u1))
      (space (unwrap! (map-get? parking-spaces space-id) err-not-found))
      (total-cost (* (get daily-rate space) duration-days))
      (operator-data (unwrap! (map-get? facility-operators (get operator space)) err-not-found))
    )
    (asserts! (not (get occupied space)) err-space-occupied)
    (map-set parking-spaces space-id
      (merge space {
        occupied: true,
        current-tenant: (some tenant)
      })
    )
    (map-set reservations reservation-id
      {
        space-id: space-id,
        tenant: tenant,
        check-in-block: stacks-block-height,
        duration-days: duration-days,
        total-payment: total-cost,
        active: true
      }
    )
    (map-set facility-operators (get operator space)
      (merge operator-data {
        available-spaces: (- (get available-spaces operator-data) u1)
      })
    )
    (var-set reservation-nonce reservation-id)
    (ok reservation-id)
  )
)

(define-public (end-reservation (reservation-id uint))
  (let
    (
      (reservation (unwrap! (map-get? reservations reservation-id) err-not-found))
      (space (unwrap! (map-get? parking-spaces (get space-id reservation)) err-not-found))
      (operator-data (unwrap! (map-get? facility-operators (get operator space)) err-not-found))
    )
    (asserts! (or (is-eq tx-sender (get tenant reservation)) (is-eq tx-sender (get operator space))) err-unauthorized)
    (map-set reservations reservation-id
      (merge reservation { active: false })
    )
    (map-set parking-spaces (get space-id reservation)
      (merge space {
        occupied: false,
        current-tenant: none
      })
    )
    (ok (map-set facility-operators (get operator space)
      (merge operator-data {
        available-spaces: (+ (get available-spaces operator-data) u1)
      })
    ))
  )
)

(define-public (update-space-rate (space-id uint) (new-rate uint))
  (let
    (
      (space (unwrap! (map-get? parking-spaces space-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get operator space)) err-unauthorized)
    (asserts! (not (get occupied space)) err-space-occupied)
    (ok (map-set parking-spaces space-id
      (merge space { daily-rate: new-rate })
    ))
  )
)

