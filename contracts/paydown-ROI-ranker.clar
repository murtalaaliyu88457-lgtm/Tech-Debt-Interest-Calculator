;; paydown-ROI-ranker
;; Prioritizes refactors by ROI and blast radius
;; Helps teams decide which technical debt to pay down first

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-REFACTOR-NOT-FOUND (err u201))
(define-constant ERR-INVALID-PARAMETERS (err u202))
(define-constant ERR-ALREADY-COMPLETED (err u203))
(define-constant ERR-INVALID-PRIORITY (err u204))

;; ROI calculation constants
(define-constant SCALE-FACTOR u10000)
(define-constant MAX-REFACTOR-COST u100000)
(define-constant MAX-BLAST-RADIUS u1000)
(define-constant MAX-RISK-SCORE u100)

;; Priority levels
(define-constant PRIORITY-CRITICAL u1)
(define-constant PRIORITY-HIGH u2)
(define-constant PRIORITY-MEDIUM u3)
(define-constant PRIORITY-LOW u4)
(define-constant PRIORITY-DEFER u5)

;; Recommendation types
(define-constant REC-PAY-NOW u1)
(define-constant REC-PAY-SOON u2)
(define-constant REC-DEFER u3)
(define-constant REC-ACCEPT u4)

;; Data Variables
(define-data-var refactor-counter uint u0)
(define-data-var total-refactors-completed uint u0)
(define-data-var total-roi-gained uint u0)

;; Data Maps
(define-map refactor-items
  { refactor-id: uint }
  {
    debt-reference: (string-ascii 256),
    refactor-cost: uint,
    current-pain-cost: uint,
    blast-radius: uint,
    affected-teams: uint,
    submitter: principal,
    created-at: uint,
    is-completed: bool
  }
)

(define-map roi-analysis
  { refactor-id: uint }
  {
    roi-score: uint,
    payback-period: uint,
    annual-savings: uint,
    risk-adjusted-roi: uint,
    last-calculated: uint
  }
)

(define-map priority-scores
  { refactor-id: uint }
  {
    total-score: uint,
    roi-weight: uint,
    blast-weight: uint,
    risk-weight: uint,
    strategic-weight: uint,
    recommendation: uint,
    priority-level: uint
  }
)

(define-map team-capacity
  { team-id: uint }
  {
    available-hours: uint,
    allocated-hours: uint,
    completed-refactors: uint
  }
)

;; Private Functions

(define-private (calculate-roi (refactor-cost uint) (annual-savings uint))
  (if (is-eq refactor-cost u0)
    u0
    (let
      (
        (roi-raw (/ (* (- annual-savings refactor-cost) SCALE-FACTOR) refactor-cost))
      )
      roi-raw
    )
  )
)

(define-private (calculate-payback-period (refactor-cost uint) (monthly-savings uint))
  (if (is-eq monthly-savings u0)
    u999 ;; Never pays back
    (/ refactor-cost monthly-savings)
  )
)

(define-private (calculate-blast-score (blast-radius uint) (affected-teams uint))
  (let
    (
      (raw-radius (/ (* blast-radius u100) MAX-BLAST-RADIUS))
      (radius-score (if (> raw-radius u100) u100 raw-radius))
      (team-multiplier (+ u100 (* affected-teams u10)))
      (prod (/ (* radius-score team-multiplier) u100))
    )
    (if (> prod u100) u100 prod)
  )
)

(define-private (calculate-risk-adjusted-roi (base-roi uint) (risk-score uint))
  (let
    (
      (risk-factor (- u100 risk-score))
    )
    (/ (* base-roi risk-factor) u100)
  )
)

(define-private (determine-recommendation (roi-score uint) (payback-period uint) (risk-score uint))
  (if (and (> roi-score u15000) (< payback-period u6) (< risk-score u30))
    REC-PAY-NOW
    (if (and (> roi-score u8000) (< payback-period u12) (< risk-score u50))
      REC-PAY-SOON
      (if (and (> roi-score u3000) (< payback-period u24))
        REC-DEFER
        REC-ACCEPT
      )
    )
  )
)

(define-private (calculate-priority-level (total-score uint))
  (if (>= total-score u8000)
    PRIORITY-CRITICAL
    (if (>= total-score u6000)
      PRIORITY-HIGH
      (if (>= total-score u4000)
        PRIORITY-MEDIUM
        (if (>= total-score u2000)
          PRIORITY-LOW
          PRIORITY-DEFER
        )
      )
    )
  )
)

(define-private (calculate-weighted-score (roi uint) (blast uint) (risk uint) (strategic uint))
  (let
    (
      (roi-weighted (/ (* roi u40) u100))
      (blast-weighted (/ (* blast u30) u100))
      (risk-weighted (/ (* risk u20) u100))
      (strategic-weighted (/ (* strategic u10) u100))
    )
    (+ (+ roi-weighted blast-weighted) (+ risk-weighted strategic-weighted))
  )
)

;; Public Functions

(define-public (submit-refactor 
  (debt-ref (string-ascii 256)) 
  (refactor-cost uint) 
  (current-pain-cost uint)
  (blast-radius uint)
  (affected-teams uint))
  (let
    (
      (refactor-id (+ (var-get refactor-counter) u1))
    )
    (asserts! (<= refactor-cost MAX-REFACTOR-COST) ERR-INVALID-PARAMETERS)
    (asserts! (<= blast-radius MAX-BLAST-RADIUS) ERR-INVALID-PARAMETERS)
    (asserts! (> refactor-cost u0) ERR-INVALID-PARAMETERS)
    (asserts! (> current-pain-cost u0) ERR-INVALID-PARAMETERS)
    
    (map-set refactor-items
      { refactor-id: refactor-id }
      {
        debt-reference: debt-ref,
        refactor-cost: refactor-cost,
        current-pain-cost: current-pain-cost,
        blast-radius: blast-radius,
        affected-teams: affected-teams,
        submitter: tx-sender,
        created-at: stacks-block-height,
        is-completed: false
      }
    )
    
    (var-set refactor-counter refactor-id)
    (ok refactor-id)
  )
)

