;; pillow-first-policy-enforcer
;; Enforces a 'device on nightstand before thumb unlocks' protocol
;; This contract ensures users must physically place their device on a nightstand
;; before they can unlock and continue scrolling after bedtime

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-registered (err u202))
(define-constant err-invalid-location (err u203))
(define-constant err-device-not-placed (err u204))
(define-constant err-unauthorized (err u205))
(define-constant err-bypass-detected (err u206))
(define-constant err-invalid-input (err u207))

;; Validation thresholds
(define-constant max-distance-meters u5) ;; 5 meters from nightstand
(define-constant placement-duration-seconds u10) ;; must stay for 10 seconds
(define-constant max-bypass-attempts u3)

;; Data Variables
(define-data-var total-devices-registered uint u0)
(define-data-var total-placements uint u0)
(define-data-var total-bypass-attempts uint u0)
(define-data-var enforcement-enabled bool true)

;; Data Maps
(define-map device-registry
  principal
  {
    registered: bool,
    device-id: (string-ascii 64),
    nightstand-latitude: int,
    nightstand-longitude: int,
    placement-count: uint,
    bypass-attempts: uint,
    last-placement-time: uint,
    compliance-status: bool,
    unlock-granted: bool
  }
)

(define-map placement-events
  { user: principal, event-id: uint }
  {
    timestamp: uint,
    latitude: int,
    longitude: int,
    distance-from-nightstand: uint,
    duration: uint,
    verified: bool,
    unlock-granted: bool
  }
)

(define-map unlock-sessions
  { user: principal, session-id: uint }
  {
    unlock-time: uint,
    placement-verified: bool,
    session-active: bool,
    duration: uint,
    ended-at: uint
  }
)

(define-map bypass-logs
  { user: principal, attempt-id: uint }
  {
    timestamp: uint,
    bypass-type: (string-ascii 32),
    detected: bool,
    action-taken: (string-ascii 64)
  }
)

;; Private Functions

(define-private (calculate-distance (lat1 int) (lon1 int) (lat2 int) (lon2 int))
  ;; Simplified distance calculation (in practice would use Haversine formula)
  ;; Returns distance in arbitrary units for demonstration
  (let
    (
      (lat-diff (if (> lat1 lat2) (- lat1 lat2) (- lat2 lat1)))
      (lon-diff (if (> lon1 lon2) (- lon1 lon2) (- lon2 lon1)))
    )
    (+ (to-uint lat-diff) (to-uint lon-diff))
  )
)

(define-private (is-within-nightstand-radius (user-lat int) (user-lon int) (nightstand-lat int) (nightstand-lon int))
  (let
    (
      (distance (calculate-distance user-lat user-lon nightstand-lat nightstand-lon))
    )
    (<= distance max-distance-meters)
  )
)

(define-private (validate-placement-duration (start-time uint) (end-time uint))
  (let
    (
      (duration (- end-time start-time))
    )
    (>= duration placement-duration-seconds)
  )
)

(define-private (increment-bypass-counter (user principal))
  (let
    (
      (device (unwrap! (map-get? device-registry user) u0))
      (current-attempts (get bypass-attempts device))
      (new-attempts (+ current-attempts u1))
    )
    (map-set device-registry user (merge device {
      bypass-attempts: new-attempts,
      compliance-status: (< new-attempts max-bypass-attempts)
    }))
    new-attempts
  )
)

;; Public Functions

(define-public (register-device (device-id (string-ascii 64)) (nightstand-lat int) (nightstand-lon int))
  (let
    (
      (user tx-sender)
    )
    (asserts! (> (len device-id) u0) err-invalid-input)
    (asserts! (is-none (map-get? device-registry user)) err-already-registered)
    
    (map-set device-registry user {
      registered: true,
      device-id: device-id,
      nightstand-latitude: nightstand-lat,
      nightstand-longitude: nightstand-lon,
      placement-count: u0,
      bypass-attempts: u0,
      last-placement-time: u0,
      compliance-status: true,
      unlock-granted: false
    })
    
    (var-set total-devices-registered (+ (var-get total-devices-registered) u1))
    (ok true)
  )
)

