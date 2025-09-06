;; Cryptobotanical Vault Registry Protocol
;; Distributed ledger system for authenticated botanical specimen management
;; Enables immutable scientific record-keeping with decentralized access governance
;; Maintains taxonomic data integrity through blockchain verification mechanisms

;; ===============================
;; SYSTEM STATE VARIABLES
;; ===============================

;; Sequential record counter for unique specimen identification
(define-data-var specimen-sequence-counter uint u0)

;; ===============================
;; IMMUTABLE PROTOCOL CONSTANTS
;; ===============================

;; Administrative authority for protocol governance
(define-constant VAULT_ADMINISTRATOR tx-sender)

;; Error code definitions for exception handling
(define-constant ERR_INVALID_CURATOR_PRIVILEGES (err u705))
(define-constant ERR_UNAUTHORIZED_ACCESS_ATTEMPT (err u700))
(define-constant ERR_SPECIMEN_NOT_FOUND (err u701))
(define-constant ERR_DUPLICATE_RECORD_VIOLATION (err u702))
(define-constant ERR_TAXONOMY_FORMAT_VIOLATION (err u703))
(define-constant ERR_MEASUREMENT_BOUNDARY_EXCEEDED (err u704))

;; ===============================
;; CORE BLOCKCHAIN DATA STRUCTURES
;; ===============================

;; Primary botanical specimen registry with complete metadata
(define-map botanical-specimen-vault
  { specimen-uuid: uint }
  {
    scientific-nomenclature: (string-ascii 80),
    specimen-curator: principal,
    dimensional-measurement: uint,
    registration-block: uint,
    scientific-description: (string-ascii 256),
    molecular-identifiers: (list 8 (string-ascii 40))
  }
)

;; Research collaboration access control matrix
(define-map curatorial-access-permissions
  { specimen-uuid: uint, researcher: principal }
  { view-authorization-granted: bool }
)

;; ===============================
;; INTERNAL VALIDATION MECHANISMS
;; ===============================

;; Verifies specimen record presence in blockchain registry
(define-private (specimen-exists-in-vault (specimen-uuid uint))
  (is-some (map-get? botanical-specimen-vault { specimen-uuid: specimen-uuid }))
)

;; Validates molecular identifier list compliance with scientific standards
(define-private (validate-molecular-identifiers (identifiers (list 8 (string-ascii 40))))
  (and
    (> (len identifiers) u0)
    (<= (len identifiers) u8)
    (is-eq (len (filter validate-single-identifier identifiers)) (len identifiers))
  )
)

;; Confirms user authority as designated specimen curator
(define-private (confirm-curator-authority (specimen-uuid uint) (curator principal))
  (match (map-get? botanical-specimen-vault { specimen-uuid: specimen-uuid })
    specimen-record (is-eq (get specimen-curator specimen-record) curator)
    false
  )
)

;; Extracts dimensional measurement from specimen vault record
(define-private (retrieve-specimen-dimensions (specimen-uuid uint))
  (default-to u0 
    (get dimensional-measurement 
      (map-get? botanical-specimen-vault { specimen-uuid: specimen-uuid })
    )
  )
)

;; Validates individual molecular identifier format compliance
(define-private (validate-single-identifier (identifier (string-ascii 40)))
  (and 
    (> (len identifier) u0)
    (< (len identifier) u41)
  )
)

;; ===============================
;; SPECIMEN REGISTRATION OPERATIONS
;; ===============================

;; Primary specimen registration with comprehensive metadata capture
(define-public (register-botanical-specimen (nomenclature (string-ascii 80)) (measurements uint) (description (string-ascii 256)) (identifiers (list 8 (string-ascii 40))))
  (let
    (
      (specimen-uuid (+ (var-get specimen-sequence-counter) u1))
    )
    ;; Scientific nomenclature validation according to ICBN standards
    (asserts! (> (len nomenclature) u0) ERR_TAXONOMY_FORMAT_VIOLATION)
    (asserts! (< (len nomenclature) u81) ERR_TAXONOMY_FORMAT_VIOLATION)
    ;; Dimensional measurement boundaries enforcement
    (asserts! (> measurements u0) ERR_MEASUREMENT_BOUNDARY_EXCEEDED)
    (asserts! (< measurements u2000000000) ERR_MEASUREMENT_BOUNDARY_EXCEEDED)
    ;; Scientific description format verification
    (asserts! (> (len description) u0) ERR_TAXONOMY_FORMAT_VIOLATION)
    (asserts! (< (len description) u257) ERR_TAXONOMY_FORMAT_VIOLATION)
    ;; Molecular identifier compliance validation
    (asserts! (validate-molecular-identifiers identifiers) ERR_TAXONOMY_FORMAT_VIOLATION)

    ;; Immutable specimen record creation in blockchain vault
    (map-insert botanical-specimen-vault
      { specimen-uuid: specimen-uuid }
      {
        scientific-nomenclature: nomenclature,
        specimen-curator: tx-sender,
        dimensional-measurement: measurements,
        registration-block: block-height,
        scientific-description: description,
        molecular-identifiers: identifiers
      }
    )

    ;; Initial curator access privileges establishment
    (map-insert curatorial-access-permissions
      { specimen-uuid: specimen-uuid, researcher: tx-sender }
      { view-authorization-granted: true }
    )

    ;; Sequential counter advancement for unique identification
    (var-set specimen-sequence-counter specimen-uuid)
    (ok specimen-uuid)
  )
)

