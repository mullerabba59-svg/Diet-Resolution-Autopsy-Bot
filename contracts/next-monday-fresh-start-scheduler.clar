;; Next-Monday Fresh-Start Scheduler
;; Perpetually reschedules diet start date based on life events

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-date (err u202))
(define-constant err-already-scheduled (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-invalid-input (err u205))

;; Data Variables
(define-data-var commitment-counter uint u0)
(define-data-var total-postponements uint u0)
(define-data-var total-commitments-made uint u0)
(define-data-var average-postponement-days uint u0)

;; Data Maps
(define-map commitments
  { commitment-id: uint }
  {
    user: principal,
    original-start-date: uint,
    current-start-date: uint,
    diet-type: (string-ascii 100),
    reason: (string-ascii 200),
    postponement-count: uint,
    is-active: bool,
    created-at: uint
  }
)

(define-map life-events
  { event-id: uint }
  {
    event-name: (string-ascii 100),
    event-type: (string-ascii 50),
    postponement-days: uint,
    priority-level: uint,
    is-valid: bool
  }
)

(define-map user-commitments
  { user: principal }
  {
    active-commitment-id: uint,
    total-commitments: uint,
    total-postponements: uint,
    longest-streak: uint,
    current-streak: uint,
    last-start-date: uint
  }
)

(define-map postponement-history
  { commitment-id: uint, postponement-index: uint }
  {
    old-date: uint,
    new-date: uint,
    event-id: uint,
    reason: (string-ascii 200),
    postponed-at: uint
  }
)

(define-map event-usage-stats
  { event-id: uint }
  {
    times-used: uint,
    total-days-postponed: uint,
    unique-users: uint
  }
)

(define-data-var event-counter uint u0)

;; Read-only functions
(define-read-only (get-commitment (commitment-id uint))
  (map-get? commitments { commitment-id: commitment-id })
)

(define-read-only (get-life-event (event-id uint))
  (map-get? life-events { event-id: event-id })
)

(define-read-only (get-user-commitments (user principal))
  (map-get? user-commitments { user: user })
)

(define-read-only (get-postponement-history (commitment-id uint) (postponement-index uint))
  (map-get? postponement-history { commitment-id: commitment-id, postponement-index: postponement-index })
)

(define-read-only (get-event-usage-stats (event-id uint))
  (map-get? event-usage-stats { event-id: event-id })
)

(define-read-only (get-commitment-counter)
  (ok (var-get commitment-counter))
)

(define-read-only (get-total-postponements)
  (ok (var-get total-postponements))
)

(define-read-only (get-average-postponement-days)
  (ok (var-get average-postponement-days))
)

(define-read-only (calculate-next-monday (current-block uint))
  (let (
    (days-until-monday u7)
  )
    (ok (+ current-block (* days-until-monday u144)))
  )
)

;; Public functions
(define-public (create-commitment (start-date uint) (diet-type (string-ascii 100)) (reason (string-ascii 200)))
  (let (
    (new-id (+ (var-get commitment-counter) u1))
    (user-data (default-to
      { active-commitment-id: u0, total-commitments: u0, total-postponements: u0, longest-streak: u0, current-streak: u0, last-start-date: u0 }
      (get-user-commitments tx-sender)
    ))
  )
    (asserts! (> start-date stacks-block-height) err-invalid-date)
    (asserts! (> (len diet-type) u0) err-invalid-input)
    
    (map-set commitments
      { commitment-id: new-id }
      {
        user: tx-sender,
        original-start-date: start-date,
        current-start-date: start-date,
        diet-type: diet-type,
        reason: reason,
        postponement-count: u0,
        is-active: true,
        created-at: stacks-block-height
      }
    )
    
    (map-set user-commitments
      { user: tx-sender }
      {
        active-commitment-id: new-id,
        total-commitments: (+ (get total-commitments user-data) u1),
        total-postponements: (get total-postponements user-data),
        longest-streak: (get longest-streak user-data),
        current-streak: u0,
        last-start-date: start-date
      }
    )
    
    (var-set commitment-counter new-id)
    (var-set total-commitments-made (+ (var-get total-commitments-made) u1))
    (ok new-id)
  )
)

(define-public (register-life-event (event-name (string-ascii 100)) (event-type (string-ascii 50)) (postponement-days uint) (priority-level uint))
  (let (
    (new-event-id (+ (var-get event-counter) u1))
  )
    (asserts! (> (len event-name) u0) err-invalid-input)
    (asserts! (<= priority-level u10) err-invalid-input)
    
    (map-set life-events
      { event-id: new-event-id }
      {
        event-name: event-name,
        event-type: event-type,
        postponement-days: postponement-days,
        priority-level: priority-level,
        is-valid: true
      }
    )
    
    (map-set event-usage-stats
      { event-id: new-event-id }
      {
        times-used: u0,
        total-days-postponed: u0,
        unique-users: u0
      }
    )
    
    (var-set event-counter new-event-id)
    (ok new-event-id)
  )
)

(define-public (postpone-commitment (commitment-id uint) (event-id uint) (additional-reason (string-ascii 200)))
  (let (
    (commitment-data (unwrap! (get-commitment commitment-id) err-not-found))
    (event-data (unwrap! (get-life-event event-id) err-not-found))
    (user-data (unwrap! (get-user-commitments tx-sender) err-not-found))
    (postponement-days (get postponement-days event-data))
    (new-start-date (+ (get current-start-date commitment-data) (* postponement-days u144)))
    (postponement-index (get postponement-count commitment-data))
    (event-stats (default-to
      { times-used: u0, total-days-postponed: u0, unique-users: u0 }
      (get-event-usage-stats event-id)
    ))
  )
    (asserts! (is-eq tx-sender (get user commitment-data)) err-unauthorized)
    (asserts! (get is-active commitment-data) err-invalid-input)
    (asserts! (get is-valid event-data) err-invalid-input)
    
    ;; Update commitment
    (map-set commitments
      { commitment-id: commitment-id }
      (merge commitment-data {
        current-start-date: new-start-date,
        postponement-count: (+ (get postponement-count commitment-data) u1)
      })
    )
    
    ;; Record postponement history
    (map-set postponement-history
      { commitment-id: commitment-id, postponement-index: postponement-index }
      {
        old-date: (get current-start-date commitment-data),
        new-date: new-start-date,
        event-id: event-id,
        reason: additional-reason,
        postponed-at: stacks-block-height
      }
    )
    
    ;; Update user stats
    (map-set user-commitments
      { user: tx-sender }
      (merge user-data {
        total-postponements: (+ (get total-postponements user-data) u1),
        last-start-date: new-start-date
      })
    )
    
    ;; Update event stats
    (map-set event-usage-stats
      { event-id: event-id }
      {
        times-used: (+ (get times-used event-stats) u1),
        total-days-postponed: (+ (get total-days-postponed event-stats) postponement-days),
        unique-users: (get unique-users event-stats)
      }
    )
    
    ;; Update global stats
    (var-set total-postponements (+ (var-get total-postponements) u1))
    (let (
      (total-days (+ (var-get average-postponement-days) postponement-days))
      (total-count (var-get total-postponements))
    )
      (var-set average-postponement-days (/ total-days total-count))
    )
    
    (ok new-start-date)
  )
)

(define-public (reschedule-to-next-monday (commitment-id uint) (reason (string-ascii 200)))
  (let (
    (commitment-data (unwrap! (get-commitment commitment-id) err-not-found))
    (next-monday (unwrap! (calculate-next-monday stacks-block-height) err-invalid-date))
  )
    (asserts! (is-eq tx-sender (get user commitment-data)) err-unauthorized)
    (asserts! (get is-active commitment-data) err-invalid-input)
    
    (map-set commitments
      { commitment-id: commitment-id }
      (merge commitment-data {
        current-start-date: next-monday,
        postponement-count: (+ (get postponement-count commitment-data) u1)
      })
    )
    
    (var-set total-postponements (+ (var-get total-postponements) u1))
    (ok next-monday)
  )
)

(define-public (cancel-commitment (commitment-id uint))
  (let (
    (commitment-data (unwrap! (get-commitment commitment-id) err-not-found))
  )
    (asserts! (is-eq tx-sender (get user commitment-data)) err-unauthorized)
    
    (map-set commitments
      { commitment-id: commitment-id }
      (merge commitment-data { is-active: false })
    )
    
    (ok true)
  )
)

(define-public (reactivate-commitment (commitment-id uint) (new-start-date uint))
  (let (
    (commitment-data (unwrap! (get-commitment commitment-id) err-not-found))
  )
    (asserts! (is-eq tx-sender (get user commitment-data)) err-unauthorized)
    (asserts! (> new-start-date stacks-block-height) err-invalid-date)
    
    (map-set commitments
      { commitment-id: commitment-id }
      (merge commitment-data {
        is-active: true,
        current-start-date: new-start-date
      })
    )
    
    (ok true)
  )
)

;; Initialize with default life events
(define-private (initialize-default-events)
  (begin
    (unwrap-panic (register-life-event "Birthday Week" "celebration" u7 u8))
    (unwrap-panic (register-life-event "Work Deadline" "stress" u3 u7))
    (unwrap-panic (register-life-event "Holiday Season" "celebration" u14 u9))
    (unwrap-panic (register-life-event "Vacation" "travel" u10 u6))
    (unwrap-panic (register-life-event "Bad Day" "emotional" u1 u5))
  )
)

;; title: next-monday-fresh-start-scheduler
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