(define-public (verify-device-placement (current-lat int) (current-lon int) (event-id uint))
  (let
    (
      (user tx-sender)
      (device (unwrap! (map-get? device-registry user) err-not-found))
      (nightstand-lat (get nightstand-latitude device))
      (nightstand-lon (get nightstand-longitude device))
      (is-valid-location (is-within-nightstand-radius current-lat current-lon nightstand-lat nightstand-lon))
      (distance (calculate-distance current-lat current-lon nightstand-lat nightstand-lon))
    )
    (asserts! (get registered device) err-unauthorized)
    (asserts! (var-get enforcement-enabled) (ok false))
    
    (if is-valid-location
      (begin
        ;; Valid placement
        (map-set device-registry user (merge device {
          placement-count: (+ (get placement-count device) u1),
          last-placement-time: stacks-block-height,
          unlock-granted: true
        }))
        
        (map-set placement-events { user: user, event-id: event-id } {
          timestamp: stacks-block-height,
          latitude: current-lat,
          longitude: current-lon,
          distance-from-nightstand: distance,
          duration: u0,
          verified: true,
          unlock-granted: true
        })
        
        (var-set total-placements (+ (var-get total-placements) u1))
        (ok true)
      )
      (begin
        ;; Invalid placement - log as bypass attempt
        (increment-bypass-counter user)
        (var-set total-bypass-attempts (+ (var-get total-bypass-attempts) u1))
        
        (map-set placement-events { user: user, event-id: event-id } {
          timestamp: stacks-block-height,
          latitude: current-lat,
          longitude: current-lon,
          distance-from-nightstand: distance,
          duration: u0,
          verified: false,
          unlock-granted: false
        })
        
        err-invalid-location
      )
    )
  )
)

(define-public (request-unlock (session-id uint))
  (let
    (
      (user tx-sender)
      (device (unwrap! (map-get? device-registry user) err-not-found))
    )
    (asserts! (get registered device) err-unauthorized)
    (asserts! (get unlock-granted device) err-device-not-placed)
    (asserts! (get compliance-status device) err-bypass-detected)
    
    (map-set unlock-sessions { user: user, session-id: session-id } {
      unlock-time: stacks-block-height,
      placement-verified: true,
      session-active: true,
      duration: u0,
      ended-at: u0
    })
    
    ;; Reset unlock-granted flag (requires new placement next time)
    (map-set device-registry user (merge device {
      unlock-granted: false
    }))
    
    (ok true)
  )
)

(define-public (end-unlock-session (session-id uint))
  (let
    (
      (user tx-sender)
      (session (unwrap! (map-get? unlock-sessions { user: user, session-id: session-id }) err-not-found))
      (duration (- stacks-block-height (get unlock-time session)))
    )
    (map-set unlock-sessions { user: user, session-id: session-id }
      (merge session {
        session-active: false,
        duration: duration,
        ended-at: stacks-block-height
      }))
    
    (ok true)
  )
)

(define-public (log-bypass-attempt (attempt-id uint) (bypass-type (string-ascii 32)))
  (let
    (
      (user tx-sender)
      (device (unwrap! (map-get? device-registry user) err-not-found))
    )
    (increment-bypass-counter user)
    
    (map-set bypass-logs { user: user, attempt-id: attempt-id } {
      timestamp: stacks-block-height,
      bypass-type: bypass-type,
      detected: true,
      action-taken: "unlock-denied"
    })
    
    (var-set total-bypass-attempts (+ (var-get total-bypass-attempts) u1))
    (ok true)
  )
)

(define-public (reset-bypass-counter)
  (let
    (
      (user tx-sender)
      (device (unwrap! (map-get? device-registry user) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set device-registry user (merge device {
      bypass-attempts: u0,
      compliance-status: true
    }))
    
    (ok true)
  )
)

(define-public (update-nightstand-location (new-lat int) (new-lon int))
  (let
    (
      (user tx-sender)
      (device (unwrap! (map-get? device-registry user) err-not-found))
    )
    (map-set device-registry user (merge device {
      nightstand-latitude: new-lat,
      nightstand-longitude: new-lon
    }))
    
    (ok true)
  )
)

(define-public (toggle-enforcement (enabled bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set enforcement-enabled enabled)
    (ok true)
  )
)

;; Read-only Functions

(define-read-only (get-device-info (user principal))
  (ok (map-get? device-registry user))
)

(define-read-only (get-placement-event (user principal) (event-id uint))
  (ok (map-get? placement-events { user: user, event-id: event-id }))
)

(define-read-only (get-unlock-session (user principal) (session-id uint))
  (ok (map-get? unlock-sessions { user: user, session-id: session-id }))
)

(define-read-only (is-unlock-granted (user principal))
  (ok (get unlock-granted (default-to
    { registered: false, device-id: "", nightstand-latitude: 0, nightstand-longitude: 0,
      placement-count: u0, bypass-attempts: u0, last-placement-time: u0,
      compliance-status: false, unlock-granted: false }
    (map-get? device-registry user))))
)

(define-read-only (get-compliance-status (user principal))
  (ok (get compliance-status (default-to
    { registered: false, device-id: "", nightstand-latitude: 0, nightstand-longitude: 0,
      placement-count: u0, bypass-attempts: u0, last-placement-time: u0,
      compliance-status: false, unlock-granted: false }
    (map-get? device-registry user))))
)

(define-read-only (get-global-stats)
  (ok {
    total-devices: (var-get total-devices-registered),
    total-placements: (var-get total-placements),
    total-bypasses: (var-get total-bypass-attempts),
    enforcement-active: (var-get enforcement-enabled)
  })
)

(define-read-only (get-bypass-log (user principal) (attempt-id uint))
  (ok (map-get? bypass-logs { user: user, attempt-id: attempt-id }))
)

;; title: pillow-first-policy-enforcer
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

