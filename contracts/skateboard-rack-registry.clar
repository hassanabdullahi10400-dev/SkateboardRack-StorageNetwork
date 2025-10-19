;; Skateboard Rack Registry Smart Contract
;; Comprehensive registry system for tracking skateboard storage racks
;; Manages rack capacity, security features, placement optimization, and real-time availability

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-RACK-NOT-FOUND (err u101))
(define-constant ERR-INVALID-CAPACITY (err u102))
(define-constant ERR-INVALID-SECURITY-LEVEL (err u103))
(define-constant ERR-RACK-ALREADY-EXISTS (err u104))
(define-constant ERR-INVALID-LOCATION (err u105))
(define-constant ERR-RACK-FULL (err u106))
(define-constant ERR-NO-SKATEBOARD-STORED (err u107))
(define-constant ERR-INVALID-STATUS (err u108))
(define-constant MAX-SECURITY-LEVEL u5)
(define-constant MIN-CAPACITY u1)
(define-constant MAX-CAPACITY u50)

;; Data Variables
(define-data-var next-rack-id uint u1)
(define-data-var total-racks uint u0)
(define-data-var total-capacity uint u0)
(define-data-var active-racks uint u0)

;; Data Maps
(define-map RackRegistry
  { rack-id: uint }
  {
    location-name: (string-ascii 100),
    latitude: int,
    longitude: int,
    total-capacity: uint,
    current-usage: uint,
    security-level: uint,
    lock-type: (string-ascii 20),
    installation-date: uint,
    last-maintenance: uint,
    status: (string-ascii 20),
    owner: principal,
    created-at: uint,
    updated-at: uint
  }
)

(define-map RackSecurity
  { rack-id: uint }
  {
    security-features: (list 10 (string-ascii 30)),
    camera-enabled: bool,
    alarm-system: bool,
    lighting-quality: uint,
    theft-incidents: uint,
    last-security-check: uint
  }
)

(define-map SkateboardStorage
  { rack-id: uint, slot-id: uint }
  {
    user-address: (optional principal),
    skateboard-id: (optional (string-ascii 50)),
    storage-start: (optional uint),
    storage-duration: (optional uint),
    storage-fee: uint
  }
)

(define-map UserRackAccess
  { user: principal, rack-id: uint }
  {
    access-level: uint,
    total-uses: uint,
    last-access: uint,
    is-banned: bool
  }
)

(define-map LocationStats
  { location-hash: (buff 32) }
  {
    rack-count: uint,
    total-capacity: uint,
    average-usage: uint,
    area-rating: uint
  }
)

