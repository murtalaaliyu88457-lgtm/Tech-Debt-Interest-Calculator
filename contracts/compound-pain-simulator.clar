;; compound-pain-simulator
;; Models future bug volume and performance drag from technical debt
;; Tracks debt accumulation and projects compound pain over time

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-DEBT-NOT-FOUND (err u101))
(define-constant ERR-INVALID-PARAMETERS (err u102))
(define-constant ERR-DEBT-ALREADY-EXISTS (err u103))
(define-constant ERR-CALCULATION-OVERFLOW (err u104))

;; Maximum values to prevent overflow
(define-constant MAX-RATE u10000) ;; 100.00% in basis points
(define-constant MAX-PRINCIPAL u1000000) ;; Maximum initial cost in hours
(define-constant BASIS-POINTS u10000) ;; For percentage calculations

;; Debt categories
(define-constant CATEGORY-PERFORMANCE u1)
(define-constant CATEGORY-MAINTAINABILITY u2)
(define-constant CATEGORY-SECURITY u3)
(define-constant CATEGORY-SCALABILITY u4)
(define-constant CATEGORY-DOCUMENTATION u5)

;; Data Variables
(define-data-var debt-counter uint u0)
(define-data-var total-debt-tracked uint u0)

;; Data Maps
(define-map debts
  { debt-id: uint }
  {
    description: (string-ascii 256),
    principal: uint,
    rate: uint,
    created-at: uint,
    category: uint,
    creator: principal,
    is-active: bool
  }
)

(define-map debt-projections
  { debt-id: uint, months-ahead: uint }
  {
    bug-estimate: uint,
    velocity-impact: uint,
    total-cost: uint,
    last-updated: uint
  }
)

(define-map debt-by-category
  { category: uint }
  { count: uint, total-principal: uint }
)

;; Private Functions

(define-private (calculate-compound-cost (principal uint) (rate uint) (periods uint))
  ;; Simple compound calculation: amount * (1 + rate)^periods
  ;; We approximate by applying linear growth to avoid recursion
  (let
    (
      (total-rate-increase (+ BASIS-POINTS (* rate periods)))
      (compound-result (/ (* principal total-rate-increase) BASIS-POINTS))
    )
    (if (> compound-result MAX-PRINCIPAL)
      MAX-PRINCIPAL
      compound-result
    )
  )
)

(define-private (estimate-bugs (debt-cost uint) (category uint))
  (let
    (
      (category-multiplier (if (is-eq category CATEGORY-SECURITY)
        u3
        (if (is-eq category CATEGORY-PERFORMANCE)
          u2
          u1
        )
      ))
    )
    (/ (* debt-cost category-multiplier) u100)
  )
)

(define-private (calculate-velocity-impact (debt-cost uint) (initial-principal uint))
  (let
    (
      (cost-ratio (if (> initial-principal u0)
        (/ (* debt-cost BASIS-POINTS) initial-principal)
        u0
      ))
    )
    (if (> cost-ratio BASIS-POINTS)
      (let ((pct (/ cost-ratio u100)))
        (if (> pct u100) u100 pct)
      )
      u0
    )
  )
)

(define-private (is-valid-category (category uint))
  (and
    (>= category CATEGORY-PERFORMANCE)
    (<= category CATEGORY-DOCUMENTATION)
  )
)

;; Public Functions

(define-public (record-debt (description (string-ascii 256)) (principal uint) (rate uint) (category uint))
  (let
    (
      (debt-id (+ (var-get debt-counter) u1))
    )
    (asserts! (<= principal MAX-PRINCIPAL) ERR-INVALID-PARAMETERS)
    (asserts! (<= rate MAX-RATE) ERR-INVALID-PARAMETERS)
    (asserts! (> principal u0) ERR-INVALID-PARAMETERS)
    (asserts! (is-valid-category category) ERR-INVALID-PARAMETERS)
    
    (map-set debts
      { debt-id: debt-id }
      {
        description: description,
        principal: principal,
        rate: rate,
        created-at: stacks-block-height,
        category: category,
        creator: tx-sender,
        is-active: true
      }
    )
    
    ;; Update category tracking
    (match (map-get? debt-by-category { category: category })
      category-data (map-set debt-by-category
        { category: category }
        {
          count: (+ (get count category-data) u1),
          total-principal: (+ (get total-principal category-data) principal)
        }
      )
      (map-set debt-by-category
        { category: category }
        { count: u1, total-principal: principal }
      )
    )
    
    (var-set debt-counter debt-id)
    (var-set total-debt-tracked (+ (var-get total-debt-tracked) principal))
    (ok debt-id)
  )
)

