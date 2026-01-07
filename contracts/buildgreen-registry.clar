;; BuildGreen - Sustainable Infrastructure Registry
;; A decentralized registry for verifying and tracking eco-friendly infrastructure projects

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_ALREADY_EXISTS (err u102))
(define-constant ERR_INVALID_INPUT (err u103))
(define-constant ERR_NOT_AUDITOR (err u104))
(define-constant ERR_AUDITOR_NOT_ACTIVE (err u105))
(define-constant ERR_PROJECT_NOT_ACTIVE (err u106))
(define-constant ERR_ALREADY_VERIFIED (err u107))
(define-constant ERR_INSUFFICIENT_VERIFICATIONS (err u108))

;; Project status types
(define-constant STATUS_PENDING u1)
(define-constant STATUS_ACTIVE u2)
(define-constant STATUS_VERIFIED u3)
(define-constant STATUS_SUSPENDED u4)
(define-constant STATUS_COMPLETED u5)

;; Certification types
(define-constant CERT_LEED u1)
(define-constant CERT_BREEAM u2)
(define-constant CERT_GREEN_STAR u3)
(define-constant CERT_ENERGY_STAR u4)
(define-constant CERT_LIVING_BUILDING u5)

;; Data Variables
(define-data-var project-counter uint u0)
(define-data-var auditor-counter uint u0)
(define-data-var verification-threshold uint u3)
(define-data-var registry-active bool true)

;; Data Maps

;; Projects map - stores all registered infrastructure projects
(define-map projects
  { project-id: uint }
  {
    owner: principal,
    name: (string-ascii 100),
    location: (string-ascii 100),
    project-type: (string-ascii 50),
    description: (string-ascii 500),
    registration-block: uint,
    status: uint,
    carbon-footprint: uint,
    energy-efficiency: uint,
    water-conservation: uint,
    renewable-energy: uint,
    waste-management: uint,
    verification-count: uint,
    total-score: uint,
    last-updated: uint
  }
)

;; Auditors map - stores authorized environmental auditors
(define-map auditors
  { auditor-address: principal }
  {
    auditor-id: uint,
    name: (string-ascii 100),
    specialization: (string-ascii 100),
    registration-block: uint,
    is-active: bool,
    verification-count: uint,
    reputation-score: uint
  }
)

;; Project verifications - tracks which auditors verified which projects
(define-map project-verifications
  { project-id: uint, auditor-address: principal }
  {
    verification-block: uint,
    verification-notes: (string-ascii 500),
    approved: bool
  }
)

;; Certifications map - stores project certifications
(define-map certifications
  { project-id: uint, cert-type: uint }
  {
    issuer: principal,
    issue-block: uint,
    expiration-block: uint,
    cert-hash: (buff 32),
    is-valid: bool
  }
)

;; Project owner mapping
(define-map owner-projects
  { owner: principal, index: uint }
  { project-id: uint }
)

(define-map owner-project-count
  { owner: principal }
  { count: uint }
)

;; Auditor verification history
(define-map auditor-verification-history
  { auditor-address: principal, index: uint }
  { project-id: uint }
)

;; Public administrative functions

;; Initialize registry (only contract owner)
(define-public (initialize-registry (threshold uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set verification-threshold threshold)
    (ok true)
  )
)

;; Register a new auditor
(define-public (register-auditor (auditor principal) (name (string-ascii 100)) (specialization (string-ascii 100)))
  (let
    (
      (current-auditor-count (var-get auditor-counter))
      (new-auditor-id (+ current-auditor-count u1))
    )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (is-none (map-get? auditors { auditor-address: auditor })) ERR_ALREADY_EXISTS)
    
    (map-set auditors
      { auditor-address: auditor }
      {
        auditor-id: new-auditor-id,
        name: name,
        specialization: specialization,
        registration-block: stacks-block-height,
        is-active: true,
        verification-count: u0,
        reputation-score: u100
      }
    )
    
    (var-set auditor-counter new-auditor-id)
    (ok new-auditor-id)
  )
)

