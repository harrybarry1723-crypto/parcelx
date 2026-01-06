;; ParcelX - On-Chain Parcel Ownership & Transfer System
;; A decentralized package tracking and ownership management system

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-already-delivered (err u105))
(define-constant err-not-recipient (err u106))
(define-constant err-invalid-weight (err u107))
(define-constant err-invalid-dimensions (err u108))

;; Status constants
(define-constant status-registered u1)
(define-constant status-in-transit u2)
(define-constant status-delivered u3)
(define-constant status-cancelled u4)

;; Data Variables
(define-data-var parcel-id-nonce uint u0)
(define-data-var total-parcels uint u0)
(define-data-var total-delivered uint u0)

;; Data Maps

;; Main parcel data structure
(define-map parcels
  { parcel-id: uint }
  {
    owner: principal,
    sender: principal,
    recipient: principal,
    weight: uint,
    length: uint,
    width: uint,
    height: uint,
    description: (string-ascii 256),
    status: uint,
    created-at: uint,
    delivered-at: (optional uint),
    verification-code: (string-ascii 64)
  }
)

;; Location tracking
(define-map parcel-locations
  { parcel-id: uint }
  {
    latitude: int,
    longitude: int,
    location-name: (string-ascii 128),
    updated-at: uint
  }
)

;; Ownership history
(define-map ownership-history
  { parcel-id: uint, index: uint }
  {
    previous-owner: principal,
    new-owner: principal,
    transferred-at: uint
  }
)

;; Status history
(define-map status-history
  { parcel-id: uint, index: uint }
  {
    previous-status: uint,
    new-status: uint,
    updated-at: uint,
    updated-by: principal
  }
)

;; Track history counts
(define-map parcel-ownership-count
  { parcel-id: uint }
  { count: uint }
)

(define-map parcel-status-count
  { parcel-id: uint }
  { count: uint }
)

;; User parcel tracking
(define-map user-parcels
  { user: principal, index: uint }
  { parcel-id: uint }
)

(define-map user-parcel-count
  { user: principal }
  { count: uint }
)

;; Read-only functions

(define-read-only (get-parcel-info (parcel-id uint))
  (ok (map-get? parcels { parcel-id: parcel-id }))
)

(define-read-only (get-parcel-owner (parcel-id uint))
  (ok (get owner (unwrap! (map-get? parcels { parcel-id: parcel-id }) err-not-found)))
)

(define-read-only (get-parcel-status (parcel-id uint))
  (ok (get status (unwrap! (map-get? parcels { parcel-id: parcel-id }) err-not-found)))
)

(define-read-only (get-parcel-location (parcel-id uint))
  (ok (map-get? parcel-locations { parcel-id: parcel-id }))
)

(define-read-only (is-parcel-delivered (parcel-id uint))
  (let
    (
      (parcel (unwrap! (map-get? parcels { parcel-id: parcel-id }) err-not-found))
    )
    (ok (is-eq (get status parcel) status-delivered))
  )
)

(define-read-only (get-total-parcels)
  (ok (var-get total-parcels))
)

(define-read-only (get-total-delivered)
  (ok (var-get total-delivered))
)

(define-read-only (get-ownership-history (parcel-id uint) (index uint))
  (ok (map-get? ownership-history { parcel-id: parcel-id, index: index }))
)

(define-read-only (get-status-history (parcel-id uint) (index uint))
  (ok (map-get? status-history { parcel-id: parcel-id, index: index }))
)

(define-read-only (get-user-parcel-count (user principal))
  (ok (default-to u0 (get count (map-get? user-parcel-count { user: user }))))
)

(define-read-only (get-user-parcel (user principal) (index uint))
  (ok (map-get? user-parcels { user: user, index: index }))
)

(define-read-only (calculate-volume (parcel-id uint))
  (let
    (
      (parcel (unwrap! (map-get? parcels { parcel-id: parcel-id }) err-not-found))
    )
    (ok (* (* (get length parcel) (get width parcel)) (get height parcel)))
  )
)

;; Private functions

(define-private (add-to-user-parcels (user principal) (parcel-id uint))
  (let
    (
      (current-count (default-to u0 (get count (map-get? user-parcel-count { user: user }))))
    )
    (map-set user-parcels { user: user, index: current-count } { parcel-id: parcel-id })
    (map-set user-parcel-count { user: user } { count: (+ current-count u1) })
    true
  )
)

(define-private (record-ownership-transfer (parcel-id uint) (previous-owner principal) (new-owner principal))
  (let
    (
      (current-count (default-to u0 (get count (map-get? parcel-ownership-count { parcel-id: parcel-id }))))
    )
    (map-set ownership-history
      { parcel-id: parcel-id, index: current-count }
      {
        previous-owner: previous-owner,
        new-owner: new-owner,
        transferred-at: stacks-block-height
      }
    )
    (map-set parcel-ownership-count { parcel-id: parcel-id } { count: (+ current-count u1) })
    true
  )
)

(define-private (record-status-change (parcel-id uint) (previous-status uint) (new-status uint))
  (let
    (
      (current-count (default-to u0 (get count (map-get? parcel-status-count { parcel-id: parcel-id }))))
    )
    (map-set status-history
      { parcel-id: parcel-id, index: current-count }
      {
        previous-status: previous-status,
        new-status: new-status,
        updated-at: stacks-block-height,
        updated-by: tx-sender
      }
    )
    (map-set parcel-status-count { parcel-id: parcel-id } { count: (+ current-count u1) })
    true
  )
)

;; Public functions

