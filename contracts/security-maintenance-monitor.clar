;; Security Maintenance Monitor Smart Contract
;; Comprehensive monitoring system for lock functionality, theft prevention, and maintenance coordination
;; Manages security incidents, maintenance scheduling, damage reporting, and emergency responses

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-INVALID-RACK-ID (err u201))
(define-constant ERR-INCIDENT-NOT-FOUND (err u202))
(define-constant ERR-INVALID-SEVERITY (err u203))
(define-constant ERR-INVALID-STATUS (err u204))
(define-constant ERR-MAINTENANCE-NOT-FOUND (err u205))
(define-constant ERR-INVALID-PRIORITY (err u206))
(define-constant ERR-ALREADY-RESOLVED (err u207))
(define-constant ERR-INVALID-MAINTENANCE-TYPE (err u208))
(define-constant MAX-SEVERITY-LEVEL u5)
(define-constant MAX-PRIORITY-LEVEL u3)
(define-constant CRITICAL-THRESHOLD u24) ;; 24 hours in block-height equivalent

;; Data Variables
(define-data-var next-incident-id uint u1)
(define-data-var next-maintenance-id uint u1)
(define-data-var total-incidents uint u0)
(define-data-var resolved-incidents uint u0)
(define-data-var active-maintenance uint u0)
(define-data-var emergency-mode bool false)

;; Data Maps
(define-map SecurityIncidents
  { incident-id: uint }
  {
    rack-id: uint,
    incident-type: (string-ascii 50),
    description: (string-ascii 200),
    severity: uint,
    status: (string-ascii 20),
    reported-by: principal,
    reported-at: uint,
    resolved-at: (optional uint),
    resolved-by: (optional principal),
    resolution-notes: (optional (string-ascii 200)),
    evidence-hash: (optional (buff 32)),
    location-data: (optional (string-ascii 100))
  }
)

(define-map MaintenanceRequests
  { maintenance-id: uint }
  {
    rack-id: uint,
    maintenance-type: (string-ascii 30),
    description: (string-ascii 200),
    priority: uint,
    status: (string-ascii 20),
    requested-by: principal,
    requested-at: uint,
    scheduled-for: (optional uint),
    assigned-to: (optional principal),
    completed-at: (optional uint),
    completion-notes: (optional (string-ascii 200)),
    estimated-cost: uint,
    actual-cost: (optional uint)
  }
)

(define-map RackSecurityStatus
  { rack-id: uint }
  {
    lock-status: (string-ascii 20),
    last-lock-check: uint,
    camera-status: (string-ascii 20),
    alarm-status: (string-ascii 20),
    lighting-status: (string-ascii 20),
    overall-security-score: uint,
    last-security-audit: uint,
    incident-count: uint,
    maintenance-due: bool,
    next-inspection: uint
  }
)

(define-map SecurityPersonnel
  { personnel-id: principal }
  {
    name: (string-ascii 50),
    role: (string-ascii 30),
    certification-level: uint,
    contact-info: (string-ascii 100),
    assigned-areas: (list 10 uint),
    active-assignments: uint,
    response-time-avg: uint,
    is-on-duty: bool
  }
)

(define-map MaintenanceSchedule
  { schedule-id: uint }
  {
    rack-ids: (list 20 uint),
    maintenance-type: (string-ascii 30),
    frequency-days: uint,
    next-due: uint,
    assigned-team: (optional principal),
    estimated-duration: uint,
    is-active: bool
  }
)

(define-map EmergencyProtocols
  { protocol-id: uint }
  {
    trigger-conditions: (string-ascii 100),
    response-steps: (list 10 (string-ascii 100)),
    notification-list: (list 5 principal),
    escalation-time: uint,
    is-active: bool
  }
)