;; Update auditor status
(define-public (update-auditor-status (auditor principal) (active bool))
  (let
    (
      (auditor-data (unwrap! (map-get? auditors { auditor-address: auditor }) ERR_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    
    (map-set auditors
      { auditor-address: auditor }
      (merge auditor-data { is-active: active })
    )
    
    (ok true)
  )
)

;; Register a new sustainable infrastructure project
(define-public (register-project
    (name (string-ascii 100))
    (location (string-ascii 100))
    (project-type (string-ascii 50))
    (description (string-ascii 500))
  )
  (let
    (
      (current-project-count (var-get project-counter))
      (new-project-id (+ current-project-count u1))
      (owner-count-data (default-to { count: u0 } (map-get? owner-project-count { owner: tx-sender })))
      (current-owner-count (get count owner-count-data))
    )
    (asserts! (var-get registry-active) ERR_UNAUTHORIZED)
    
    (map-set projects
      { project-id: new-project-id }
      {
        owner: tx-sender,
        name: name,
        location: location,
        project-type: project-type,
        description: description,
        registration-block: stacks-block-height,
        status: STATUS_PENDING,
        carbon-footprint: u0,
        energy-efficiency: u0,
        water-conservation: u0,
        renewable-energy: u0,
        waste-management: u0,
        verification-count: u0,
        total-score: u0,
        last-updated: stacks-block-height
      }
    )
    
    (map-set owner-projects
      { owner: tx-sender, index: current-owner-count }
      { project-id: new-project-id }
    )
    
    (map-set owner-project-count
      { owner: tx-sender }
      { count: (+ current-owner-count u1) }
    )
    
    (var-set project-counter new-project-id)
    (ok new-project-id)
  )
)

;; Update project sustainability metrics
(define-public (update-project-metrics
    (project-id uint)
    (carbon-footprint uint)
    (energy-efficiency uint)
    (water-conservation uint)
    (renewable-energy uint)
    (waste-management uint)
  )
  (let
    (
      (project-data (unwrap! (map-get? projects { project-id: project-id }) ERR_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (get owner project-data)) ERR_UNAUTHORIZED)
    
    (map-set projects
      { project-id: project-id }
      (merge project-data {
        carbon-footprint: carbon-footprint,
        energy-efficiency: energy-efficiency,
        water-conservation: water-conservation,
        renewable-energy: renewable-energy,
        waste-management: waste-management,
        last-updated: stacks-block-height
      })
    )
    
    (ok true)
  )
)

;; Submit auditor verification for a project
(define-public (submit-verification
    (project-id uint)
    (notes (string-ascii 500))
    (approved bool)
  )
  (let
    (
      (project-data (unwrap! (map-get? projects { project-id: project-id }) ERR_NOT_FOUND))
      (auditor-data (unwrap! (map-get? auditors { auditor-address: tx-sender }) ERR_NOT_AUDITOR))
      (existing-verification (map-get? project-verifications { project-id: project-id, auditor-address: tx-sender }))
      (current-verification-count (get verification-count project-data))
      (auditor-verification-count (get verification-count auditor-data))
      (auditor-history-data (default-to { count: u0 } (map-get? owner-project-count { owner: tx-sender })))
    )
    (asserts! (get is-active auditor-data) ERR_AUDITOR_NOT_ACTIVE)
    (asserts! (is-none existing-verification) ERR_ALREADY_VERIFIED)
    (asserts! (not (is-eq (get status project-data) STATUS_SUSPENDED)) ERR_PROJECT_NOT_ACTIVE)
    
    (map-set project-verifications
      { project-id: project-id, auditor-address: tx-sender }
      {
        verification-block: stacks-block-height,
        verification-notes: notes,
        approved: approved
      }
    )
    
    (if approved
      (begin
        (map-set projects
          { project-id: project-id }
          (merge project-data {
            verification-count: (+ current-verification-count u1),
            last-updated: stacks-block-height,
            status: (if (>= (+ current-verification-count u1) (var-get verification-threshold))
                      STATUS_VERIFIED
                      (get status project-data))
          })
        )
        
        (map-set auditors
          { auditor-address: tx-sender }
          (merge auditor-data {
            verification-count: (+ auditor-verification-count u1)
          })
        )
      )
      (map-set projects
        { project-id: project-id }
        (merge project-data { last-updated: stacks-block-height })
      )
    )
    
    (ok true)
  )
)

;; Add certification to a project
(define-public (add-certification
    (project-id uint)
    (cert-type uint)
    (expiration-blocks uint)
    (cert-hash (buff 32))
  )
  (let
    (
      (project-data (unwrap! (map-get? projects { project-id: project-id }) ERR_NOT_FOUND))
      (auditor-data (unwrap! (map-get? auditors { auditor-address: tx-sender }) ERR_NOT_AUDITOR))
    )
    (asserts! (get is-active auditor-data) ERR_AUDITOR_NOT_ACTIVE)
    (asserts! (is-eq (get status project-data) STATUS_VERIFIED) ERR_INSUFFICIENT_VERIFICATIONS)
    
    (map-set certifications
      { project-id: project-id, cert-type: cert-type }
      {
        issuer: tx-sender,
        issue-block: stacks-block-height,
        expiration-block: (+ stacks-block-height expiration-blocks),
        cert-hash: cert-hash,
        is-valid: true
      }
    )
    
    (ok true)
  )
)

;; Update project status
(define-public (update-project-status (project-id uint) (new-status uint))
  (let
    (
      (project-data (unwrap! (map-get? projects { project-id: project-id }) ERR_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (get owner project-data)) ERR_UNAUTHORIZED)
    (asserts! (<= new-status STATUS_COMPLETED) ERR_INVALID_INPUT)
    
    (map-set projects
      { project-id: project-id }
      (merge project-data {
        status: new-status,
        last-updated: stacks-block-height
      })
    )
    
    (ok true)
  )
)

;; Calculate and update project sustainability score
(define-public (calculate-project-score (project-id uint))
  (let
    (
      (project-data (unwrap! (map-get? projects { project-id: project-id }) ERR_NOT_FOUND))
      (carbon-score (get carbon-footprint project-data))
      (energy-score (get energy-efficiency project-data))
      (water-score (get water-conservation project-data))
      (renewable-score (get renewable-energy project-data))
      (waste-score (get waste-management project-data))
      (total-score (/ (+ carbon-score energy-score water-score renewable-score waste-score) u5))
    )
    (asserts! (is-eq tx-sender (get owner project-data)) ERR_UNAUTHORIZED)
    
    (map-set projects
      { project-id: project-id }
      (merge project-data {
        total-score: total-score,
        last-updated: stacks-block-height
      })
    )
    
    (ok total-score)
  )
)

;; Revoke certification
(define-public (revoke-certification (project-id uint) (cert-type uint))
  (let
    (
      (cert-data (unwrap! (map-get? certifications { project-id: project-id, cert-type: cert-type }) ERR_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    
    (map-set certifications
      { project-id: project-id, cert-type: cert-type }
      (merge cert-data { is-valid: false })
    )
    
    (ok true)
  )
)

;; Update auditor reputation
(define-public (update-auditor-reputation (auditor principal) (new-score uint))
  (let
    (
      (auditor-data (unwrap! (map-get? auditors { auditor-address: auditor }) ERR_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    
    (map-set auditors
      { auditor-address: auditor }
      (merge auditor-data { reputation-score: new-score })
    )
    
    (ok true)
  )
)

;; Toggle registry active status
(define-public (toggle-registry-status)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set registry-active (not (var-get registry-active)))
    (ok (var-get registry-active))
  )
)

;; Read-only functions

;; Get project details
(define-read-only (get-project (project-id uint))
  (map-get? projects { project-id: project-id })
)

;; Get auditor details
(define-read-only (get-auditor (auditor-address principal))
  (map-get? auditors { auditor-address: auditor-address })
)

;; Get project verification by specific auditor
(define-read-only (get-project-verification (project-id uint) (auditor-address principal))
  (map-get? project-verifications { project-id: project-id, auditor-address: auditor-address })
)

;; Get certification details
(define-read-only (get-certification (project-id uint) (cert-type uint))
  (map-get? certifications { project-id: project-id, cert-type: cert-type })
)

;; Get total project count
(define-read-only (get-project-count)
  (ok (var-get project-counter))
)

;; Get total auditor count
(define-read-only (get-auditor-count)
  (ok (var-get auditor-counter))
)

;; Get verification threshold
(define-read-only (get-verification-threshold)
  (ok (var-get verification-threshold))
)

;; Get registry status
(define-read-only (get-registry-status)
  (ok (var-get registry-active))
)

;; Check if project is verified
(define-read-only (is-project-verified (project-id uint))
  (match (map-get? projects { project-id: project-id })
    project-data (ok (is-eq (get status project-data) STATUS_VERIFIED))
    (err ERR_NOT_FOUND)
  )
)

;; Check if auditor is authorized and active
(define-read-only (is-auditor-active (auditor-address principal))
  (match (map-get? auditors { auditor-address: auditor-address })
    auditor-data (ok (get is-active auditor-data))
    (ok false)
  )
)

;; Get owner project count
(define-read-only (get-owner-project-count (owner principal))
  (match (map-get? owner-project-count { owner: owner })
    count-data (ok (get count count-data))
    (ok u0)
  )
)

;; Get project ID by owner and index
(define-read-only (get-owner-project (owner principal) (index uint))
  (map-get? owner-projects { owner: owner, index: index })
)

;; Check if certification is valid and not expired
(define-read-only (is-certification-valid (project-id uint) (cert-type uint))
  (match (map-get? certifications { project-id: project-id, cert-type: cert-type })
    cert-data (ok (and 
                    (get is-valid cert-data)
                    (< stacks-block-height (get expiration-block cert-data))
                  ))
    (ok false)
  )
)

;; Get project sustainability score
(define-read-only (get-project-score (project-id uint))
  (match (map-get? projects { project-id: project-id })
    project-data (ok (get total-score project-data))
    (err ERR_NOT_FOUND)
  )
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok CONTRACT_OWNER)
)

;; title: buildgreen-registry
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

