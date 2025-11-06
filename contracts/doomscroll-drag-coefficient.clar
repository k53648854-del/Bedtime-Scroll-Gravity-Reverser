;; doomscroll-drag-coefficient
;; Adds friction via grayscale shaders and yawning prompts
;; This contract implements a drag coefficient system that progressively increases
;; friction on scrolling behaviors after bedtime hours (10 PM)

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-active (err u102))
(define-constant err-invalid-time (err u103))
(define-constant err-invalid-value (err u104))
(define-constant err-unauthorized (err u105))

;; Bedtime threshold in hours (24-hour format)
(define-constant bedtime-hour u22) ;; 10 PM

;; Friction levels
(define-constant friction-level-low u25)
(define-constant friction-level-medium u50)
(define-constant friction-level-high u75)
(define-constant friction-level-maximum u100)

;; Data Variables
(define-data-var grayscale-intensity uint u0)
(define-data-var global-friction-multiplier uint u100)
(define-data-var yawn-prompt-frequency uint u300) ;; seconds between prompts
(define-data-var total-users-enrolled uint u0)
(define-data-var total-scroll-events uint u0)

;; Data Maps
(define-map user-profiles
  principal
  {
    enrolled: bool,
    current-friction: uint,
    total-scroll-count: uint,
    last-scroll-time: uint,
    bedtime-overrides: uint,
    grayscale-preference: uint,
    yawn-prompt-count: uint,
    compliance-score: uint
  }
)

(define-map scroll-sessions
  { user: principal, session-id: uint }
  {
    start-time: uint,
    end-time: uint,
    scroll-count: uint,
    friction-applied: uint,
    yawns-triggered: uint,
    completed: bool
  }
)

(define-map daily-stats
  { user: principal, day: uint }
  {
    total-scrolls: uint,
    bedtime-scrolls: uint,
    friction-events: uint,
    avg-friction: uint
  }
)

;; Private Functions

(define-private (is-bedtime (current-hour uint))
  (>= current-hour bedtime-hour)
)

(define-private (calculate-friction (scroll-count uint) (time-past-bedtime uint))
  (let
    (
      (base-friction (if (<= scroll-count u10)
                         friction-level-low
                         (if (<= scroll-count u30)
                             friction-level-medium
                             (if (<= scroll-count u60)
                                 friction-level-high
                                 friction-level-maximum))))
      (time-multiplier (/ time-past-bedtime u60)) ;; increase per hour
    )
    (+ base-friction (* time-multiplier u5))
  )
)

(define-private (update-compliance-score (user principal) (friction-resisted uint))
  (let
    (
      (profile (unwrap! (map-get? user-profiles user) u0))
      (current-score (get compliance-score profile))
      (new-score (if (> friction-resisted u50)
                     (+ current-score u10)
                     (if (> current-score u5)
                         (- current-score u5)
                         u0)))
    )
    (map-set user-profiles user (merge profile { compliance-score: new-score }))
    new-score
  )
)

;; Public Functions

(define-public (enroll-user (grayscale-pref uint))
  (let
    (
      (user tx-sender)
    )
    (asserts! (<= grayscale-pref u100) err-invalid-value)
    (asserts! (is-none (map-get? user-profiles user)) err-already-active)
    
    (map-set user-profiles user {
      enrolled: true,
      current-friction: u0,
      total-scroll-count: u0,
      last-scroll-time: u0,
      bedtime-overrides: u0,
      grayscale-preference: grayscale-pref,
      yawn-prompt-count: u0,
      compliance-score: u100
    })
    
    (var-set total-users-enrolled (+ (var-get total-users-enrolled) u1))
    (ok true)
  )
)

