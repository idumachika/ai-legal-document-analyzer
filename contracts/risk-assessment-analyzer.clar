
;; title: risk-assessment-analyzer
;; version: 1.0.0
;; summary: A contract for risk assessment and analysis of legal documents
;; description: This contract analyzes document content for potential risks, generates plain-language summaries, identifies unusual provisions, and suggests alternative language for negotiation.

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-invalid-risk-level (err u201))
(define-constant err-assessment-not-found (err u202))
(define-constant err-unauthorized (err u203))
(define-constant err-invalid-document (err u204))
(define-constant err-clause-not-found (err u205))

;; data types and vars
(define-data-var last-assessment-id uint u0)

;; Risk level enum: 0 = low, 1 = medium, 2 = high, 3 = critical

;; Maps
(define-map risk-assessments
  { assessment-id: uint }
  {
    document-id: uint,
    assessor: principal,
    timestamp: uint,
    overall-risk: uint,
    clause-count: uint,
    summary: (string-utf8 1024)
  }
)

(define-map clause-risks
  { assessment-id: uint, clause-id: uint }
  {
    risk-level: uint,
    risk-explanation: (string-utf8 1024),
    plain-language-summary: (string-utf8 1024),
    suggested-alternatives: (string-utf8 1024)
  }
)

(define-map industry-standards
  { document-type: (string-utf8 64), clause-type: (string-utf8 64) }
  { 
    standard-description: (string-utf8 1024),
    ideal-wording: (string-utf8 1024),
    max-recommended-risk: uint
  }
)

(define-map document-permissions
  { document-id: uint, user: principal }
  { can-view: bool, can-analyze: bool }
)

(define-map risk-benchmarks 
  { document-type: (string-utf8 64) }
  {
    low-threshold: uint, 
    medium-threshold: uint,
    high-threshold: uint,
    critical-threshold: uint
  }
)

;; Private Functions
(define-private (increment-assessment-id)
  (begin
    (var-set last-assessment-id (+ (var-get last-assessment-id) u1))
    (var-get last-assessment-id)
  )
)

(define-private (validate-risk-level (risk-level uint))
  (if (<= risk-level u3)
    (ok risk-level)
    (err u201)
  )
)

(define-private (calculate-weighted-risk (risk-levels (list 100 uint)) (weights (list 100 uint)))
  (let
    (
      (risk-sum u0)
      (weight-sum u0)
    )
    ;; Simplified calculation for now
    (if (> (len weights) u0)
      (/ u100 (len weights))
      u0
    )
  )
)

(define-private (check-document-permission (document-id uint) (user principal))
  (let
    (
      (permission (default-to { can-view: false, can-analyze: false } (map-get? document-permissions { document-id: document-id, user: user })))
    )
    (get can-analyze permission)
  )
)

;; Public Functions
(define-public (create-risk-assessment 
    (document-id uint)
    (overall-risk uint)
    (summary (string-utf8 1024))
  )
  (let
    (
      (assessment-id (increment-assessment-id))
      (validated-risk (try! (validate-risk-level overall-risk)))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (check-document-permission document-id tx-sender)) err-unauthorized)
    
    (map-set risk-assessments
      { assessment-id: assessment-id }
      {
        document-id: document-id,
        assessor: tx-sender,
        timestamp: burn-block-height,
        overall-risk: validated-risk,
        clause-count: u0,
        summary: summary
      }
    )
    
    (ok assessment-id)
  )
)

(define-public (add-clause-risk
    (assessment-id uint)
    (clause-id uint)
    (risk-level uint)
    (risk-explanation (string-utf8 1024))
    (plain-language-summary (string-utf8 1024))
    (suggested-alternatives (string-utf8 1024))
  )
  (let
    (
      (assessment (unwrap! (map-get? risk-assessments { assessment-id: assessment-id }) err-assessment-not-found))
      (validated-risk (try! (validate-risk-level risk-level)))
      (updated-count (+ (get clause-count assessment) u1))
    )
    (asserts! (is-eq tx-sender (get assessor assessment)) err-unauthorized)
    
    ;; Update the clause risk
    (map-set clause-risks
      { assessment-id: assessment-id, clause-id: clause-id }
      {
        risk-level: validated-risk,
        risk-explanation: risk-explanation,
        plain-language-summary: plain-language-summary,
        suggested-alternatives: suggested-alternatives
      }
    )
    
    ;; Update the assessment with new clause count
    (map-set risk-assessments
      { assessment-id: assessment-id }
      (merge assessment { clause-count: updated-count })
    )
    
    (ok true)
  )
)

