;; Alternative Transport Rewards Smart Contract
;; Token-based incentive system for maintenance participation, safety education, and eco-friendly transport promotion
;; Manages reward distribution, community contributions tracking, and environmental impact measurement

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u400))
(define-constant ERR-INSUFFICIENT-BALANCE (err u401))
(define-constant ERR-INVALID-AMOUNT (err u402))
(define-constant ERR-REWARD-NOT-FOUND (err u403))
(define-constant ERR-ALREADY-CLAIMED (err u404))
(define-constant ERR-REWARD-EXPIRED (err u405))
(define-constant ERR-INVALID-ACTIVITY (err u406))
(define-constant ERR-USER-NOT-FOUND (err u407))
(define-constant ERR-ACHIEVEMENT-NOT-FOUND (err u408))
(define-constant ERR-CAMPAIGN-NOT-FOUND (err u409))
(define-constant ERR-CAMPAIGN-ENDED (err u410))
(define-constant REWARD-TOKEN-NAME "SKATE-REWARDS")
(define-constant REWARD-TOKEN-SYMBOL "SKR")
(define-constant TOKEN-DECIMALS u6)
(define-constant MAX-REWARD-AMOUNT u1000000) ;; 1M tokens max per reward
(define-constant MAINTENANCE-BASE-REWARD u100)
(define-constant EDUCATION-BASE-REWARD u50)
(define-constant ECO-TRANSPORT-BASE-REWARD u75)

;; Data Variables
(define-data-var next-reward-id uint u1)
(define-data-var next-achievement-id uint u1)
(define-data-var next-campaign-id uint u1)
(define-data-var total-tokens-distributed uint u0)
(define-data-var total-participants uint u0)
(define-data-var community-pool-balance uint u10000000) ;; 10M initial pool
(define-data-var eco-impact-score uint u0)

;; Data Maps
(define-map UserRewardBalances
  { user: principal }
  {
    balance: uint,
    total-earned: uint,
    total-spent: uint,
    last-activity: uint,
    loyalty-level: uint,
    eco-contributions: uint,
    maintenance-count: uint,
    education-completions: uint
  }
)

(define-map RewardActivities
  { reward-id: uint }
  {
    activity-type: (string-ascii 50),
    description: (string-ascii 200),
    reward-amount: uint,
    participant: principal,
    activity-date: uint,
    verification-status: (string-ascii 20),
    verified-by: (optional principal),
    verification-date: (optional uint),
    expiry-date: uint,
    claimed: bool,
    bonus-multiplier: uint
  }
)

(define-map MaintenanceRewards
  { activity-id: uint }
  {
    rack-id: uint,
    maintenance-type: (string-ascii 30),
    difficulty-level: uint,
    time-spent: uint,
    quality-rating: uint,
    tools-used: (list 10 (string-ascii 20)),
    before-photos: (optional (buff 32)),
    after-photos: (optional (buff 32)),
    supervisor-notes: (optional (string-ascii 200)),
    community-impact: uint
  }
)

(define-map EducationRewards
  { activity-id: uint }
  {
    course-name: (string-ascii 100),
    course-type: (string-ascii 30),
    completion-score: uint,
    certification-level: uint,
    instructor-rating: uint,
    time-invested: uint,
    practical-application: bool,
    peer-teaching-bonus: uint,
    knowledge-sharing: bool,
    safety-improvement: uint
  }
)

(define-map EcoTransportRewards
  { activity-id: uint }
  {
    transport-type: (string-ascii 30),
    distance-traveled: uint,
    co2-saved: uint,
    frequency-bonus: uint,
    route-efficiency: uint,
    weather-conditions: (string-ascii 20),
    time-period: (string-ascii 20),
    shared-transport: bool,
    documentation: (optional (buff 32)),
    community-encouragement: uint
  }
)

(define-map UserAchievements
  { achievement-id: uint }
  {
    achievement-name: (string-ascii 100),
    description: (string-ascii 200),
    category: (string-ascii 30),
    difficulty: uint,
    reward-amount: uint,
    badge-icon: (optional (buff 32)),
    unlock-conditions: (list 5 (string-ascii 50)),
    is-recurring: bool,
    community-visible: bool,
    special-privileges: (optional (string-ascii 100))
  }
)