(define-public (record-scroll-event (current-hour uint) (session-id uint))
  (let
    (
      (user tx-sender)
      (profile (unwrap! (map-get? user-profiles user) err-not-found))
      (is-bedtime-now (is-bedtime current-hour))
      (time-past (if (>= current-hour bedtime-hour)
                     (- current-hour bedtime-hour)
                     u0))
      (new-scroll-count (+ (get total-scroll-count profile) u1))
      (friction (if is-bedtime-now
                   (calculate-friction new-scroll-count time-past)
                   u0))
    )
    (asserts! (< current-hour u24) err-invalid-time)
    (asserts! (get enrolled profile) err-unauthorized)
    
    ;; Update user profile
    (map-set user-profiles user (merge profile {
      total-scroll-count: new-scroll-count,
      current-friction: friction,
      last-scroll-time: stacks-block-height
    }))
    
    ;; Update or create session
    (match (map-get? scroll-sessions { user: user, session-id: session-id })
      session (map-set scroll-sessions { user: user, session-id: session-id }
                (merge session {
                  scroll-count: (+ (get scroll-count session) u1),
                  friction-applied: friction
                }))
      (map-set scroll-sessions { user: user, session-id: session-id } {
        start-time: stacks-block-height,
        end-time: u0,
        scroll-count: u1,
        friction-applied: friction,
        yawns-triggered: u0,
        completed: false
      })
    )
    
    (var-set total-scroll-events (+ (var-get total-scroll-events) u1))
    (ok friction)
  )
)

(define-public (trigger-yawn-prompt (session-id uint))
  (let
    (
      (user tx-sender)
      (profile (unwrap! (map-get? user-profiles user) err-not-found))
      (session (unwrap! (map-get? scroll-sessions { user: user, session-id: session-id }) err-not-found))
      (new-yawn-count (+ (get yawn-prompt-count profile) u1))
    )
    (map-set user-profiles user (merge profile {
      yawn-prompt-count: new-yawn-count
    }))
    
    (map-set scroll-sessions { user: user, session-id: session-id }
      (merge session {
        yawns-triggered: (+ (get yawns-triggered session) u1)
      }))
    
    (ok new-yawn-count)
  )
)

(define-public (end-session (session-id uint))
  (let
    (
      (user tx-sender)
      (session (unwrap! (map-get? scroll-sessions { user: user, session-id: session-id }) err-not-found))
    )
    (map-set scroll-sessions { user: user, session-id: session-id }
      (merge session {
        end-time: stacks-block-height,
        completed: true
      }))
    
    (ok true)
  )
)

(define-public (update-grayscale-intensity (new-intensity uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-intensity u100) err-invalid-value)
    (var-set grayscale-intensity new-intensity)
    (ok true)
  )
)

(define-public (update-friction-multiplier (new-multiplier uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-multiplier u200) err-invalid-value)
    (var-set global-friction-multiplier new-multiplier)
    (ok true)
  )
)

;; Read-only Functions

(define-read-only (get-user-profile (user principal))
  (ok (map-get? user-profiles user))
)

(define-read-only (get-session-details (user principal) (session-id uint))
  (ok (map-get? scroll-sessions { user: user, session-id: session-id }))
)

(define-read-only (get-current-friction (user principal))
  (ok (get current-friction (default-to 
    { enrolled: false, current-friction: u0, total-scroll-count: u0, 
      last-scroll-time: u0, bedtime-overrides: u0, grayscale-preference: u0,
      yawn-prompt-count: u0, compliance-score: u0 }
    (map-get? user-profiles user))))
)

(define-read-only (get-grayscale-intensity)
  (ok (var-get grayscale-intensity))
)

(define-read-only (get-global-stats)
  (ok {
    total-users: (var-get total-users-enrolled),
    total-scrolls: (var-get total-scroll-events),
    friction-multiplier: (var-get global-friction-multiplier)
  })
)

(define-read-only (calculate-user-friction (user principal) (current-hour uint))
  (let
    (
      (profile (unwrap! (map-get? user-profiles user) err-not-found))
      (scroll-count (get total-scroll-count profile))
      (time-past (if (>= current-hour bedtime-hour)
                     (- current-hour bedtime-hour)
                     u0))
    )
    (if (is-bedtime current-hour)
        (ok (calculate-friction scroll-count time-past))
        (ok u0))
  )
)

(define-read-only (is-enrolled (user principal))
  (ok (get enrolled (default-to 
    { enrolled: false, current-friction: u0, total-scroll-count: u0, 
      last-scroll-time: u0, bedtime-overrides: u0, grayscale-preference: u0,
      yawn-prompt-count: u0, compliance-score: u0 }
    (map-get? user-profiles user))))
)

;; title: doomscroll-drag-coefficient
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