;; Authorization Functions
(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

(define-private (is-security-personnel (user principal))
  (is-some (map-get? SecurityPersonnel { personnel-id: user }))
)

(define-private (is-authorized)
  (or (is-contract-owner) (is-security-personnel tx-sender))
)

;; Validation Functions
(define-private (validate-severity (severity uint))
  (and (>= severity u1) (<= severity MAX-SEVERITY-LEVEL))
)

(define-private (validate-priority (priority uint))
  (and (>= priority u1) (<= priority MAX-PRIORITY-LEVEL))
)

(define-private (validate-rack-exists (rack-id uint))
  ;; In production, this would check against the rack registry contract
  (> rack-id u0)
)

;; Utility Functions
(define-private (get-current-time)
  stacks-block-height
)

(define-private (calculate-security-score (rack-id uint))
  ;; Simplified scoring algorithm
  (match (map-get? RackSecurityStatus { rack-id: rack-id })
    status-data
    (let (
      (base-score u100)
      (incident-penalty (* (get incident-count status-data) u5))
      (maintenance-bonus (if (get maintenance-due status-data) u0 u10))
    )
      (if (>= base-score incident-penalty)
        (+ (- base-score incident-penalty) maintenance-bonus)
        u0
      )
    )
    u50 ;; Default score for new racks
  )
)

(define-private (is-critical-incident (severity uint))
  (>= severity u4)
)

;; Security Incident Management
(define-public (report-security-incident
  (rack-id uint)
  (incident-type (string-ascii 50))
  (description (string-ascii 200))
  (severity uint)
  (evidence-hash (optional (buff 32)))
  (location-data (optional (string-ascii 100)))
)
  (let (
    (incident-id (var-get next-incident-id))
    (current-time (get-current-time))
  )
    ;; Validate inputs
    (asserts! (validate-rack-exists rack-id) ERR-INVALID-RACK-ID)
    (asserts! (validate-severity severity) ERR-INVALID-SEVERITY)
    
    ;; Create incident record
    (map-set SecurityIncidents
      { incident-id: incident-id }
      {
        rack-id: rack-id,
        incident-type: incident-type,
        description: description,
        severity: severity,
        status: "reported",
        reported-by: tx-sender,
        reported-at: current-time,
        resolved-at: none,
        resolved-by: none,
        resolution-notes: none,
        evidence-hash: evidence-hash,
        location-data: location-data
      }
    )
    
    ;; Update rack security status
    (update-rack-incident-count rack-id)
    
    ;; Trigger emergency protocols for critical incidents
    (if (is-critical-incident severity)
      (trigger-emergency-response rack-id incident-id)
      true
    )
    
    ;; Update counters
    (var-set next-incident-id (+ incident-id u1))
    (var-set total-incidents (+ (var-get total-incidents) u1))
    
    (ok incident-id)
  )
)

(define-public (resolve-incident
  (incident-id uint)
  (resolution-notes (string-ascii 200))
)
  (begin
    (asserts! (is-authorized) ERR-NOT-AUTHORIZED)
    
    (match (map-get? SecurityIncidents { incident-id: incident-id })
      incident-data
      (begin
        (asserts! (is-eq (get status incident-data) "reported") ERR-ALREADY-RESOLVED)
        
        (map-set SecurityIncidents
          { incident-id: incident-id }
          (merge incident-data {
            status: "resolved",
            resolved-at: (some (get-current-time)),
            resolved-by: (some tx-sender),
            resolution-notes: (some resolution-notes)
          })
        )
        
        ;; Update resolved incidents counter
        (var-set resolved-incidents (+ (var-get resolved-incidents) u1))
        
        (ok true)
      )
      ERR-INCIDENT-NOT-FOUND
    )
  )
)

;; Maintenance Management
(define-public (request-maintenance
  (rack-id uint)
  (maintenance-type (string-ascii 30))
  (description (string-ascii 200))
  (priority uint)
  (estimated-cost uint)
)
  (let (
    (maintenance-id (var-get next-maintenance-id))
    (current-time (get-current-time))
  )
    ;; Validate inputs
    (asserts! (validate-rack-exists rack-id) ERR-INVALID-RACK-ID)
    (asserts! (validate-priority priority) ERR-INVALID-PRIORITY)
    
    ;; Create maintenance request
    (map-set MaintenanceRequests
      { maintenance-id: maintenance-id }
      {
        rack-id: rack-id,
        maintenance-type: maintenance-type,
        description: description,
        priority: priority,
        status: "requested",
        requested-by: tx-sender,
        requested-at: current-time,
        scheduled-for: none,
        assigned-to: none,
        completed-at: none,
        completion-notes: none,
        estimated-cost: estimated-cost,
        actual-cost: none
      }
    )
    
    ;; Update active maintenance counter
    (var-set active-maintenance (+ (var-get active-maintenance) u1))
    
    ;; Update next maintenance ID
    (var-set next-maintenance-id (+ maintenance-id u1))
    
    (ok maintenance-id)
  )
)

(define-public (schedule-maintenance
  (maintenance-id uint)
  (scheduled-time uint)
  (assigned-personnel principal)
)
  (begin
    (asserts! (is-authorized) ERR-NOT-AUTHORIZED)
    
    (match (map-get? MaintenanceRequests { maintenance-id: maintenance-id })
      maintenance-data
      (begin
        (asserts! (is-eq (get status maintenance-data) "requested") ERR-INVALID-STATUS)
        
        (map-set MaintenanceRequests
          { maintenance-id: maintenance-id }
          (merge maintenance-data {
            status: "scheduled",
            scheduled-for: (some scheduled-time),
            assigned-to: (some assigned-personnel)
          })
        )
        
        (ok true)
      )
      ERR-MAINTENANCE-NOT-FOUND
    )
  )
)

(define-public (complete-maintenance
  (maintenance-id uint)
  (completion-notes (string-ascii 200))
  (actual-cost uint)
)
  (begin
    (asserts! (is-authorized) ERR-NOT-AUTHORIZED)
    
    (match (map-get? MaintenanceRequests { maintenance-id: maintenance-id })
      maintenance-data
      (begin
        (asserts! (is-eq (get status maintenance-data) "scheduled") ERR-INVALID-STATUS)
        
        (map-set MaintenanceRequests
          { maintenance-id: maintenance-id }
          (merge maintenance-data {
            status: "completed",
            completed-at: (some (get-current-time)),
            completion-notes: (some completion-notes),
            actual-cost: (some actual-cost)
          })
        )
        
        ;; Update rack security status
        (update-rack-maintenance-status (get rack-id maintenance-data))
        
        ;; Decrease active maintenance counter
        (var-set active-maintenance (- (var-get active-maintenance) u1))
        
        (ok true)
      )
      ERR-MAINTENANCE-NOT-FOUND
    )
  )
)

;; Security Status Management
(define-public (update-lock-status (rack-id uint) (status (string-ascii 20)))
  (begin
    (asserts! (is-authorized) ERR-NOT-AUTHORIZED)
    (asserts! (validate-rack-exists rack-id) ERR-INVALID-RACK-ID)
    
    (let (
      (current-time (get-current-time))
    )
      (match (map-get? RackSecurityStatus { rack-id: rack-id })
        existing-status
        (map-set RackSecurityStatus
          { rack-id: rack-id }
          (merge existing-status {
            lock-status: status,
            last-lock-check: current-time,
            overall-security-score: (calculate-security-score rack-id)
          })
        )
        (map-set RackSecurityStatus
          { rack-id: rack-id }
          {
            lock-status: status,
            last-lock-check: current-time,
            camera-status: "unknown",
            alarm-status: "unknown",
            lighting-status: "unknown",
            overall-security-score: (calculate-security-score rack-id),
            last-security-audit: current-time,
            incident-count: u0,
            maintenance-due: false,
            next-inspection: (+ current-time u168) ;; 1 week
          }
        )
      )
      (ok true)
    )
  )
)

(define-public (perform-security-audit (rack-id uint))
  (begin
    (asserts! (is-authorized) ERR-NOT-AUTHORIZED)
    (asserts! (validate-rack-exists rack-id) ERR-INVALID-RACK-ID)
    
    (let (
      (current-time (get-current-time))
      (security-score (calculate-security-score rack-id))
    )
      (match (map-get? RackSecurityStatus { rack-id: rack-id })
        status-data
        (map-set RackSecurityStatus
          { rack-id: rack-id }
          (merge status-data {
            last-security-audit: current-time,
            overall-security-score: security-score,
            next-inspection: (+ current-time u168),
            maintenance-due: (< security-score u70)
          })
        )
        (create-initial-security-status rack-id)
      )
      (ok security-score)
    )
  )
)

;; Emergency Response
(define-public (trigger-emergency-mode (reason (string-ascii 100)))
  (begin
    (asserts! (is-authorized) ERR-NOT-AUTHORIZED)
    
    (var-set emergency-mode true)
    ;; In production, this would trigger notifications and emergency protocols
    
    (ok true)
  )
)

(define-public (deactivate-emergency-mode)
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    
    (var-set emergency-mode false)
    
    (ok true)
  )
)