(define-map UserAchievementProgress
  { user: principal, achievement-id: uint }
  {
    progress-percentage: uint,
    current-streak: uint,
    best-streak: uint,
    unlocked-date: (optional uint),
    times-achieved: uint,
    next-milestone: (optional uint)
  }
)

(define-map RewardCampaigns
  { campaign-id: uint }
  {
    campaign-name: (string-ascii 100),
    description: (string-ascii 300),
    campaign-type: (string-ascii 30),
    organizer: principal,
    start-date: uint,
    end-date: uint,
    total-budget: uint,
    distributed-amount: uint,
    participant-count: uint,
    target-activities: (list 10 (string-ascii 30)),
    bonus-multipliers: (list 5 uint),
    success-metrics: (list 5 (string-ascii 50)),
    is-active: bool
  }
)

(define-map CommunityImpactMetrics
  { metric-id: (string-ascii 30) }
  {
    metric-value: uint,
    measurement-unit: (string-ascii 20),
    last-updated: uint,
    trend-direction: (string-ascii 10),
    target-value: uint,
    achievement-percentage: uint
  }
)

;; Authorization Functions
(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

(define-private (is-authorized-verifier (verifier principal))
  ;; In production, this would check against a list of authorized verifiers
  (or (is-contract-owner) (is-eq verifier tx-sender))
)

;; Validation Functions
(define-private (validate-reward-amount (amount uint))
  (and (> amount u0) (<= amount MAX-REWARD-AMOUNT))
)

(define-private (validate-activity-type (activity-type (string-ascii 50)))
  (or (is-eq activity-type "maintenance")
      (is-eq activity-type "education")
      (is-eq activity-type "eco-transport")
      (is-eq activity-type "community-service")
      (is-eq activity-type "safety-promotion"))
)

(define-private (validate-future-date (date uint))
  (> date (get-current-time))
)

;; Utility Functions
(define-private (get-current-time)
  stacks-block-height
)

(define-private (calculate-loyalty-level (total-earned uint))
  (if (>= total-earned u10000)
    u5 ;; Platinum
    (if (>= total-earned u5000)
      u4 ;; Gold
      (if (>= total-earned u2000)
        u3 ;; Silver
        (if (>= total-earned u500)
          u2 ;; Bronze
          u1 ;; Starter
        )
      )
    )
  )
)

(define-private (calculate-bonus-multiplier (loyalty-level uint) (activity-type (string-ascii 50)))
  (let (
    (base-multiplier u100) ;; 100% = 1.0x
    (loyalty-bonus (* loyalty-level u10)) ;; 10% per level
    (activity-bonus (if (is-eq activity-type "maintenance") u20 u0)) ;; 20% bonus for maintenance
  )
    (+ base-multiplier loyalty-bonus activity-bonus)
  )
)

(define-private (calculate-eco-impact (transport-type (string-ascii 30)) (distance uint))
  ;; Simplified CO2 calculation based on transport type and distance
  (let (
    (co2-per-km (if (is-eq transport-type "skateboard")
                  u0 ;; Zero emissions
                  (if (is-eq transport-type "bicycle")
                    u0 ;; Zero emissions
                    (if (is-eq transport-type "walking")
                      u0 ;; Zero emissions
                      u250 ;; 250g CO2 per km for car (reference)
                    )
                  )
                ))
  )
    ;; Return CO2 saved compared to car travel
    (if (is-eq co2-per-km u0)
      (* distance u250) ;; Full CO2 savings
      u0 ;; No savings if using car
    )
  )
)

;; Core Reward Functions
(define-public (record-maintenance-activity
  (rack-id uint)
  (maintenance-type (string-ascii 30))
  (difficulty-level uint)
  (time-spent uint)
  (tools-used (list 10 (string-ascii 20)))
  (quality-notes (string-ascii 200))
)
  (let (
    (reward-id (var-get next-reward-id))
    (current-time (get-current-time))
    (base-reward (* MAINTENANCE-BASE-REWARD difficulty-level))
    (user-data (default-to 
      { balance: u0, total-earned: u0, total-spent: u0, last-activity: u0, 
        loyalty-level: u1, eco-contributions: u0, maintenance-count: u0, education-completions: u0 }
      (map-get? UserRewardBalances { user: tx-sender })))
    (bonus-multiplier (calculate-bonus-multiplier (get loyalty-level user-data) "maintenance"))
    (final-reward (/ (* base-reward bonus-multiplier) u100))
  )
    ;; Validate inputs
    (asserts! (> difficulty-level u0) ERR-INVALID-ACTIVITY)
    (asserts! (> time-spent u0) ERR-INVALID-ACTIVITY)
    (asserts! (validate-reward-amount final-reward) ERR-INVALID-AMOUNT)
    
    ;; Record the maintenance activity
    (map-set MaintenanceRewards
      { activity-id: reward-id }
      {
        rack-id: rack-id,
        maintenance-type: maintenance-type,
        difficulty-level: difficulty-level,
        time-spent: time-spent,
        quality-rating: u5, ;; Default rating, to be updated by supervisor
        tools-used: tools-used,
        before-photos: none,
        after-photos: none,
        supervisor-notes: (some quality-notes),
        community-impact: difficulty-level ;; Simple impact calculation
      }
    )
    
    ;; Create reward record
    (map-set RewardActivities
      { reward-id: reward-id }
      {
        activity-type: "maintenance",
        description: quality-notes,
        reward-amount: final-reward,
        participant: tx-sender,
        activity-date: current-time,
        verification-status: "pending",
        verified-by: none,
        verification-date: none,
        expiry-date: (+ current-time u4320), ;; 30 days
        claimed: false,
        bonus-multiplier: bonus-multiplier
      }
    )
    
    ;; Update user statistics
    (map-set UserRewardBalances
      { user: tx-sender }
      (merge user-data {
        last-activity: current-time,
        maintenance-count: (+ (get maintenance-count user-data) u1)
      })
    )
    
    ;; Update counters
    (var-set next-reward-id (+ reward-id u1))
    
    (ok reward-id)
  )
)

(define-public (record-education-completion
  (course-name (string-ascii 100))
  (course-type (string-ascii 30))
  (completion-score uint)
  (time-invested uint)
  (practical-application bool)
)
  (let (
    (reward-id (var-get next-reward-id))
    (current-time (get-current-time))
    (score-multiplier (/ completion-score u20)) ;; Score out of 100, multiplier 1-5
    (base-reward (* EDUCATION-BASE-REWARD score-multiplier))
    (user-data (default-to 
      { balance: u0, total-earned: u0, total-spent: u0, last-activity: u0, 
        loyalty-level: u1, eco-contributions: u0, maintenance-count: u0, education-completions: u0 }
      (map-get? UserRewardBalances { user: tx-sender })))
    (bonus-multiplier (calculate-bonus-multiplier (get loyalty-level user-data) "education"))
    (practical-bonus (if practical-application u50 u0))
    (final-reward (+ (/ (* base-reward bonus-multiplier) u100) practical-bonus))
  )
    ;; Validate inputs
    (asserts! (and (>= completion-score u1) (<= completion-score u100)) ERR-INVALID-ACTIVITY)
    (asserts! (> time-invested u0) ERR-INVALID-ACTIVITY)
    (asserts! (validate-reward-amount final-reward) ERR-INVALID-AMOUNT)
    
    ;; Record the education activity
    (map-set EducationRewards
      { activity-id: reward-id }
      {
        course-name: course-name,
        course-type: course-type,
        completion-score: completion-score,
        certification-level: score-multiplier,
        instructor-rating: u5, ;; Default rating
        time-invested: time-invested,
        practical-application: practical-application,
        peer-teaching-bonus: u0,
        knowledge-sharing: false,
        safety-improvement: score-multiplier
      }
    )
    
    ;; Create reward record
    (map-set RewardActivities
      { reward-id: reward-id }
      {
        activity-type: "education",
        description: course-name,
        reward-amount: final-reward,
        participant: tx-sender,
        activity-date: current-time,
        verification-status: "verified", ;; Auto-verified for education
        verified-by: (some CONTRACT-OWNER),
        verification-date: (some current-time),
        expiry-date: (+ current-time u4320), ;; 30 days
        claimed: false,
        bonus-multiplier: bonus-multiplier
      }
    )
    
    ;; Update user statistics
    (map-set UserRewardBalances
      { user: tx-sender }
      (merge user-data {
        last-activity: current-time,
        education-completions: (+ (get education-completions user-data) u1)
      })
    )
    
    ;; Update counters
    (var-set next-reward-id (+ reward-id u1))
    
    (ok reward-id)
  )
)

(define-public (record-eco-transport
  (transport-type (string-ascii 30))
  (distance-traveled uint)
  (weather-conditions (string-ascii 20))
  (shared-transport bool)
)
  (let (
    (reward-id (var-get next-reward-id))
    (current-time (get-current-time))
    (co2-saved (calculate-eco-impact transport-type distance-traveled))
    (distance-reward (/ distance-traveled u10)) ;; 1 token per 10 units of distance
    (eco-bonus (/ co2-saved u100)) ;; Bonus based on CO2 saved
    (weather-bonus (if (is-eq weather-conditions "adverse") u25 u0))
    (sharing-bonus (if shared-transport u50 u0))
    (base-reward (+ ECO-TRANSPORT-BASE-REWARD distance-reward eco-bonus weather-bonus sharing-bonus))
    (user-data (default-to 
      { balance: u0, total-earned: u0, total-spent: u0, last-activity: u0, 
        loyalty-level: u1, eco-contributions: u0, maintenance-count: u0, education-completions: u0 }
      (map-get? UserRewardBalances { user: tx-sender })))
    (bonus-multiplier (calculate-bonus-multiplier (get loyalty-level user-data) "eco-transport"))
    (final-reward (/ (* base-reward bonus-multiplier) u100))
  )
    ;; Validate inputs
    (asserts! (> distance-traveled u0) ERR-INVALID-ACTIVITY)
    (asserts! (validate-reward-amount final-reward) ERR-INVALID-AMOUNT)
    
    ;; Record the eco transport activity
    (map-set EcoTransportRewards
      { activity-id: reward-id }
      {
        transport-type: transport-type,
        distance-traveled: distance-traveled,
        co2-saved: co2-saved,
        frequency-bonus: u0, ;; To be calculated based on frequency
        route-efficiency: u100, ;; Default efficiency
        weather-conditions: weather-conditions,
        time-period: "daily",
        shared-transport: shared-transport,
        documentation: none,
        community-encouragement: u0
      }
    )
    
    ;; Create reward record
    (map-set RewardActivities
      { reward-id: reward-id }
      {
        activity-type: "eco-transport",
        description: transport-type,
        reward-amount: final-reward,
        participant: tx-sender,
        activity-date: current-time,
        verification-status: "pending",
        verified-by: none,
        verification-date: none,
        expiry-date: (+ current-time u720), ;; 5 days for eco transport
        claimed: false,
        bonus-multiplier: bonus-multiplier
      }
    )
    
    ;; Update user statistics
    (map-set UserRewardBalances
      { user: tx-sender }
      (merge user-data {
        last-activity: current-time,
        eco-contributions: (+ (get eco-contributions user-data) co2-saved)
      })
    )
    
    ;; Update global eco impact
    (var-set eco-impact-score (+ (var-get eco-impact-score) co2-saved))
    
    ;; Update counters
    (var-set next-reward-id (+ reward-id u1))
    
    (ok reward-id)
  )
)

;; Verification and Claiming
(define-public (verify-activity (reward-id uint) (approved bool) (verifier-notes (string-ascii 200)))
  (begin
    (asserts! (is-authorized-verifier tx-sender) ERR-NOT-AUTHORIZED)
    
    (match (map-get? RewardActivities { reward-id: reward-id })
      reward-data
      (begin
        (asserts! (is-eq (get verification-status reward-data) "pending") ERR-ALREADY-CLAIMED)
        
        (map-set RewardActivities
          { reward-id: reward-id }
          (merge reward-data {
            verification-status: (if approved "verified" "rejected"),
            verified-by: (some tx-sender),
            verification-date: (some (get-current-time))
          })
        )
        
        (ok approved)
      )
      ERR-REWARD-NOT-FOUND
    )
  )
)

(define-public (claim-reward (reward-id uint))
  (let (
    (current-time (get-current-time))
  )
    (match (map-get? RewardActivities { reward-id: reward-id })
      reward-data
      (begin
        ;; Validate claim eligibility
        (asserts! (is-eq (get participant reward-data) tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get verification-status reward-data) "verified") ERR-NOT-AUTHORIZED)
        (asserts! (not (get claimed reward-data)) ERR-ALREADY-CLAIMED)
        (asserts! (< current-time (get expiry-date reward-data)) ERR-REWARD-EXPIRED)
        
        ;; Check community pool has sufficient balance
        (asserts! (>= (var-get community-pool-balance) (get reward-amount reward-data)) ERR-INSUFFICIENT-BALANCE)
        
        ;; Update reward as claimed
        (map-set RewardActivities
          { reward-id: reward-id }
          (merge reward-data { claimed: true })
        )
        
        ;; Update user balance
        (let (
          (user-data (default-to 
            { balance: u0, total-earned: u0, total-spent: u0, last-activity: u0, 
              loyalty-level: u1, eco-contributions: u0, maintenance-count: u0, education-completions: u0 }
            (map-get? UserRewardBalances { user: tx-sender })))
          (new-balance (+ (get balance user-data) (get reward-amount reward-data)))
          (new-total-earned (+ (get total-earned user-data) (get reward-amount reward-data)))
          (new-loyalty-level (calculate-loyalty-level new-total-earned))
        )
          (map-set UserRewardBalances
            { user: tx-sender }
            (merge user-data {
              balance: new-balance,
              total-earned: new-total-earned,
              loyalty-level: new-loyalty-level,
              last-activity: current-time
            })
          )
        )
        
        ;; Update global statistics
        (var-set community-pool-balance (- (var-get community-pool-balance) (get reward-amount reward-data)))
        (var-set total-tokens-distributed (+ (var-get total-tokens-distributed) (get reward-amount reward-data)))
        
        (ok (get reward-amount reward-data))
      )
      ERR-REWARD-NOT-FOUND
    )
  )
)

