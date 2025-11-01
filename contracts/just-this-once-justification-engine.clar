;; Just-This-Once Justification Engine
;; Generates believable reasons why pizza doesn't count on Thursdays

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-unauthorized (err u104))

;; Data Variables
(define-data-var excuse-counter uint u0)
(define-data-var total-justifications-used uint u0)
(define-data-var global-rationalization-score uint u0)

;; Data Maps
(define-map excuses
  { excuse-id: uint }
  {
    creator: principal,
    excuse-text: (string-ascii 500),
    category: (string-ascii 50),
    believability-score: uint,
    times-used: uint,
    created-at: uint,
    is-active: bool
  }
)

(define-map user-excuse-history
  { user: principal, excuse-id: uint }
  {
    usage-count: uint,
    last-used: uint,
    effectiveness-rating: uint
  }
)

(define-map user-stats
  { user: principal }
  {
    total-excuses-used: uint,
    favorite-category: (string-ascii 50),
    rationalization-streak: uint,
    last-justification-date: uint
  }
)

(define-map category-stats
  { category: (string-ascii 50) }
  {
    total-uses: uint,
    average-believability: uint,
    active-excuses: uint
  }
)

;; Read-only functions
(define-read-only (get-excuse (excuse-id uint))
  (map-get? excuses { excuse-id: excuse-id })
)

(define-read-only (get-user-excuse-history (user principal) (excuse-id uint))
  (map-get? user-excuse-history { user: user, excuse-id: excuse-id })
)

(define-read-only (get-user-stats (user principal))
  (map-get? user-stats { user: user })
)

(define-read-only (get-category-stats (category (string-ascii 50)))
  (map-get? category-stats { category: category })
)

(define-read-only (get-excuse-counter)
  (ok (var-get excuse-counter))
)

(define-read-only (get-total-justifications)
  (ok (var-get total-justifications-used))
)

(define-read-only (get-global-rationalization-score)
  (ok (var-get global-rationalization-score))
)

(define-read-only (calculate-excuse-effectiveness (excuse-id uint))
  (let (
    (excuse-data (unwrap! (get-excuse excuse-id) err-not-found))
    (believability (get believability-score excuse-data))
    (times-used (get times-used excuse-data))
  )
    (ok (* believability (+ u1 times-used)))
  )
)

;; Public functions
(define-public (create-excuse (excuse-text (string-ascii 500)) (category (string-ascii 50)) (believability-score uint))
  (let (
    (new-id (+ (var-get excuse-counter) u1))
  )
    (asserts! (> (len excuse-text) u0) err-invalid-input)
    (asserts! (<= believability-score u100) err-invalid-input)
    
    (map-set excuses
      { excuse-id: new-id }
      {
        creator: tx-sender,
        excuse-text: excuse-text,
        category: category,
        believability-score: believability-score,
        times-used: u0,
        created-at: stacks-block-height,
        is-active: true
      }
    )
    
    ;; Update category stats
    (match (get-category-stats category)
      cat-stats (map-set category-stats
        { category: category }
        {
          total-uses: (get total-uses cat-stats),
          average-believability: (/ (+ (* (get average-believability cat-stats) (get active-excuses cat-stats)) believability-score) (+ (get active-excuses cat-stats) u1)),
          active-excuses: (+ (get active-excuses cat-stats) u1)
        }
      )
      (map-set category-stats
        { category: category }
        {
          total-uses: u0,
          average-believability: believability-score,
          active-excuses: u1
        }
      )
    )
    
    (var-set excuse-counter new-id)
    (ok new-id)
  )
)

(define-public (use-excuse (excuse-id uint))
  (let (
    (excuse-data (unwrap! (get-excuse excuse-id) err-not-found))
    (user-history (default-to
      { usage-count: u0, last-used: u0, effectiveness-rating: u0 }
      (get-user-excuse-history tx-sender excuse-id)
    ))
    (user-data (default-to
      { total-excuses-used: u0, favorite-category: "", rationalization-streak: u0, last-justification-date: u0 }
      (get-user-stats tx-sender)
    ))
  )
    (asserts! (get is-active excuse-data) err-invalid-input)
    
    ;; Update excuse usage
    (map-set excuses
      { excuse-id: excuse-id }
      (merge excuse-data { times-used: (+ (get times-used excuse-data) u1) })
    )
    
    ;; Update user history
    (map-set user-excuse-history
      { user: tx-sender, excuse-id: excuse-id }
      {
        usage-count: (+ (get usage-count user-history) u1),
        last-used: stacks-block-height,
        effectiveness-rating: (get believability-score excuse-data)
      }
    )
    
    ;; Update user stats
    (map-set user-stats
      { user: tx-sender }
      {
        total-excuses-used: (+ (get total-excuses-used user-data) u1),
        favorite-category: (get category excuse-data),
        rationalization-streak: (+ (get rationalization-streak user-data) u1),
        last-justification-date: stacks-block-height
      }
    )
    
    ;; Update global stats
    (var-set total-justifications-used (+ (var-get total-justifications-used) u1))
    (var-set global-rationalization-score (+ (var-get global-rationalization-score) (get believability-score excuse-data)))
    
    (ok true)
  )
)

(define-public (rate-excuse-effectiveness (excuse-id uint) (rating uint))
  (let (
    (excuse-data (unwrap! (get-excuse excuse-id) err-not-found))
    (user-history (unwrap! (get-user-excuse-history tx-sender excuse-id) err-not-found))
  )
    (asserts! (<= rating u100) err-invalid-input)
    (asserts! (> (get usage-count user-history) u0) err-unauthorized)
    
    (map-set user-excuse-history
      { user: tx-sender, excuse-id: excuse-id }
      (merge user-history { effectiveness-rating: rating })
    )
    
    (ok true)
  )
)

(define-public (deactivate-excuse (excuse-id uint))
  (let (
    (excuse-data (unwrap! (get-excuse excuse-id) err-not-found))
  )
    (asserts! (is-eq tx-sender (get creator excuse-data)) err-owner-only)
    
    (map-set excuses
      { excuse-id: excuse-id }
      (merge excuse-data { is-active: false })
    )
    
    (ok true)
  )
)

(define-public (reactivate-excuse (excuse-id uint))
  (let (
    (excuse-data (unwrap! (get-excuse excuse-id) err-not-found))
  )
    (asserts! (is-eq tx-sender (get creator excuse-data)) err-owner-only)
    
    (map-set excuses
      { excuse-id: excuse-id }
      (merge excuse-data { is-active: true })
    )
    
    (ok true)
  )
)

(define-public (update-believability-score (excuse-id uint) (new-score uint))
  (let (
    (excuse-data (unwrap! (get-excuse excuse-id) err-not-found))
  )
    (asserts! (is-eq tx-sender (get creator excuse-data)) err-owner-only)
    (asserts! (<= new-score u100) err-invalid-input)
    
    (map-set excuses
      { excuse-id: excuse-id }
      (merge excuse-data { believability-score: new-score })
    )
    
    (ok true)
  )
)

;; Initialize with some default excuses
(define-private (initialize-defaults)
  (begin
    (unwrap-panic (create-excuse "It's a special occasion" "celebration" u85))
    (unwrap-panic (create-excuse "I'll start fresh on Monday" "procrastination" u90))
    (unwrap-panic (create-excuse "One cheat day won't hurt" "rationalization" u80))
    (unwrap-panic (create-excuse "I deserve a reward" "self-care" u75))
    (unwrap-panic (create-excuse "It's rude to refuse" "social-pressure" u70))
  )
)

;; title: just-this-once-justification-engine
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