;; Personnel Management
(define-public (register-security-personnel
  (personnel-id principal)
  (name (string-ascii 50))
  (role (string-ascii 30))
  (certification-level uint)
  (contact-info (string-ascii 100))
)
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    
    (map-set SecurityPersonnel
      { personnel-id: personnel-id }
      {
        name: name,
        role: role,
        certification-level: certification-level,
        contact-info: contact-info,
        assigned-areas: (list),
        active-assignments: u0,
        response-time-avg: u0,
        is-on-duty: false
      }
    )
    
    (ok true)
  )
)

;; Private Helper Functions
(define-private (update-rack-incident-count (rack-id uint))
  (match (map-get? RackSecurityStatus { rack-id: rack-id })
    status-data
    (map-set RackSecurityStatus
      { rack-id: rack-id }
      (merge status-data {
        incident-count: (+ (get incident-count status-data) u1),
        overall-security-score: (calculate-security-score rack-id)
      })
    )
    (create-initial-security-status rack-id)
  )
)

(define-private (create-initial-security-status (rack-id uint))
  (map-set RackSecurityStatus
    { rack-id: rack-id }
    {
      lock-status: "unknown",
      last-lock-check: (get-current-time),
      camera-status: "unknown",
      alarm-status: "unknown",
      lighting-status: "unknown",
      overall-security-score: u50,
      last-security-audit: (get-current-time),
      incident-count: u1,
      maintenance-due: false,
      next-inspection: (+ (get-current-time) u168)
    }
  )
)

