;; Legal Contract Compliance Checker
;; Validates contracts against regulatory requirements and legal frameworks
;; Provides automated compliance scoring and violation detection

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u200))
(define-constant ERR_RULE_NOT_FOUND (err u201))
(define-constant ERR_INVALID_PARAMS (err u202))
(define-constant ERR_CONTRACT_NOT_FOUND (err u203))
(define-constant ERR_JURISDICTION_NOT_SUPPORTED (err u204))
(define-constant ERR_COMPLIANCE_FAILED (err u205))
(define-constant ERR_RULE_EXISTS (err u206))

;; Compliance thresholds
(define-constant MIN_COMPLIANCE_SCORE u70)
(define-constant MAX_VIOLATIONS_ALLOWED u3)
(define-constant CRITICAL_VIOLATION_WEIGHT u25)
(define-constant MAJOR_VIOLATION_WEIGHT u15)
(define-constant MINOR_VIOLATION_WEIGHT u5)

;; Data Variables
(define-data-var rule-counter uint u0)
(define-data-var contract-counter uint u0)
(define-data-var next-rule-id uint u1)
(define-data-var next-contract-id uint u1)

;; Compliance Rules Structure
(define-map compliance-rules
    uint
    {
        rule-name: (string-ascii 100),
        description: (string-ascii 500),
        jurisdiction: (string-ascii 50),
        framework: (string-ascii 50),
        rule-type: (string-ascii 30),
        severity: (string-ascii 20),
        required-clauses: (list 10 (string-ascii 100)),
        prohibited-terms: (list 20 (string-ascii 50)),
        mandatory-disclosures: (list 10 (string-ascii 200)),
        creator: principal,
        created-at: uint,
        is-active: bool,
        violation-penalty: uint
    }
)

;; Contract Compliance Records
(define-map contract-compliance
    uint
    {
        contract-hash: (string-ascii 64),
        template-id: uint,
        jurisdiction: (string-ascii 50),
        compliance-score: uint,
        total-violations: uint,
        critical-violations: uint,
        major-violations: uint,
        minor-violations: uint,
        checked-at: uint,
        checker: principal,
        is-compliant: bool,
        violation-details: (list 50 uint)
    }
)

;; Jurisdiction Frameworks
(define-map jurisdiction-frameworks
    (string-ascii 50)
    {
        full-name: (string-ascii 100),
        framework-version: (string-ascii 20),
        active-rules: (list 100 uint),
        last-updated: uint,
        authority: (string-ascii 100)
    }
)

;; Violation Records
(define-map violations
    uint
    {
        contract-id: uint,
        rule-id: uint,
        violation-type: (string-ascii 50),
        severity: (string-ascii 20),
        description: (string-ascii 300),
        detected-at: uint,
        resolved: bool,
        resolution-notes: (string-ascii 500)
    }
)

;; Compliance Audit Trail
(define-map audit-trail
    uint
    {
        contract-id: uint,
        action: (string-ascii 50),
        performed-by: principal,
        timestamp: uint,
        details: (string-ascii 200),
        compliance-change: int
    }
)

;; Public Functions

;; Create new compliance rule
(define-public (create-compliance-rule
    (rule-name (string-ascii 100))
    (description (string-ascii 500))
    (jurisdiction (string-ascii 50))
    (framework (string-ascii 50))
    (rule-type (string-ascii 30))
    (severity (string-ascii 20))
    (required-clauses (list 10 (string-ascii 100)))
    (prohibited-terms (list 20 (string-ascii 50)))
    (mandatory-disclosures (list 10 (string-ascii 200)))
    (violation-penalty uint)
)
    (let (
        (rule-id (var-get next-rule-id))
        (current-time (get-block-info? time (- block-height u1)))
    )
        (asserts! (> (len rule-name) u0) ERR_INVALID_PARAMS)
        (asserts! (> (len description) u0) ERR_INVALID_PARAMS)
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
        
        (map-set compliance-rules rule-id {
            rule-name: rule-name,
            description: description,
            jurisdiction: jurisdiction,
            framework: framework,
            rule-type: rule-type,
            severity: severity,
            required-clauses: required-clauses,
            prohibited-terms: prohibited-terms,
            mandatory-disclosures: mandatory-disclosures,
            creator: tx-sender,
            created-at: (default-to u0 current-time),
            is-active: true,
            violation-penalty: violation-penalty
        })
        
        (var-set next-rule-id (+ rule-id u1))
        (var-set rule-counter (+ (var-get rule-counter) u1))
        (ok rule-id)
    )
)

;; Register jurisdiction framework
(define-public (register-jurisdiction
    (jurisdiction (string-ascii 50))
    (full-name (string-ascii 100))
    (framework-version (string-ascii 20))
    (active-rules (list 100 uint))
    (authority (string-ascii 100))
)
    (let (
        (current-time (get-block-info? time (- block-height u1)))
    )
        (asserts! (> (len jurisdiction) u0) ERR_INVALID_PARAMS)
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
        
        (map-set jurisdiction-frameworks jurisdiction {
            full-name: full-name,
            framework-version: framework-version,
            active-rules: active-rules,
            last-updated: (default-to u0 current-time),
            authority: authority
        })
        
        (ok true)
    )
)