;; Alternative registration pathway with identical core functionality
(define-public (submit-specimen-documentation (nomenclature (string-ascii 80)) (measurements uint) (description (string-ascii 256)) (identifiers (list 8 (string-ascii 40))))
  (let
    (
      (specimen-uuid (+ (var-get specimen-sequence-counter) u1))
    )
    ;; Taxonomic nomenclature compliance verification
    (asserts! (> (len nomenclature) u0) ERR_TAXONOMY_FORMAT_VIOLATION)
    (asserts! (< (len nomenclature) u81) ERR_TAXONOMY_FORMAT_VIOLATION)
    ;; Morphometric data validation within acceptable parameters
    (asserts! (> measurements u0) ERR_MEASUREMENT_BOUNDARY_EXCEEDED)
    (asserts! (< measurements u2000000000) ERR_MEASUREMENT_BOUNDARY_EXCEEDED)
    ;; Descriptive annotation length enforcement
    (asserts! (> (len description) u0) ERR_TAXONOMY_FORMAT_VIOLATION)
    (asserts! (< (len description) u257) ERR_TAXONOMY_FORMAT_VIOLATION)
    ;; Molecular marker validation against scientific protocols
    (asserts! (validate-molecular-identifiers identifiers) ERR_TAXONOMY_FORMAT_VIOLATION)

    ;; Permanent blockchain ledger entry creation
    (map-insert botanical-specimen-vault
      { specimen-uuid: specimen-uuid }
      {
        scientific-nomenclature: nomenclature,
        specimen-curator: tx-sender,
        dimensional-measurement: measurements,
        registration-block: block-height,
        scientific-description: description,
        molecular-identifiers: identifiers
      }
    )

    ;; Curatorial access initialization for specimen owner
    (map-insert curatorial-access-permissions
      { specimen-uuid: specimen-uuid, researcher: tx-sender }
      { view-authorization-granted: true }
    )

    ;; Sequence counter increment for next registration
    (var-set specimen-sequence-counter specimen-uuid)
    (ok specimen-uuid)
  )
)

;; ===============================
;; SPECIMEN DATA MODIFICATION FUNCTIONS
;; ===============================

;; Curator-authorized specimen record modification with validation
(define-public (modify-specimen-record (specimen-uuid uint) (updated-nomenclature (string-ascii 80)) (updated-measurements uint) (updated-description (string-ascii 256)) (updated-identifiers (list 8 (string-ascii 40))))
  (let
    (
      (specimen-record (unwrap! (map-get? botanical-specimen-vault { specimen-uuid: specimen-uuid }) ERR_SPECIMEN_NOT_FOUND))
    )
    ;; Record existence and curator authority verification
    (asserts! (specimen-exists-in-vault specimen-uuid) ERR_SPECIMEN_NOT_FOUND)
    (asserts! (is-eq (get specimen-curator specimen-record) tx-sender) ERR_INVALID_CURATOR_PRIVILEGES)

    ;; Updated nomenclature validation against scientific standards
    (asserts! (> (len updated-nomenclature) u0) ERR_TAXONOMY_FORMAT_VIOLATION)
    (asserts! (< (len updated-nomenclature) u81) ERR_TAXONOMY_FORMAT_VIOLATION)
    ;; Measurement parameter boundary enforcement
    (asserts! (> updated-measurements u0) ERR_MEASUREMENT_BOUNDARY_EXCEEDED)
    (asserts! (< updated-measurements u2000000000) ERR_MEASUREMENT_BOUNDARY_EXCEEDED)
    ;; Description format compliance verification
    (asserts! (> (len updated-description) u0) ERR_TAXONOMY_FORMAT_VIOLATION)
    (asserts! (< (len updated-description) u257) ERR_TAXONOMY_FORMAT_VIOLATION)
    ;; Molecular identifier update validation
    (asserts! (validate-molecular-identifiers updated-identifiers) ERR_TAXONOMY_FORMAT_VIOLATION)

    ;; Specimen record update with revised scientific data
    (map-set botanical-specimen-vault
      { specimen-uuid: specimen-uuid }
      (merge specimen-record { 
        scientific-nomenclature: updated-nomenclature, 
        dimensional-measurement: updated-measurements, 
        scientific-description: updated-description, 
        molecular-identifiers: updated-identifiers 
      })
    )
    (ok true)
  )
)