;; Campaign Management
(define-public (create-reward-campaign
  (campaign-name (string-ascii 100))
  (description (string-ascii 300))
  (campaign-type (string-ascii 30))
  (duration-days uint)
  (budget uint)
  (target-activities (list 10 (string-ascii 30)))
)
  (let (
    (campaign-id (var-get next-campaign-id))
    (current-time (get-current-time))
    (end-date (+ current-time (* duration-days u144))) ;; Approximate blocks per day
  )
    ;; Only contract owner can create campaigns
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (asserts! (>= (var-get community-pool-balance) budget) ERR-INSUFFICIENT-BALANCE)
    
    (map-set RewardCampaigns
      { campaign-id: campaign-id }
      {
        campaign-name: campaign-name,
        description: description,
        campaign-type: campaign-type,
        organizer: tx-sender,
        start-date: current-time,
        end-date: end-date,
        total-budget: budget,
        distributed-amount: u0,
        participant-count: u0,
        target-activities: target-activities,
        bonus-multipliers: (list u120 u110 u105), ;; 20%, 10%, 5% bonuses
        success-metrics: (list "participation" "completion" "quality" "impact" "retention"),
        is-active: true
      }
    )
    
    ;; Reserve budget from community pool
    (var-set community-pool-balance (- (var-get community-pool-balance) budget))
    (var-set next-campaign-id (+ campaign-id u1))
    
    (ok campaign-id)
  )
)