(define-private (update-rack-maintenance-status (rack-id uint))
  (match (map-get? RackSecurityStatus { rack-id: rack-id })
    status-data
    (map-set RackSecurityStatus
      { rack-id: rack-id }
      (merge status-data {
        maintenance-due: false,
        overall-security-score: (calculate-security-score rack-id),
        next-inspection: (+ (get-current-time) u336) ;; 2 weeks after maintenance
      })
    )
    (create-initial-security-status rack-id)
  )
)

(define-private (trigger-emergency-response (rack-id uint) (incident-id uint))
  ;; In production, this would trigger automated emergency protocols
  (var-set emergency-mode true)
)

;; Query Functions
(define-read-only (get-incident-details (incident-id uint))
  (map-get? SecurityIncidents { incident-id: incident-id })
)

(define-read-only (get-maintenance-request (maintenance-id uint))
  (map-get? MaintenanceRequests { maintenance-id: maintenance-id })
)

(define-read-only (get-rack-security-status (rack-id uint))
  (map-get? RackSecurityStatus { rack-id: rack-id })
)

(define-read-only (get-security-personnel (personnel-id principal))
  (map-get? SecurityPersonnel { personnel-id: personnel-id })
)

(define-read-only (get-system-status)
  {
    total-incidents: (var-get total-incidents),
    resolved-incidents: (var-get resolved-incidents),
    active-maintenance: (var-get active-maintenance),
    emergency-mode: (var-get emergency-mode),
    next-incident-id: (var-get next-incident-id),
    next-maintenance-id: (var-get next-maintenance-id)
  }
)

(define-read-only (get-emergency-status)
  (var-get emergency-mode)
)

;; title: security-maintenance-monitor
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