(define-public (update-risk-assessment
    (assessment-id uint)
    (overall-risk uint)
    (summary (string-utf8 1024))
  )
  (let
    (
      (assessment (unwrap! (map-get? risk-assessments { assessment-id: assessment-id }) err-assessment-not-found))
      (validated-risk (try! (validate-risk-level overall-risk)))
    )
    (asserts! (is-eq tx-sender (get assessor assessment)) err-unauthorized)
    
    (map-set risk-assessments
      { assessment-id: assessment-id }
      (merge assessment {
        overall-risk: validated-risk,
        timestamp: burn-block-height,
        summary: summary
      })
    )
    
    (ok true)
  )
)

(define-public (set-industry-standard
    (document-type (string-utf8 64))
    (clause-type (string-utf8 64))
    (standard-description (string-utf8 1024))
    (ideal-wording (string-utf8 1024))
    (max-recommended-risk uint)
  )
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (try! (validate-risk-level max-recommended-risk))
    
    (map-set industry-standards
      { document-type: document-type, clause-type: clause-type }
      { 
        standard-description: standard-description,
        ideal-wording: ideal-wording,
        max-recommended-risk: max-recommended-risk 
      }
    )
    
    (ok true)
  )
)

(define-public (set-document-permission
    (document-id uint)
    (user principal)
    (can-view bool)
    (can-analyze bool)
  )
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set document-permissions
      { document-id: document-id, user: user }
      { can-view: can-view, can-analyze: can-analyze }
    )
    
    (ok true)
  )
)

(define-public (set-risk-benchmark 
    (document-type (string-utf8 64))
    (low-threshold uint)
    (medium-threshold uint)
    (high-threshold uint)
    (critical-threshold uint)
  )
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set risk-benchmarks 
      { document-type: document-type }
      {
        low-threshold: low-threshold, 
        medium-threshold: medium-threshold,
        high-threshold: high-threshold,
        critical-threshold: critical-threshold
      }
    )
    
    (ok true)
  )
)

;; Read-Only Functions
(define-read-only (get-risk-assessment (assessment-id uint))
  (map-get? risk-assessments { assessment-id: assessment-id })
)

(define-read-only (get-clause-risk (assessment-id uint) (clause-id uint))
  (map-get? clause-risks { assessment-id: assessment-id, clause-id: clause-id })
)

(define-read-only (get-industry-standard (document-type (string-utf8 64)) (clause-type (string-utf8 64)))
  (map-get? industry-standards { document-type: document-type, clause-type: clause-type })
)

(define-read-only (get-document-permission (document-id uint) (user principal))
  (default-to 
    { can-view: false, can-analyze: false } 
    (map-get? document-permissions { document-id: document-id, user: user })
  )
)

(define-read-only (get-risk-benchmark (document-type (string-utf8 64)))
  (default-to 
    { 
      low-threshold: u25, 
      medium-threshold: u50,
      high-threshold: u75,
      critical-threshold: u90
    }
    (map-get? risk-benchmarks { document-type: document-type })
  )
)

(define-read-only (classify-risk-level (document-type (string-utf8 64)) (risk-score uint))
  (let
    (
      (benchmark (get-risk-benchmark document-type))
    )
    (if (< risk-score (get low-threshold benchmark))
      u0 ;; Low risk
      (if (< risk-score (get medium-threshold benchmark))
        u1 ;; Medium risk
        (if (< risk-score (get high-threshold benchmark))
          u2 ;; High risk
          u3 ;; Critical risk
        )
      )
    )
  )
)

(define-read-only (compare-with-standard 
    (document-type (string-utf8 64)) 
    (clause-type (string-utf8 64)) 
    (risk-level uint)
  )
  (let
    (
      (standard (map-get? industry-standards 
        { document-type: document-type, clause-type: clause-type }
      ))
    )
    (if (is-some standard)
      (let
        (
          (unwrapped (unwrap-panic standard))
          (max-risk (get max-recommended-risk unwrapped))
        )
        (> risk-level max-risk)
      )
      false
    )
  )
)

(define-read-only (count-high-risk-clauses (assessment-id uint))
  (let
    (
      (assessment (map-get? risk-assessments { assessment-id: assessment-id }))
    )
    (if (is-some assessment)
      (let
        (
          (unwrapped (unwrap-panic assessment))
          (count (get clause-count unwrapped))
          (high-count u0)
        )
        (ok high-count)
      )
      (err err-assessment-not-found)
    )
  )
)