;; Authorization Functions
(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

(define-private (is-rack-owner (rack-id uint))
  (match (map-get? RackRegistry { rack-id: rack-id })
    rack-data (is-eq tx-sender (get owner rack-data))
    false
  )
)

(define-private (is-authorized (rack-id uint))
  (or (is-contract-owner) (is-rack-owner rack-id))
)

;; Validation Functions
(define-private (validate-capacity (capacity uint))
  (and (>= capacity MIN-CAPACITY) (<= capacity MAX-CAPACITY))
)

(define-private (validate-security-level (level uint))
  (and (>= level u1) (<= level MAX-SECURITY-LEVEL))
)

(define-private (validate-coordinates (lat int) (lng int))
  (and (and (>= lat -90000000) (<= lat 90000000))
       (and (>= lng -180000000) (<= lng 180000000)))
)

(define-private (validate-location-name (name (string-ascii 100)))
  (> (len name) u0)
)

;; Utility Functions
(define-private (calculate-location-hash (lat int) (lng int))
  (keccak256 (concat (unwrap-panic (to-consensus-buff? lat)) (unwrap-panic (to-consensus-buff? lng))))
)

(define-private (get-current-time)
  stacks-block-height ;; Using stacks-block-height as timestamp proxy
)

(define-private (calculate-usage-percentage (current uint) (total uint))
  (if (> total u0)
    (/ (* current u100) total)
    u0
  )
)

;; Core Registry Functions
(define-public (register-rack 
  (location-name (string-ascii 100))
  (latitude int)
  (longitude int)
  (capacity uint)
  (security-level uint)
  (lock-type (string-ascii 20))
  (security-features (list 10 (string-ascii 30)))
  (camera-enabled bool)
  (alarm-system bool)
  (lighting-quality uint)
)
  (let (
    (rack-id (var-get next-rack-id))
    (current-time (get-current-time))
  )
    ;; Validate inputs
    (asserts! (validate-location-name location-name) ERR-INVALID-LOCATION)
    (asserts! (validate-coordinates latitude longitude) ERR-INVALID-LOCATION)
    (asserts! (validate-capacity capacity) ERR-INVALID-CAPACITY)
    (asserts! (validate-security-level security-level) ERR-INVALID-SECURITY-LEVEL)
    (asserts! (validate-security-level lighting-quality) ERR-INVALID-SECURITY-LEVEL)
    
    ;; Create rack registry entry
    (map-set RackRegistry
      { rack-id: rack-id }
      {
        location-name: location-name,
        latitude: latitude,
        longitude: longitude,
        total-capacity: capacity,
        current-usage: u0,
        security-level: security-level,
        lock-type: lock-type,
        installation-date: current-time,
        last-maintenance: current-time,
        status: "active",
        owner: tx-sender,
        created-at: current-time,
        updated-at: current-time
      }
    )
    
    ;; Create security profile
    (map-set RackSecurity
      { rack-id: rack-id }
      {
        security-features: security-features,
        camera-enabled: camera-enabled,
        alarm-system: alarm-system,
        lighting-quality: lighting-quality,
        theft-incidents: u0,
        last-security-check: current-time
      }
    )
    
    ;; Initialize storage slots
    (initialize-storage-slots rack-id capacity)
    
    ;; Update location statistics
    (update-location-stats latitude longitude capacity)
    
    ;; Update counters
    (var-set next-rack-id (+ rack-id u1))
    (var-set total-racks (+ (var-get total-racks) u1))
    (var-set total-capacity (+ (var-get total-capacity) capacity))
    (var-set active-racks (+ (var-get active-racks) u1))
    
    (ok rack-id)
  )
)

(define-private (initialize-storage-slots (rack-id uint) (capacity uint))
  (begin
    (map initialize-single-slot (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10 u11 u12 u13 u14 u15 u16 u17 u18 u19 u20 u21 u22 u23 u24 u25 u26 u27 u28 u29 u30 u31 u32 u33 u34 u35 u36 u37 u38 u39 u40 u41 u42 u43 u44 u45 u46 u47 u48 u49 u50))
    true
  )
)

(define-private (initialize-single-slot (slot-id uint))
  (map-set SkateboardStorage
    { rack-id: (var-get next-rack-id), slot-id: slot-id }
    {
      user-address: none,
      skateboard-id: none,
      storage-start: none,
      storage-duration: none,
      storage-fee: u0
    }
  )
)

(define-private (update-location-stats (lat int) (lng int) (capacity uint))
  (let (
    (location-hash (calculate-location-hash lat lng))
  )
    (match (map-get? LocationStats { location-hash: location-hash })
      existing-stats
      (map-set LocationStats
        { location-hash: location-hash }
        {
          rack-count: (+ (get rack-count existing-stats) u1),
          total-capacity: (+ (get total-capacity existing-stats) capacity),
          average-usage: (get average-usage existing-stats),
          area-rating: (get area-rating existing-stats)
        }
      )
      (map-set LocationStats
        { location-hash: location-hash }
        {
          rack-count: u1,
          total-capacity: capacity,
          average-usage: u0,
          area-rating: u3
        }
      )
    )
  )
)

;; Storage Management Functions
(define-public (store-skateboard
  (rack-id uint)
  (slot-id uint)
  (skateboard-id (string-ascii 50))
  (duration uint)
)
  (let (
    (current-time (get-current-time))
    (storage-fee (calculate-storage-fee duration))
  )
    ;; Validate rack exists and is active
    (match (map-get? RackRegistry { rack-id: rack-id })
      rack-data
      (begin
        (asserts! (is-eq (get status rack-data) "active") ERR-INVALID-STATUS)
        (asserts! (<= slot-id (get total-capacity rack-data)) ERR-INVALID-CAPACITY)
        
        ;; Check if slot is available
        (match (map-get? SkateboardStorage { rack-id: rack-id, slot-id: slot-id })
          slot-data
          (begin
            (asserts! (is-none (get user-address slot-data)) ERR-RACK-FULL)
            
            ;; Store skateboard
            (map-set SkateboardStorage
              { rack-id: rack-id, slot-id: slot-id }
              {
                user-address: (some tx-sender),
                skateboard-id: (some skateboard-id),
                storage-start: (some current-time),
                storage-duration: (some duration),
                storage-fee: storage-fee
              }
            )
            
            ;; Update rack usage
            (update-rack-usage rack-id true)
            
            ;; Update user access
            (update-user-access tx-sender rack-id)
            
            (ok true)
          )
          ERR-RACK-NOT-FOUND
        )
      )
      ERR-RACK-NOT-FOUND
    )
  )
)

(define-public (retrieve-skateboard (rack-id uint) (slot-id uint))
  (match (map-get? SkateboardStorage { rack-id: rack-id, slot-id: slot-id })
    slot-data
    (begin
      (asserts! (is-some (get user-address slot-data)) ERR-NO-SKATEBOARD-STORED)
      (asserts! (is-eq (some tx-sender) (get user-address slot-data)) ERR-NOT-AUTHORIZED)
      
      ;; Clear storage slot
      (map-set SkateboardStorage
        { rack-id: rack-id, slot-id: slot-id }
        {
          user-address: none,
          skateboard-id: none,
          storage-start: none,
          storage-duration: none,
          storage-fee: u0
        }
      )
      
      ;; Update rack usage
      (update-rack-usage rack-id false)
      
      (ok true)
    )
    ERR-RACK-NOT-FOUND
  )
)

(define-private (calculate-storage-fee (duration uint))
  (* duration u10) ;; 10 units per time unit
)

(define-private (update-rack-usage (rack-id uint) (increment bool))
  (match (map-get? RackRegistry { rack-id: rack-id })
    rack-data
    (let (
      (current-usage (get current-usage rack-data))
      (new-usage (if increment (+ current-usage u1) (- current-usage u1)))
    )
      (map-set RackRegistry
        { rack-id: rack-id }
        (merge rack-data {
          current-usage: new-usage,
          updated-at: (get-current-time)
        })
      )
    )
    false
  )
)

(define-private (update-user-access (user principal) (rack-id uint))
  (let (
    (current-time (get-current-time))
  )
    (match (map-get? UserRackAccess { user: user, rack-id: rack-id })
      access-data
      (map-set UserRackAccess
        { user: user, rack-id: rack-id }
        {
          access-level: (get access-level access-data),
          total-uses: (+ (get total-uses access-data) u1),
          last-access: current-time,
          is-banned: (get is-banned access-data)
        }
      )
      (map-set UserRackAccess
        { user: user, rack-id: rack-id }
        {
          access-level: u1,
          total-uses: u1,
          last-access: current-time,
          is-banned: false
        }
      )
    )
  )
)

;; Maintenance and Management Functions
(define-public (update-rack-status (rack-id uint) (new-status (string-ascii 20)))
  (begin
    (asserts! (is-authorized rack-id) ERR-NOT-AUTHORIZED)
    
    (match (map-get? RackRegistry { rack-id: rack-id })
      rack-data
      (begin
        (map-set RackRegistry
          { rack-id: rack-id }
          (merge rack-data {
            status: new-status,
            updated-at: (get-current-time)
          })
        )
        
        ;; Update active rack counter
        (if (is-eq new-status "active")
          (var-set active-racks (+ (var-get active-racks) u1))
          (var-set active-racks (- (var-get active-racks) u1))
        )
        
        (ok true)
      )
      ERR-RACK-NOT-FOUND
    )
  )
)

(define-public (perform-maintenance (rack-id uint) (maintenance-notes (string-ascii 200)))
  (begin
    (asserts! (is-authorized rack-id) ERR-NOT-AUTHORIZED)
    
    (match (map-get? RackRegistry { rack-id: rack-id })
      rack-data
      (begin
        (map-set RackRegistry
          { rack-id: rack-id }
          (merge rack-data {
            last-maintenance: (get-current-time),
            updated-at: (get-current-time)
          })
        )
        (ok true)
      )
      ERR-RACK-NOT-FOUND
    )
  )
)

;; Query Functions
(define-read-only (get-rack-info (rack-id uint))
  (map-get? RackRegistry { rack-id: rack-id })
)

(define-read-only (get-rack-security (rack-id uint))
  (map-get? RackSecurity { rack-id: rack-id })
)

(define-read-only (get-storage-slot (rack-id uint) (slot-id uint))
  (map-get? SkateboardStorage { rack-id: rack-id, slot-id: slot-id })
)

(define-read-only (get-rack-availability (rack-id uint))
  (match (map-get? RackRegistry { rack-id: rack-id })
    rack-data
    (some {
      total-capacity: (get total-capacity rack-data),
      current-usage: (get current-usage rack-data),
      available-slots: (- (get total-capacity rack-data) (get current-usage rack-data)),
      usage-percentage: (calculate-usage-percentage (get current-usage rack-data) (get total-capacity rack-data))
    })
    none
  )
)

(define-read-only (get-user-access (user principal) (rack-id uint))
  (map-get? UserRackAccess { user: user, rack-id: rack-id })
)

(define-read-only (get-system-stats)
  {
    total-racks: (var-get total-racks),
    active-racks: (var-get active-racks),
    total-capacity: (var-get total-capacity),
    next-rack-id: (var-get next-rack-id)
  }
)

(define-read-only (find-nearest-available-racks (lat int) (lng int) (max-distance uint))
  ;; Simplified implementation - in production would use more sophisticated geospatial queries
  (let (
    (location-hash (calculate-location-hash lat lng))
  )
    (map-get? LocationStats { location-hash: location-hash })
  )
)

;; title: skateboard-rack-registry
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

