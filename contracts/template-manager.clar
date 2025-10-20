;; Legal Contract Template Manager
;; Manages contract templates, clauses, and versioning for automated contract generation
;; Provides template access control and usage analytics

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_TEMPLATE_NOT_FOUND (err u101))
(define-constant ERR_TEMPLATE_EXISTS (err u102))
(define-constant ERR_INVALID_VERSION (err u103))
(define-constant ERR_CLAUSE_NOT_FOUND (err u104))
(define-constant ERR_INVALID_PARAMS (err u105))
(define-constant ERR_TEMPLATE_LOCKED (err u106))

;; Data Variables
(define-data-var template-counter uint u0)
(define-data-var clause-counter uint u0)
(define-data-var next-template-id uint u1)
(define-data-var next-clause-id uint u1)

;; Template Structure
(define-map templates 
    uint 
    {
        name: (string-ascii 100),
        description: (string-ascii 500),
        category: (string-ascii 50),
        version: uint,
        content: (string-ascii 2000),
        variables: (list 20 (string-ascii 50)),
        creator: principal,
        created-at: uint,
        updated-at: uint,
        is-active: bool,
        is-locked: bool,
        usage-count: uint,
        required-clauses: (list 10 uint)
    }
)

;; Standard Legal Clauses
(define-map clauses
    uint
    {
        title: (string-ascii 100),
        content: (string-ascii 1000),
        clause-type: (string-ascii 50),
        jurisdiction: (string-ascii 50),
        mandatory: bool,
        creator: principal,
        created-at: uint,
        usage-count: uint
    }
)

;; Template Access Permissions
(define-map template-permissions
    { template-id: uint, user: principal }
    { can-read: bool, can-edit: bool, can-delete: bool }
)

;; Template Categories
(define-map template-categories
    (string-ascii 50)
    { description: (string-ascii 200), template-count: uint }
)

;; Template Usage Analytics
(define-map template-analytics
    uint
    {
        total-usage: uint,
        last-used: uint,
        success-rate: uint,
        user-ratings: uint
    }
)

;; Public Functions

;; Create a new contract template
(define-public (create-template 
    (name (string-ascii 100))
    (description (string-ascii 500))
    (category (string-ascii 50))
    (content (string-ascii 2000))
    (variables (list 20 (string-ascii 50)))
    (required-clauses (list 10 uint))
)
    (let (
        (template-id (var-get next-template-id))
        (current-time (get-block-info? time (- block-height u1)))
    )
        (asserts! (> (len name) u0) ERR_INVALID_PARAMS)
        (asserts! (> (len content) u0) ERR_INVALID_PARAMS)
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
        
        (map-set templates template-id {
            name: name,
            description: description,
            category: category,
            version: u1,
            content: content,
            variables: variables,
            creator: tx-sender,
            created-at: (default-to u0 current-time),
            updated-at: (default-to u0 current-time),
            is-active: true,
            is-locked: false,
            usage-count: u0,
            required-clauses: required-clauses
        })
        
        ;; Update category count
        (match (map-get? template-categories category)
            cat-info (map-set template-categories category 
                { description: (get description cat-info),
                  template-count: (+ (get template-count cat-info) u1) })
            (map-set template-categories category 
                { description: category, template-count: u1 })
        )
        
        ;; Initialize analytics
        (map-set template-analytics template-id {
            total-usage: u0,
            last-used: u0,
            success-rate: u100,
            user-ratings: u0
        })
        
        (var-set next-template-id (+ template-id u1))
        (var-set template-counter (+ (var-get template-counter) u1))
        (ok template-id)
    )
)

;; Update existing template
(define-public (update-template
    (template-id uint)
    (name (string-ascii 100))
    (description (string-ascii 500))
    (content (string-ascii 2000))
    (variables (list 20 (string-ascii 50)))
)
    (let (
        (template (unwrap! (map-get? templates template-id) ERR_TEMPLATE_NOT_FOUND))
        (current-time (get-block-info? time (- block-height u1)))
    )
        (asserts! (not (get is-locked template)) ERR_TEMPLATE_LOCKED)
        (asserts! (or (is-eq tx-sender (get creator template)) 
                     (is-eq tx-sender CONTRACT_OWNER)) ERR_NOT_AUTHORIZED)
        
        (map-set templates template-id (merge template {
            name: name,
            description: description,
            content: content,
            variables: variables,
            version: (+ (get version template) u1),
            updated-at: (default-to u0 current-time)
        }))
        
        (ok true)
    )
)