(define-public (calculate-refactor-roi (refactor-id uint) (risk-score uint) (strategic-value uint))
  (let
    (
      (refactor-data (unwrap! (map-get? refactor-items { refactor-id: refactor-id }) ERR-REFACTOR-NOT-FOUND))
      (refactor-cost (get refactor-cost refactor-data))
      (pain-cost (get current-pain-cost refactor-data))
      (blast-radius (get blast-radius refactor-data))
      (affected-teams (get affected-teams refactor-data))
      (annual-savings (* pain-cost u12))
      (base-roi (calculate-roi refactor-cost annual-savings))
      (risk-adjusted (calculate-risk-adjusted-roi base-roi risk-score))
      (payback (calculate-payback-period refactor-cost pain-cost))
      (blast-score (calculate-blast-score blast-radius affected-teams))
    )
    (asserts! (<= risk-score MAX-RISK-SCORE) ERR-INVALID-PARAMETERS)
    (asserts! (<= strategic-value u100) ERR-INVALID-PARAMETERS)
    (asserts! (not (get is-completed refactor-data)) ERR-ALREADY-COMPLETED)
    
    ;; Store ROI analysis
    (map-set roi-analysis
      { refactor-id: refactor-id }
      {
        roi-score: base-roi,
        payback-period: payback,
        annual-savings: annual-savings,
        risk-adjusted-roi: risk-adjusted,
        last-calculated: stacks-block-height
      }
    )
    
    ;; Calculate and store priority score
    (let
      (
        (total-score (calculate-weighted-score base-roi blast-score risk-score strategic-value))
        (recommendation (determine-recommendation base-roi payback risk-score))
        (priority (calculate-priority-level total-score))
      )
      (map-set priority-scores
        { refactor-id: refactor-id }
        {
          total-score: total-score,
          roi-weight: (/ (* base-roi u40) u100),
          blast-weight: (/ (* blast-score u30) u100),
          risk-weight: (/ (* risk-score u20) u100),
          strategic-weight: (/ (* strategic-value u10) u100),
          recommendation: recommendation,
          priority-level: priority
        }
      )
      
      (ok {
        refactor-id: refactor-id,
        roi-score: base-roi,
        risk-adjusted-roi: risk-adjusted,
        payback-months: payback,
        total-score: total-score,
        recommendation: recommendation,
        priority: priority
      })
    )
  )
)

(define-public (mark-refactor-complete (refactor-id uint))
  (let
    (
      (refactor-data (unwrap! (map-get? refactor-items { refactor-id: refactor-id }) ERR-REFACTOR-NOT-FOUND))
      (roi-data (unwrap! (map-get? roi-analysis { refactor-id: refactor-id }) ERR-REFACTOR-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get submitter refactor-data)) ERR-NOT-AUTHORIZED)
    (asserts! (not (get is-completed refactor-data)) ERR-ALREADY-COMPLETED)
    
    (map-set refactor-items
      { refactor-id: refactor-id }
      (merge refactor-data { is-completed: true })
    )
    
    (var-set total-refactors-completed (+ (var-get total-refactors-completed) u1))
    (var-set total-roi-gained (+ (var-get total-roi-gained) (get roi-score roi-data)))
    (ok true)
  )
)

(define-public (update-team-capacity (team-id uint) (available-hours uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (match (map-get? team-capacity { team-id: team-id })
      team-data (map-set team-capacity
        { team-id: team-id }
        (merge team-data { available-hours: available-hours })
      )
      (map-set team-capacity
        { team-id: team-id }
        {
          available-hours: available-hours,
          allocated-hours: u0,
          completed-refactors: u0
        }
      )
    )
    (ok true)
  )
)

;; Read-only Functions

(define-read-only (get-refactor-item (refactor-id uint))
  (ok (map-get? refactor-items { refactor-id: refactor-id }))
)

(define-read-only (get-roi-analysis (refactor-id uint))
  (ok (map-get? roi-analysis { refactor-id: refactor-id }))
)

(define-read-only (get-priority-score (refactor-id uint))
  (ok (map-get? priority-scores { refactor-id: refactor-id }))
)

(define-read-only (get-team-capacity (team-id uint))
  (ok (map-get? team-capacity { team-id: team-id }))
)

(define-read-only (get-total-refactors)
  (ok (var-get refactor-counter))
)

(define-read-only (get-completed-refactors)
  (ok (var-get total-refactors-completed))
)

(define-read-only (get-total-roi-gained)
  (ok (var-get total-roi-gained))
)

(define-read-only (compare-refactors (refactor-id-a uint) (refactor-id-b uint))
  (let
    (
      (score-a (unwrap! (map-get? priority-scores { refactor-id: refactor-id-a }) ERR-REFACTOR-NOT-FOUND))
      (score-b (unwrap! (map-get? priority-scores { refactor-id: refactor-id-b }) ERR-REFACTOR-NOT-FOUND))
    )
    (ok {
      higher-priority: (if (> (get total-score score-a) (get total-score score-b)) refactor-id-a refactor-id-b),
      score-difference: (if (> (get total-score score-a) (get total-score score-b))
        (- (get total-score score-a) (get total-score score-b))
        (- (get total-score score-b) (get total-score score-a))
      )
    })
  )
)

(define-read-only (get-contract-owner)
  (ok CONTRACT-OWNER)
)

;; title: paydown-ROI-ranker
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

