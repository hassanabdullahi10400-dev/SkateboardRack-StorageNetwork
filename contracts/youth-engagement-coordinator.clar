;; Youth Engagement Coordinator Smart Contract
;; Community and cultural program management for skateboarding culture and alternative transportation
;; Manages youth programs, educational workshops, events, and community engagement metrics

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u300))
(define-constant ERR-PROGRAM-NOT-FOUND (err u301))
(define-constant ERR-INVALID-PROGRAM-ID (err u302))
(define-constant ERR-PROGRAM-FULL (err u303))
(define-constant ERR-ALREADY-REGISTERED (err u304))
(define-constant ERR-REGISTRATION-CLOSED (err u305))
(define-constant ERR-EVENT-NOT-FOUND (err u306))
(define-constant ERR-WORKSHOP-NOT-FOUND (err u307))
(define-constant ERR-INVALID-DATE (err u308))
(define-constant ERR-INVALID-CAPACITY (err u309))
(define-constant ERR-MENTOR-NOT-FOUND (err u310))
(define-constant MAX-PROGRAM-CAPACITY u100)
(define-constant MIN-AGE u12)
(define-constant MAX-AGE u25)
(define-constant WORKSHOP-DURATION u4) ;; 4 hours standard

;; Data Variables
(define-data-var next-program-id uint u1)
(define-data-var next-event-id uint u1)
(define-data-var next-workshop-id uint u1)
(define-data-var total-participants uint u0)
(define-data-var active-programs uint u0)
(define-data-var completed-workshops uint u0)
(define-data-var community-engagement-score uint u0)

;; Data Maps
(define-map YouthPrograms
  { program-id: uint }
  {
    program-name: (string-ascii 100),
    description: (string-ascii 300),
    program-type: (string-ascii 50),
    capacity: uint,
    current-participants: uint,
    age-range-min: uint,
    age-range-max: uint,
    duration-weeks: uint,
    skill-level: (string-ascii 20),
    location: (string-ascii 100),
    coordinator: principal,
    start-date: uint,
    end-date: uint,
    registration-open: bool,
    status: (string-ascii 20),
    created-at: uint
  }
)

(define-map ProgramParticipants
  { program-id: uint, participant: principal }
  {
    participant-name: (string-ascii 50),
    age: uint,
    skill-level: (string-ascii 20),
    emergency-contact: (string-ascii 100),
    registration-date: uint,
    attendance-count: uint,
    completion-status: (string-ascii 20),
    certification-earned: (optional (string-ascii 50)),
    mentor-assigned: (optional principal)
  }
)

(define-map CommunityEvents
  { event-id: uint }
  {
    event-name: (string-ascii 100),
    description: (string-ascii 300),
    event-type: (string-ascii 50),
    location: (string-ascii 100),
    organizer: principal,
    event-date: uint,
    start-time: uint,
    duration: uint,
    capacity: uint,
    current-attendees: uint,
    entry-fee: uint,
    skill-requirements: (string-ascii 50),
    equipment-provided: bool,
    safety-requirements: (list 10 (string-ascii 50)),
    status: (string-ascii 20),
    weather-dependent: bool
  }
)

(define-map EducationalWorkshops
  { workshop-id: uint }
  {
    workshop-title: (string-ascii 100),
    topic: (string-ascii 50),
    description: (string-ascii 300),
    instructor: principal,
    instructor-credentials: (string-ascii 100),
    workshop-date: uint,
    duration-hours: uint,
    capacity: uint,
    current-registrations: uint,
    skill-level: (string-ascii 20),
    materials-needed: (list 10 (string-ascii 30)),
    certification-offered: bool,
    workshop-fee: uint,
    location: (string-ascii 100),
    status: (string-ascii 20)
  }
)

(define-map YouthMentors
  { mentor-id: principal }
  {
    mentor-name: (string-ascii 50),
    expertise-areas: (list 5 (string-ascii 30)),
    experience-years: uint,
    certification-level: uint,
    contact-info: (string-ascii 100),
    availability-schedule: (string-ascii 100),
    mentees-current: (list 10 principal),
    mentees-graduated: uint,
    rating-average: uint,
    is-active: bool,
    background-verified: bool
  }
)

(define-map CommunityMetrics
  { metric-id: (string-ascii 30) }
  {
    metric-value: uint,
    last-updated: uint,
    trend-direction: (string-ascii 10),
    target-value: uint,
    measurement-period: (string-ascii 20)
  }
)