;; Perform comprehensive compliance check
(define-public (check-contract-compliance
    (contract-hash (string-ascii 64))
    (template-id uint)
    (jurisdiction (string-ascii 50))
    (contract-content (string-ascii 5000))
)
    (let (
        (contract-id (var-get next-contract-id))
        (current-time (get-block-info? time (- block-height u1)))
        (framework (unwrap! (map-get? jurisdiction-frameworks jurisdiction) ERR_JURISDICTION_NOT_SUPPORTED))
        (active-rules (get active-rules framework))
        ;; Simplified compliance checking logic
        (compliance-result (calculate-compliance-score contract-content active-rules))
    )
        (asserts! (> (len contract-hash) u0) ERR_INVALID_PARAMS)
        
        (map-set contract-compliance contract-id {
            contract-hash: contract-hash,
            template-id: template-id,
            jurisdiction: jurisdiction,
            compliance-score: (get score compliance-result),
            total-violations: (get violations compliance-result),
            critical-violations: (get critical compliance-result),
            major-violations: (get major compliance-result),
            minor-violations: (get minor compliance-result),
            checked-at: (default-to u0 current-time),
            checker: tx-sender,
            is-compliant: (>= (get score compliance-result) MIN_COMPLIANCE_SCORE),
            violation-details: (get violation-ids compliance-result)
        })
        
        ;; Record audit trail
        (map-set audit-trail contract-id {
            contract-id: contract-id,
            action: "compliance-check",
            performed-by: tx-sender,
            timestamp: (default-to u0 current-time),
            details: "Initial compliance assessment",
            compliance-change: (to-int (get score compliance-result))
        })
        
        (var-set next-contract-id (+ contract-id u1))
        (var-set contract-counter (+ (var-get contract-counter) u1))
        (ok contract-id)
    )
)

;; Record violation
(define-public (record-violation
    (contract-id uint)
    (rule-id uint)
    (violation-type (string-ascii 50))
    (severity (string-ascii 20))
    (description (string-ascii 300))
)
    (let (
        (current-time (get-block-info? time (- block-height u1)))
        (compliance-record (unwrap! (map-get? contract-compliance contract-id) ERR_CONTRACT_NOT_FOUND))
    )
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
        
        (map-set violations contract-id {
            contract-id: contract-id,
            rule-id: rule-id,
            violation-type: violation-type,
            severity: severity,
            description: description,
            detected-at: (default-to u0 current-time),
            resolved: false,
            resolution-notes: ""
        })
        
        ;; Update compliance record
        (map-set contract-compliance contract-id (merge compliance-record {
            total-violations: (+ (get total-violations compliance-record) u1),
            is-compliant: false
        }))
        
        (ok true)
    )
)

;; Resolve violation
(define-public (resolve-violation
    (contract-id uint)
    (resolution-notes (string-ascii 500))
)
    (let (
        (violation (unwrap! (map-get? violations contract-id) ERR_CONTRACT_NOT_FOUND))
    )
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
        (asserts! (not (get resolved violation)) ERR_INVALID_PARAMS)
        
        (map-set violations contract-id (merge violation {
            resolved: true,
            resolution-notes: resolution-notes
        }))
        
        (ok true)
    )
)

;; Update rule status
(define-public (update-rule-status (rule-id uint) (is-active bool))
    (let (
        (rule (unwrap! (map-get? compliance-rules rule-id) ERR_RULE_NOT_FOUND))
    )
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
        
        (map-set compliance-rules rule-id (merge rule { is-active: is-active }))
        (ok true)
    )
)

;; Read-Only Functions

;; Get compliance rule
(define-read-only (get-compliance-rule (rule-id uint))
    (map-get? compliance-rules rule-id)
)

;; Get contract compliance record
(define-read-only (get-contract-compliance (contract-id uint))
    (map-get? contract-compliance contract-id)
)

;; Get jurisdiction framework
(define-read-only (get-jurisdiction-framework (jurisdiction (string-ascii 50)))
    (map-get? jurisdiction-frameworks jurisdiction)
)

;; Get violation details
(define-read-only (get-violation (contract-id uint))
    (map-get? violations contract-id)
)

;; Get audit trail
(define-read-only (get-audit-trail (contract-id uint))
    (map-get? audit-trail contract-id)
)

;; Check if contract is compliant
(define-read-only (is-contract-compliant (contract-id uint))
    (match (map-get? contract-compliance contract-id)
        compliance (get is-compliant compliance)
        false
    )
)

;; Get compliance score
(define-read-only (get-compliance-score (contract-id uint))
    (match (map-get? contract-compliance contract-id)
        compliance (some (get compliance-score compliance))
        none
    )
)

;; Get total rule count
(define-read-only (get-rule-count)
    (var-get rule-counter)
)

;; Get total compliance checks performed
(define-read-only (get-contract-count)
    (var-get contract-counter)
)

;; Validate jurisdiction support
(define-read-only (is-jurisdiction-supported (jurisdiction (string-ascii 50)))
    (is-some (map-get? jurisdiction-frameworks jurisdiction))
)

;; Private Functions

;; Calculate compliance score (simplified implementation)
(define-private (calculate-compliance-score 
    (content (string-ascii 5000)) 
    (rule-ids (list 100 uint))
)
    ;; Simplified scoring logic - in practice this would involve complex text analysis
    (let (
        (content-length (len content))
        (rule-count (len rule-ids))
        ;; Base score calculation
        (base-score (if (> content-length u100) u80 u60))
        ;; Violation simulation
        (simulated-violations (if (> rule-count u5) u2 u1))
    )
        {
            score: base-score,
            violations: simulated-violations,
            critical: (if (> simulated-violations u3) u1 u0),
            major: (if (> simulated-violations u1) u1 u0),
            minor: simulated-violations,
            violation-ids: (list u1 u2)
        }
    )
)
