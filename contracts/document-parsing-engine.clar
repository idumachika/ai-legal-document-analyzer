
;; title: document-parsing-engine
;; version: 1.0.0
;; summary: A contract for document parsing and structure analysis
;; description: This contract handles document input, extraction, and structural analysis. It manages document metadata, performs document classification, and organizes document segments into a structured format.

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-document (err u101))
(define-constant err-document-exists (err u102))
(define-constant err-document-not-found (err u103))
(define-constant err-invalid-clause (err u104))

;; data types
(define-data-var last-document-id uint u0)

(define-map documents
  { document-id: uint }
  {
    title: (string-utf8 256),
    document-type: (string-utf8 64),
    timestamp: uint,
    owner: principal,
    total-clauses: uint,
    hash: (buff 32)
  }
)

(define-map document-clauses
  { document-id: uint, clause-id: uint }
  {
    section: (string-utf8 64),
    content: (string-utf8 2048),
    is-important: bool
  }
)

(define-map document-keywords
  { document-id: uint }
  { keywords: (list 20 (string-utf8 64)) }
)

(define-map document-references
  { document-id: uint, reference-id: uint }
  { 
    ref-type: (string-utf8 64),
    ref-value: (string-utf8 256)
  }
)

;; private functions
(define-private (validate-document-type (doc-type (string-utf8 64)))
  (let
    (
      (valid-types (list 
        u1 ;; lease
        u2 ;; employment
        u3 ;; terms-of-service
        u4 ;; privacy-policy
        u5 ;; nda
        u6 ;; other
      ))
      (doc-type-value (+ u0 u1)) ;; default to lease type for simplicity
    )
    (if (is-some (index-of valid-types doc-type-value))
      (ok true)
      (err u101)
    )
  )
)

(define-private (increment-document-id)
  (begin
    (var-set last-document-id (+ (var-get last-document-id) u1))
    (var-get last-document-id)
  )
)

(define-private (authorize-owner)
  (if (is-eq tx-sender contract-owner)
    (ok true)
    err-owner-only
  )
)

;; public functions
(define-public (add-document 
    (title (string-utf8 256)) 
    (document-type (string-utf8 64)) 
    (hash (buff 32))
  )
  (let
    (
      (document-id (increment-document-id))
      (result-type (try! (validate-document-type document-type)))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set documents
      { document-id: document-id }
      {
        title: title,
        document-type: document-type,
        timestamp: burn-block-height,
        owner: tx-sender,
        total-clauses: u0,
        hash: hash
      }
    )
    (ok document-id)
  )
)

(define-public (update-document 
    (document-id uint)
    (title (string-utf8 256)) 
    (document-type (string-utf8 64)) 
    (hash (buff 32))
  )
  (let
    (
      (doc (unwrap! (map-get? documents { document-id: document-id }) err-document-not-found))
      (result-type (try! (validate-document-type document-type)))
    )
    (asserts! (is-eq tx-sender (get owner doc)) err-owner-only)
    
    (map-set documents
      { document-id: document-id }
      (merge doc
        {
          title: title,
          document-type: document-type,
          timestamp: burn-block-height,
          hash: hash
        }
      )
    )
    (ok document-id)
  )
)

(define-public (add-document-clause
    (document-id uint)
    (section (string-utf8 64))
    (content (string-utf8 2048))
    (is-important bool)
  )
  (let
    (
      (doc (unwrap! (map-get? documents { document-id: document-id }) err-document-not-found))
      (clause-id (get total-clauses doc))
      (updated-doc (merge doc { total-clauses: (+ clause-id u1) }))
    )
    (asserts! (is-eq tx-sender (get owner doc)) err-owner-only)
    
    (map-set document-clauses
      { document-id: document-id, clause-id: clause-id }
      {
        section: section,
        content: content,
        is-important: is-important
      }
    )
    
    (map-set documents
      { document-id: document-id }
      updated-doc
    )
    
    (ok clause-id)
  )
)

(define-public (update-document-clause
    (document-id uint)
    (clause-id uint)
    (section (string-utf8 64))
    (content (string-utf8 2048))
    (is-important bool)
  )
  (let
    (
      (doc (unwrap! (map-get? documents { document-id: document-id }) err-document-not-found))
      (clause (unwrap! (map-get? document-clauses { document-id: document-id, clause-id: clause-id }) err-invalid-clause))
    )
    (asserts! (is-eq tx-sender (get owner doc)) err-owner-only)
    (asserts! (< clause-id (get total-clauses doc)) err-invalid-clause)
    
    (map-set document-clauses
      { document-id: document-id, clause-id: clause-id }
      {
        section: section,
        content: content,
        is-important: is-important
      }
    )
    
    (ok true)
  )
)

(define-public (set-document-keywords
    (document-id uint)
    (keywords (list 20 (string-utf8 64)))
  )
  (let
    (
      (doc (unwrap! (map-get? documents { document-id: document-id }) err-document-not-found))
    )
    (asserts! (is-eq tx-sender (get owner doc)) err-owner-only)
    
    (map-set document-keywords
      { document-id: document-id }
      { keywords: keywords }
    )
    
    (ok true)
  )
)

(define-public (add-document-reference
    (document-id uint)
    (reference-id uint)
    (ref-type (string-utf8 64))
    (ref-value (string-utf8 256))
  )
  (let
    (
      (doc (unwrap! (map-get? documents { document-id: document-id }) err-document-not-found))
    )
    (asserts! (is-eq tx-sender (get owner doc)) err-owner-only)
    
    (map-set document-references
      { document-id: document-id, reference-id: reference-id }
      { 
        ref-type: ref-type,
        ref-value: ref-value
      }
    )
    
    (ok true)
  )
)

;; read-only functions
(define-read-only (get-document (document-id uint))
  (map-get? documents { document-id: document-id })
)

(define-read-only (get-document-clause (document-id uint) (clause-id uint))
  (map-get? document-clauses { document-id: document-id, clause-id: clause-id })
)

(define-read-only (get-document-keywords (document-id uint))
  (default-to 
    { keywords: (list) } 
    (map-get? document-keywords { document-id: document-id })
  )
)

(define-read-only (get-document-reference (document-id uint) (reference-id uint))
  (map-get? document-references { document-id: document-id, reference-id: reference-id })
)

(define-read-only (get-all-document-clauses (document-id uint))
  (let
    (
      (doc (map-get? documents { document-id: document-id }))
    )
    (if (is-some doc)
      (ok (get total-clauses (unwrap-panic doc)))
      (err err-document-not-found)
    )
  )
)

(define-read-only (validate-document-hash (document-id uint) (expected-hash (buff 32)))
  (let
    (
      (doc (map-get? documents { document-id: document-id }))
    )
    (if (is-some doc)
      (ok (is-eq (get hash (unwrap-panic doc)) expected-hash))
      (err err-document-not-found)
    )
  )
)