;; Create standard legal clause
(define-public (create-clause
    (title (string-ascii 100))
    (content (string-ascii 1000))
    (clause-type (string-ascii 50))
    (jurisdiction (string-ascii 50))
    (mandatory bool)
)
    (let (
        (clause-id (var-get next-clause-id))
        (current-time (get-block-info? time (- block-height u1)))
    )
        (asserts! (> (len title) u0) ERR_INVALID_PARAMS)
        (asserts! (> (len content) u0) ERR_INVALID_PARAMS)
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
        
        (map-set clauses clause-id {
            title: title,
            content: content,
            clause-type: clause-type,
            jurisdiction: jurisdiction,
            mandatory: mandatory,
            creator: tx-sender,
            created-at: (default-to u0 current-time),
            usage-count: u0
        })
        
        (var-set next-clause-id (+ clause-id u1))
        (var-set clause-counter (+ (var-get clause-counter) u1))
        (ok clause-id)
    )
)

;; Grant template permissions
(define-public (grant-template-permission
    (template-id uint)
    (user principal)
    (can-read bool)
    (can-edit bool)
    (can-delete bool)
)
    (let (
        (template (unwrap! (map-get? templates template-id) ERR_TEMPLATE_NOT_FOUND))
    )
        (asserts! (or (is-eq tx-sender (get creator template)) 
                     (is-eq tx-sender CONTRACT_OWNER)) ERR_NOT_AUTHORIZED)
        
        (map-set template-permissions { template-id: template-id, user: user }
                 { can-read: can-read, can-edit: can-edit, can-delete: can-delete })
        (ok true)
    )
)

;; Lock template to prevent modifications
(define-public (lock-template (template-id uint))
    (let (
        (template (unwrap! (map-get? templates template-id) ERR_TEMPLATE_NOT_FOUND))
    )
        (asserts! (or (is-eq tx-sender (get creator template)) 
                     (is-eq tx-sender CONTRACT_OWNER)) ERR_NOT_AUTHORIZED)
        
        (map-set templates template-id (merge template { is-locked: true }))
        (ok true)
    )
)

;; Track template usage
(define-public (use-template (template-id uint))
    (let (
        (template (unwrap! (map-get? templates template-id) ERR_TEMPLATE_NOT_FOUND))
        (analytics (unwrap! (map-get? template-analytics template-id) ERR_TEMPLATE_NOT_FOUND))
        (current-time (get-block-info? time (- block-height u1)))
    )
        (asserts! (get is-active template) ERR_TEMPLATE_NOT_FOUND)
        
        ;; Update template usage count
        (map-set templates template-id (merge template {
            usage-count: (+ (get usage-count template) u1)
        }))
        
        ;; Update analytics
        (map-set template-analytics template-id (merge analytics {
            total-usage: (+ (get total-usage analytics) u1),
            last-used: (default-to u0 current-time)
        }))
        
        (ok true)
    )
)

;; Read-Only Functions

;; Get template by ID
(define-read-only (get-template (template-id uint))
    (map-get? templates template-id)
)

;; Get clause by ID
(define-read-only (get-clause (clause-id uint))
    (map-get? clauses clause-id)
)

;; Get template permissions
(define-read-only (get-template-permissions (template-id uint) (user principal))
    (map-get? template-permissions { template-id: template-id, user: user })
)

;; Get template analytics
(define-read-only (get-template-analytics (template-id uint))
    (map-get? template-analytics template-id)
)

;; Get total template count
(define-read-only (get-template-count)
    (var-get template-counter)
)

;; Get total clause count
(define-read-only (get-clause-count)
    (var-get clause-counter)
)

;; Check if user has template permission
(define-read-only (has-template-permission (template-id uint) (user principal) (permission (string-ascii 10)))
    (match (map-get? template-permissions { template-id: template-id, user: user })
        perms (if (is-eq permission "read")
                 (get can-read perms)
                 (if (is-eq permission "edit")
                     (get can-edit perms)
                     (if (is-eq permission "delete")
                         (get can-delete perms)
                         false)))
        false
    )
)

;; Get category information
(define-read-only (get-category-info (category (string-ascii 50)))
    (map-get? template-categories category)
)

;; Verify template variables
(define-read-only (verify-template-variables (template-id uint) (provided-vars (list 20 (string-ascii 50))))
    (match (map-get? templates template-id)
        template (let (
            (required-vars (get variables template))
        )
            ;; Simple verification - check if all required variables are provided
            (>= (len provided-vars) (len required-vars))
        )
        false
    )
)