;; Authorized specimen removal from blockchain vault
(define-public (remove-specimen-from-vault (specimen-uuid uint))
  (let
    (
      (specimen-record (unwrap! (map-get? botanical-specimen-vault { specimen-uuid: specimen-uuid }) ERR_SPECIMEN_NOT_FOUND))
    )
    ;; Record existence and removal authority validation
    (asserts! (specimen-exists-in-vault specimen-uuid) ERR_SPECIMEN_NOT_FOUND)
    (asserts! (is-eq (get specimen-curator specimen-record) tx-sender) ERR_INVALID_CURATOR_PRIVILEGES)

    ;; Irreversible specimen record deletion from vault
    (map-delete botanical-specimen-vault { specimen-uuid: specimen-uuid })
    (ok true)
  )
)

;; ===============================
;; DATA RETRIEVAL AND VISUALIZATION
;; ===============================

;; Comprehensive specimen data visualization for research interface
(define-public (generate-specimen-visualization (specimen-uuid uint))
  (let
    (
      (specimen-record (unwrap! (map-get? botanical-specimen-vault { specimen-uuid: specimen-uuid }) ERR_SPECIMEN_NOT_FOUND))
    )
    ;; Complete specimen data package for visualization systems
    (ok {
      visualization-header: "Cryptobotanical Specimen Visualization",
      scientific-nomenclature: (get scientific-nomenclature specimen-record),
      specimen-curator: (get specimen-curator specimen-record),
      scientific-description: (get scientific-description specimen-record),
      molecular-identifiers: (get molecular-identifiers specimen-record)
    })
  )
)

;; Optimized specimen data retrieval with minimal computational overhead
(define-public (retrieve-specimen-essentials (specimen-uuid uint))
  (let
    (
      (specimen-record (unwrap! (map-get? botanical-specimen-vault { specimen-uuid: specimen-uuid }) ERR_SPECIMEN_NOT_FOUND))
    )
    ;; Essential specimen data for efficient blockchain queries
    (ok {
      scientific-nomenclature: (get scientific-nomenclature specimen-record),
      specimen-curator: (get specimen-curator specimen-record),
      dimensional-measurement: (get dimensional-measurement specimen-record)
    })
  )
)

;; Complete specimen metadata assembly for research applications
(define-public (assemble-complete-specimen-data (specimen-uuid uint))
  (let
    (
      (specimen-record (unwrap! (map-get? botanical-specimen-vault { specimen-uuid: specimen-uuid }) ERR_SPECIMEN_NOT_FOUND))
    )
    ;; Full specimen dataset compilation for comprehensive analysis
    (ok {
      nomenclature: (get scientific-nomenclature specimen-record),
      curator: (get specimen-curator specimen-record),
      measurements: (get dimensional-measurement specimen-record),
      description: (get scientific-description specimen-record),
      identifiers: (get molecular-identifiers specimen-record)
    })
  )
)

;; Minimal specimen identification for citation purposes
(define-public (retrieve-citation-data (specimen-uuid uint))
  (let
    (
      (specimen-record (unwrap! (map-get? botanical-specimen-vault { specimen-uuid: specimen-uuid }) ERR_SPECIMEN_NOT_FOUND))
    )
    ;; Citation-ready specimen identification with maximum efficiency
    (ok {
      scientific-nomenclature: (get scientific-nomenclature specimen-record),
      specimen-curator: (get specimen-curator specimen-record)
    })
  )
)

;; ===============================
;; SPECIALIZED DATA EXTRACTION UTILITIES
;; ===============================

;; Isolated scientific description extraction from specimen vault
(define-public (extract-scientific-description (specimen-uuid uint))
  (let
    (
      (specimen-record (unwrap! (map-get? botanical-specimen-vault { specimen-uuid: specimen-uuid }) ERR_SPECIMEN_NOT_FOUND))
    )
    (ok (get scientific-description specimen-record))
  )
)

;; Pre-registration parameter validation for specimen submission
(define-public (validate-submission-parameters (nomenclature (string-ascii 80)) (measurements uint) (description (string-ascii 256)) (identifiers (list 8 (string-ascii 40))))
  (begin
    ;; Scientific nomenclature format verification
    (asserts! (> (len nomenclature) u0) ERR_TAXONOMY_FORMAT_VIOLATION)
    (asserts! (< (len nomenclature) u81) ERR_TAXONOMY_FORMAT_VIOLATION)
    ;; Dimensional measurement validation within scientific boundaries
    (asserts! (> measurements u0) ERR_MEASUREMENT_BOUNDARY_EXCEEDED)
    (asserts! (< measurements u2000000000) ERR_MEASUREMENT_BOUNDARY_EXCEEDED)
    ;; Scientific description compliance verification
    (asserts! (> (len description) u0) ERR_TAXONOMY_FORMAT_VIOLATION)
    (asserts! (< (len description) u257) ERR_TAXONOMY_FORMAT_VIOLATION)
    ;; Molecular identifier format validation against standards
    (asserts! (validate-molecular-identifiers identifiers) ERR_TAXONOMY_FORMAT_VIOLATION)
    (ok true)
  )
)