(define-public (register-parcel
    (recipient principal)
    (weight uint)
    (length uint)
    (width uint)
    (height uint)
    (description (string-ascii 256))
    (verification-code (string-ascii 64))
  )
  (let
    (
      (new-parcel-id (+ (var-get parcel-id-nonce) u1))
    )
    ;; Validate inputs
    (asserts! (> weight u0) err-invalid-weight)
    (asserts! (and (> length u0) (> width u0) (> height u0)) err-invalid-dimensions)
    
    ;; Create parcel
    (map-set parcels
      { parcel-id: new-parcel-id }
      {
        owner: tx-sender,
        sender: tx-sender,
        recipient: recipient,
        weight: weight,
        length: length,
        width: width,
        height: height,
        description: description,
        status: status-registered,
        created-at: stacks-block-height,
        delivered-at: none,
        verification-code: verification-code
      }
    )
    
    ;; Add to user's parcel list
    (add-to-user-parcels tx-sender new-parcel-id)
    
    ;; Record initial status
    (record-status-change new-parcel-id u0 status-registered)
    
    ;; Update counters
    (var-set parcel-id-nonce new-parcel-id)
    (var-set total-parcels (+ (var-get total-parcels) u1))
    
    (ok new-parcel-id)
  )
)

(define-public (transfer-ownership (parcel-id uint) (new-owner principal))
  (let
    (
      (parcel (unwrap! (map-get? parcels { parcel-id: parcel-id }) err-not-found))
      (current-owner (get owner parcel))
    )
    ;; Verify sender is current owner
    (asserts! (is-eq tx-sender current-owner) err-unauthorized)
    
    ;; Verify parcel is not delivered or cancelled
    (asserts! (not (is-eq (get status parcel) status-delivered)) err-already-delivered)
    (asserts! (not (is-eq (get status parcel) status-cancelled)) err-invalid-status)
    
    ;; Record transfer history
    (record-ownership-transfer parcel-id current-owner new-owner)
    
    ;; Update owner
    (map-set parcels
      { parcel-id: parcel-id }
      (merge parcel { owner: new-owner })
    )
    
    ;; Add to new owner's parcel list
    (add-to-user-parcels new-owner parcel-id)
    
    (ok true)
  )
)

(define-public (update-status (parcel-id uint) (new-status uint))
  (let
    (
      (parcel (unwrap! (map-get? parcels { parcel-id: parcel-id }) err-not-found))
      (current-owner (get owner parcel))
      (current-status (get status parcel))
    )
    ;; Verify sender is owner
    (asserts! (is-eq tx-sender current-owner) err-unauthorized)
    
    ;; Validate status value
    (asserts! (and (>= new-status u1) (<= new-status u4)) err-invalid-status)
    
    ;; Cannot change status if already delivered
    (asserts! (not (is-eq current-status status-delivered)) err-already-delivered)
    
    ;; Record status change
    (record-status-change parcel-id current-status new-status)
    
    ;; Update status
    (map-set parcels
      { parcel-id: parcel-id }
      (merge parcel { status: new-status })
    )
    
    ;; If delivered, update delivered count
    (if (is-eq new-status status-delivered)
      (var-set total-delivered (+ (var-get total-delivered) u1))
      true
    )
    
    (ok true)
  )
)

(define-public (update-location
    (parcel-id uint)
    (latitude int)
    (longitude int)
    (location-name (string-ascii 128))
  )
  (let
    (
      (parcel (unwrap! (map-get? parcels { parcel-id: parcel-id }) err-not-found))
    )
    ;; Verify sender is owner
    (asserts! (is-eq tx-sender (get owner parcel)) err-unauthorized)
    
    ;; Update location
    (map-set parcel-locations
      { parcel-id: parcel-id }
      {
        latitude: latitude,
        longitude: longitude,
        location-name: location-name,
        updated-at: stacks-block-height
      }
    )
    
    (ok true)
  )
)

(define-public (confirm-delivery (parcel-id uint) (verification-code (string-ascii 64)))
  (let
    (
      (parcel (unwrap! (map-get? parcels { parcel-id: parcel-id }) err-not-found))
      (current-status (get status parcel))
    )
    ;; Verify sender is recipient
    (asserts! (is-eq tx-sender (get recipient parcel)) err-not-recipient)
    
    ;; Verify code matches
    (asserts! (is-eq verification-code (get verification-code parcel)) err-unauthorized)
    
    ;; Cannot confirm if already delivered
    (asserts! (not (is-eq current-status status-delivered)) err-already-delivered)
    
    ;; Record status change
    (record-status-change parcel-id current-status status-delivered)
    
    ;; Update status and delivery time
    (map-set parcels
      { parcel-id: parcel-id }
      (merge parcel {
        status: status-delivered,
        delivered-at: (some stacks-block-height)
      })
    )
    
    ;; Update delivered count
    (var-set total-delivered (+ (var-get total-delivered) u1))
    
    (ok true)
  )
)

(define-public (cancel-parcel (parcel-id uint))
  (let
    (
      (parcel (unwrap! (map-get? parcels { parcel-id: parcel-id }) err-not-found))
      (current-status (get status parcel))
    )
    ;; Verify sender is owner or sender
    (asserts! (or (is-eq tx-sender (get owner parcel)) (is-eq tx-sender (get sender parcel))) err-unauthorized)
    
    ;; Cannot cancel if already delivered
    (asserts! (not (is-eq current-status status-delivered)) err-already-delivered)
    
    ;; Record status change
    (record-status-change parcel-id current-status status-cancelled)
    
    ;; Update status
    (map-set parcels
      { parcel-id: parcel-id }
      (merge parcel { status: status-cancelled })
    )
    
    (ok true)
  )
)

;; title: parcelx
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