(define-map SkateboardingCulture
  { culture-id: uint }
  {
    initiative-name: (string-ascii 100),
    culture-aspect: (string-ascii 50),
    description: (string-ascii 300),
    target-demographic: (string-ascii 50),
    organizer: principal,
    start-date: uint,
    duration-months: uint,
    budget-allocated: uint,
    participants-reached: uint,
    success-metrics: (list 5 (string-ascii 50)),
    community-impact: uint,
    status: (string-ascii 20)
  }
)

;; Authorization Functions
(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

(define-private (is-program-coordinator (program-id uint))
  (match (map-get? YouthPrograms { program-id: program-id })
    program-data (is-eq tx-sender (get coordinator program-data))
    false
  )
)

(define-private (is-mentor (user principal))
  (is-some (map-get? YouthMentors { mentor-id: user }))
)

(define-private (is-authorized-for-program (program-id uint))
  (or (is-contract-owner) (is-program-coordinator program-id) (is-mentor tx-sender))
)

;; Validation Functions
(define-private (validate-age (age uint))
  (and (>= age MIN-AGE) (<= age MAX-AGE))
)

(define-private (validate-capacity (capacity uint))
  (and (> capacity u0) (<= capacity MAX-PROGRAM-CAPACITY))
)

(define-private (validate-date (date uint))
  (> date (get-current-time))
)

(define-private (validate-program-exists (program-id uint))
  (is-some (map-get? YouthPrograms { program-id: program-id }))
)

;; Utility Functions
(define-private (get-current-time)
  stacks-block-height
)

(define-private (calculate-engagement-score)
  ;; Simplified engagement calculation
  (let (
    (active-prog-count (var-get active-programs))
    (total-part-count (var-get total-participants))
    (completed-work-count (var-get completed-workshops))
  )
    (+ (* active-prog-count u10) (* total-part-count u2) (* completed-work-count u5))
  )
)

(define-private (is-program-full (program-id uint))
  (match (map-get? YouthPrograms { program-id: program-id })
    program-data
    (>= (get current-participants program-data) (get capacity program-data))
    true
  )
)

;; Youth Program Management
(define-public (create-youth-program
  (program-name (string-ascii 100))
  (description (string-ascii 300))
  (program-type (string-ascii 50))
  (capacity uint)
  (age-min uint)
  (age-max uint)
  (duration-weeks uint)
  (skill-level (string-ascii 20))
  (location (string-ascii 100))
  (start-date uint)
)
  (let (
    (program-id (var-get next-program-id))
    (current-time (get-current-time))
    (end-date (+ start-date (* duration-weeks u168))) ;; weeks to block-height
  )
    ;; Validate inputs
    (asserts! (validate-capacity capacity) ERR-INVALID-CAPACITY)
    (asserts! (validate-age age-min) ERR-INVALID-DATE)
    (asserts! (validate-age age-max) ERR-INVALID-DATE)
    (asserts! (validate-date start-date) ERR-INVALID-DATE)
    (asserts! (<= age-min age-max) ERR-INVALID-DATE)
    
    ;; Create program
    (map-set YouthPrograms
      { program-id: program-id }
      {
        program-name: program-name,
        description: description,
        program-type: program-type,
        capacity: capacity,
        current-participants: u0,
        age-range-min: age-min,
        age-range-max: age-max,
        duration-weeks: duration-weeks,
        skill-level: skill-level,
        location: location,
        coordinator: tx-sender,
        start-date: start-date,
        end-date: end-date,
        registration-open: true,
        status: "active",
        created-at: current-time
      }
    )
    
    ;; Update counters
    (var-set next-program-id (+ program-id u1))
    (var-set active-programs (+ (var-get active-programs) u1))
    
    ;; Update engagement score
    (var-set community-engagement-score (calculate-engagement-score))
    
    (ok program-id)
  )
)

(define-public (register-for-program
  (program-id uint)
  (participant-name (string-ascii 50))
  (age uint)
  (skill-level (string-ascii 20))
  (emergency-contact (string-ascii 100))
)
  (let (
    (current-time (get-current-time))
  )
    ;; Validate inputs
    (asserts! (validate-program-exists program-id) ERR-PROGRAM-NOT-FOUND)
    (asserts! (validate-age age) ERR-INVALID-DATE)
    
    ;; Check program status and capacity
    (match (map-get? YouthPrograms { program-id: program-id })
      program-data
      (begin
        (asserts! (get registration-open program-data) ERR-REGISTRATION-CLOSED)
        (asserts! (not (is-program-full program-id)) ERR-PROGRAM-FULL)
        (asserts! (and (>= age (get age-range-min program-data)) 
                       (<= age (get age-range-max program-data))) ERR-INVALID-DATE)
        
        ;; Check if already registered
        (asserts! (is-none (map-get? ProgramParticipants { program-id: program-id, participant: tx-sender }))
                  ERR-ALREADY-REGISTERED)
        
        ;; Register participant
        (map-set ProgramParticipants
          { program-id: program-id, participant: tx-sender }
          {
            participant-name: participant-name,
            age: age,
            skill-level: skill-level,
            emergency-contact: emergency-contact,
            registration-date: current-time,
            attendance-count: u0,
            completion-status: "registered",
            certification-earned: none,
            mentor-assigned: none
          }
        )
        
        ;; Update program participant count
        (map-set YouthPrograms
          { program-id: program-id }
          (merge program-data {
            current-participants: (+ (get current-participants program-data) u1)
          })
        )
        
        ;; Update total participants counter
        (var-set total-participants (+ (var-get total-participants) u1))
        
        ;; Update engagement score
        (var-set community-engagement-score (calculate-engagement-score))
        
        (ok true)
      )
      ERR-PROGRAM-NOT-FOUND
    )
  )
)

;; Event Management
(define-public (create-community-event
  (event-name (string-ascii 100))
  (description (string-ascii 300))
  (event-type (string-ascii 50))
  (location (string-ascii 100))
  (event-date uint)
  (duration uint)
  (capacity uint)
  (entry-fee uint)
  (equipment-provided bool)
  (weather-dependent bool)
)
  (let (
    (event-id (var-get next-event-id))
  )
    ;; Validate inputs
    (asserts! (validate-date event-date) ERR-INVALID-DATE)
    (asserts! (validate-capacity capacity) ERR-INVALID-CAPACITY)
    
    ;; Create event
    (map-set CommunityEvents
      { event-id: event-id }
      {
        event-name: event-name,
        description: description,
        event-type: event-type,
        location: location,
        organizer: tx-sender,
        event-date: event-date,
        start-time: event-date,
        duration: duration,
        capacity: capacity,
        current-attendees: u0,
        entry-fee: entry-fee,
        skill-requirements: "all-levels",
        equipment-provided: equipment-provided,
        safety-requirements: (list "helmet" "pads"),
        status: "scheduled",
        weather-dependent: weather-dependent
      }
    )
    
    ;; Update event ID counter
    (var-set next-event-id (+ event-id u1))
    
    (ok event-id)
  )
)

;; Workshop Management
(define-public (create-workshop
  (workshop-title (string-ascii 100))
  (topic (string-ascii 50))
  (description (string-ascii 300))
  (instructor-credentials (string-ascii 100))
  (workshop-date uint)
  (capacity uint)
  (certification-offered bool)
  (workshop-fee uint)
  (location (string-ascii 100))
)
  (let (
    (workshop-id (var-get next-workshop-id))
  )
    ;; Validate inputs
    (asserts! (validate-date workshop-date) ERR-INVALID-DATE)
    (asserts! (validate-capacity capacity) ERR-INVALID-CAPACITY)
    
    ;; Create workshop
    (map-set EducationalWorkshops
      { workshop-id: workshop-id }
      {
        workshop-title: workshop-title,
        topic: topic,
        description: description,
        instructor: tx-sender,
        instructor-credentials: instructor-credentials,
        workshop-date: workshop-date,
        duration-hours: WORKSHOP-DURATION,
        capacity: capacity,
        current-registrations: u0,
        skill-level: "beginner",
        materials-needed: (list "skateboard" "safety-gear"),
        certification-offered: certification-offered,
        workshop-fee: workshop-fee,
        location: location,
        status: "scheduled"
      }
    )
    
    ;; Update workshop ID counter
    (var-set next-workshop-id (+ workshop-id u1))
    
    (ok workshop-id)
  )
)

;; Mentor System
(define-public (register-mentor
  (mentor-name (string-ascii 50))
  (expertise-areas (list 5 (string-ascii 30)))
  (experience-years uint)
  (certification-level uint)
  (contact-info (string-ascii 100))
  (availability-schedule (string-ascii 100))
)
  (begin
    ;; Only contract owner can register mentors initially
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    
    (map-set YouthMentors
      { mentor-id: tx-sender }
      {
        mentor-name: mentor-name,
        expertise-areas: expertise-areas,
        experience-years: experience-years,
        certification-level: certification-level,
        contact-info: contact-info,
        availability-schedule: availability-schedule,
        mentees-current: (list),
        mentees-graduated: u0,
        rating-average: u5, ;; Start with neutral rating
        is-active: true,
        background-verified: false
      }
    )
    
    (ok true)
  )
)

(define-public (assign-mentor
  (program-id uint)
  (participant principal)
  (mentor-id principal)
)
  (begin
    (asserts! (is-authorized-for-program program-id) ERR-NOT-AUTHORIZED)
    
    ;; Verify mentor exists and is active
    (match (map-get? YouthMentors { mentor-id: mentor-id })
      mentor-data
      (begin
        (asserts! (get is-active mentor-data) ERR-MENTOR-NOT-FOUND)
        
        ;; Update participant record
        (match (map-get? ProgramParticipants { program-id: program-id, participant: participant })
          participant-data
          (begin
            (map-set ProgramParticipants
              { program-id: program-id, participant: participant }
              (merge participant-data {
                mentor-assigned: (some mentor-id)
              })
            )
            (ok true)
          )
          ERR-PROGRAM-NOT-FOUND
        )
      )
      ERR-MENTOR-NOT-FOUND
    )
  )
)

;; Culture and Advocacy Functions
(define-public (launch-culture-initiative
  (initiative-name (string-ascii 100))
  (culture-aspect (string-ascii 50))
  (description (string-ascii 300))
  (target-demographic (string-ascii 50))
  (duration-months uint)
  (budget-allocated uint)
)
  (let (
    (culture-id (var-get next-program-id)) ;; Reuse counter for simplicity
    (current-time (get-current-time))
  )
    (map-set SkateboardingCulture
      { culture-id: culture-id }
      {
        initiative-name: initiative-name,
        culture-aspect: culture-aspect,
        description: description,
        target-demographic: target-demographic,
        organizer: tx-sender,
        start-date: current-time,
        duration-months: duration-months,
        budget-allocated: budget-allocated,
        participants-reached: u0,
        success-metrics: (list "participation" "engagement" "retention" "satisfaction" "impact"),
        community-impact: u0,
        status: "active"
      }
    )
    
    (ok culture-id)
  )
)

;; Progress Tracking
(define-public (update-attendance
  (program-id uint)
  (participant principal)
)
  (begin
    (asserts! (is-authorized-for-program program-id) ERR-NOT-AUTHORIZED)
    
    (match (map-get? ProgramParticipants { program-id: program-id, participant: participant })
      participant-data
      (begin
        (map-set ProgramParticipants
          { program-id: program-id, participant: participant }
          (merge participant-data {
            attendance-count: (+ (get attendance-count participant-data) u1)
          })
        )
        (ok true)
      )
      ERR-PROGRAM-NOT-FOUND
    )
  )
)

(define-public (complete-program
  (program-id uint)
  (participant principal)
  (certification (optional (string-ascii 50)))
)
  (begin
    (asserts! (is-authorized-for-program program-id) ERR-NOT-AUTHORIZED)
    
    (match (map-get? ProgramParticipants { program-id: program-id, participant: participant })
      participant-data
      (begin
        (map-set ProgramParticipants
          { program-id: program-id, participant: participant }
          (merge participant-data {
            completion-status: "completed",
            certification-earned: certification
          })
        )
        
        ;; Update completed workshops counter if applicable
        (var-set completed-workshops (+ (var-get completed-workshops) u1))
        
        ;; Update engagement score
        (var-set community-engagement-score (calculate-engagement-score))
        
        (ok true)
      )
      ERR-PROGRAM-NOT-FOUND
    )
  )
)

;; Query Functions
(define-read-only (get-program-info (program-id uint))
  (map-get? YouthPrograms { program-id: program-id })
)

(define-read-only (get-participant-info (program-id uint) (participant principal))
  (map-get? ProgramParticipants { program-id: program-id, participant: participant })
)

(define-read-only (get-event-info (event-id uint))
  (map-get? CommunityEvents { event-id: event-id })
)

(define-read-only (get-workshop-info (workshop-id uint))
  (map-get? EducationalWorkshops { workshop-id: workshop-id })
)

(define-read-only (get-mentor-info (mentor-id principal))
  (map-get? YouthMentors { mentor-id: mentor-id })
)

(define-read-only (get-culture-initiative (culture-id uint))
  (map-get? SkateboardingCulture { culture-id: culture-id })
)

(define-read-only (get-community-stats)
  {
    total-participants: (var-get total-participants),
    active-programs: (var-get active-programs),
    completed-workshops: (var-get completed-workshops),
    engagement-score: (var-get community-engagement-score),
    next-program-id: (var-get next-program-id),
    next-event-id: (var-get next-event-id),
    next-workshop-id: (var-get next-workshop-id)
  }
)

(define-read-only (get-engagement-metrics)
  (calculate-engagement-score)
)

;; title: youth-engagement-coordinator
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