;; Query Functions
(define-read-only (get-user-balance (user principal))
  (map-get? UserRewardBalances { user: user })
)

(define-read-only (get-reward-activity (reward-id uint))
  (map-get? RewardActivities { reward-id: reward-id })
)

(define-read-only (get-maintenance-details (activity-id uint))
  (map-get? MaintenanceRewards { activity-id: activity-id })
)

(define-read-only (get-education-details (activity-id uint))
  (map-get? EducationRewards { activity-id: activity-id })
)

(define-read-only (get-eco-transport-details (activity-id uint))
  (map-get? EcoTransportRewards { activity-id: activity-id })
)

(define-read-only (get-campaign-info (campaign-id uint))
  (map-get? RewardCampaigns { campaign-id: campaign-id })
)

(define-read-only (get-system-stats)
  {
    total-tokens-distributed: (var-get total-tokens-distributed),
    total-participants: (var-get total-participants),
    community-pool-balance: (var-get community-pool-balance),
    eco-impact-score: (var-get eco-impact-score),
    next-reward-id: (var-get next-reward-id),
    next-campaign-id: (var-get next-campaign-id)
  }
)

(define-read-only (get-loyalty-rewards (loyalty-level uint))
  (if (>= loyalty-level u5)
    { discount: u25, bonus-multiplier: u150, special-access: true }
    (if (>= loyalty-level u3)
      { discount: u15, bonus-multiplier: u125, special-access: true }
      { discount: u5, bonus-multiplier: u110, special-access: false }
    )
  )
)

;; title: alternative-transport-rewards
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