(define-public (project-pain (debt-id uint) (months-ahead uint))
  (let
    (
      (debt-data (unwrap! (map-get? debts { debt-id: debt-id }) ERR-DEBT-NOT-FOUND))
      (principal (get principal debt-data))
      (rate (get rate debt-data))
      (category (get category debt-data))
      (compound-cost (calculate-compound-cost principal rate months-ahead))
      (bug-count (estimate-bugs compound-cost category))
      (velocity-loss (calculate-velocity-impact compound-cost principal))
    )
    (asserts! (get is-active debt-data) ERR-DEBT-NOT-FOUND)
    (asserts! (<= months-ahead u120) ERR-INVALID-PARAMETERS) ;; Max 10 years projection
    
    (map-set debt-projections
      { debt-id: debt-id, months-ahead: months-ahead }
      {
        bug-estimate: bug-count,
        velocity-impact: velocity-loss,
        total-cost: compound-cost,
        last-updated: stacks-block-height
      }
    )
    
    (ok {
      debt-id: debt-id,
      months-ahead: months-ahead,
      bug-estimate: bug-count,
      velocity-impact: velocity-loss,
      total-cost: compound-cost
    })
  )
)

(define-public (mark-debt-resolved (debt-id uint))
  (let
    (
      (debt-data (unwrap! (map-get? debts { debt-id: debt-id }) ERR-DEBT-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get creator debt-data)) ERR-NOT-AUTHORIZED)
    (asserts! (get is-active debt-data) ERR-DEBT-NOT-FOUND)
    
    (map-set debts
      { debt-id: debt-id }
      (merge debt-data { is-active: false })
    )
    (ok true)
  )
)

(define-public (update-debt-rate (debt-id uint) (new-rate uint))
  (let
    (
      (debt-data (unwrap! (map-get? debts { debt-id: debt-id }) ERR-DEBT-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (<= new-rate MAX-RATE) ERR-INVALID-PARAMETERS)
    (asserts! (get is-active debt-data) ERR-DEBT-NOT-FOUND)
    
    (map-set debts
      { debt-id: debt-id }
      (merge debt-data { rate: new-rate })
    )
    (ok true)
  )
)

;; Read-only Functions

(define-read-only (get-debt (debt-id uint))
  (ok (map-get? debts { debt-id: debt-id }))
)

(define-read-only (get-projection (debt-id uint) (months-ahead uint))
  (ok (map-get? debt-projections { debt-id: debt-id, months-ahead: months-ahead }))
)

(define-read-only (get-category-stats (category uint))
  (ok (map-get? debt-by-category { category: category }))
)

(define-read-only (get-total-debt-count)
  (ok (var-get debt-counter))
)

(define-read-only (get-total-debt-tracked)
  (ok (var-get total-debt-tracked))
)

(define-read-only (calculate-immediate-impact (debt-id uint))
  (let
    (
      (debt-data (unwrap! (map-get? debts { debt-id: debt-id }) ERR-DEBT-NOT-FOUND))
      (principal (get principal debt-data))
      (category (get category debt-data))
    )
    (ok {
      current-bug-risk: (estimate-bugs principal category),
      maintenance-overhead: (/ principal u10),
      time-cost-per-sprint: (/ principal u20)
    })
  )
)

(define-read-only (get-contract-owner)
  (ok CONTRACT-OWNER)
)

;; title: compound-pain-simulator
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

