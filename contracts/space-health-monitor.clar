;; Space Health Monitor Contract
;; Monitors astronaut health under artificial gravity conditions
;; Tracks bone density, muscle mass, and adaptation success

;; Constants
(define-constant ERR_UNAUTHORIZED (err u401))
(define-constant ERR_NOT_FOUND (err u404))
(define-constant ERR_INVALID_INPUT (err u400))
(define-constant ERR_HEALTH_CRITICAL (err u508))
(define-constant ERR_ADAPTATION_FAILED (err u422))
(define-constant ERR_MONITORING_DISABLED (err u503))

(define-constant CONTRACT_OWNER tx-sender)
(define-constant MIN_BONE_DENSITY u70) ;; Minimum acceptable bone density %
(define-constant MIN_MUSCLE_MASS u80) ;; Minimum acceptable muscle mass %
(define-constant CRITICAL_HEALTH_THRESHOLD u60) ;; Critical health score
(define-constant ADAPTATION_PERIOD_BLOCKS u2160) ;; ~15 days adaptation period
(define-constant MAX_GRAVITY_EXPOSURE_HOURS u2400) ;; 100 days max continuous exposure

;; Data Variables
(define-data-var total-crew-members uint u0)
(define-data-var active-monitoring-sessions uint u0)
(define-data-var health-alerts-count uint u0)
(define-data-var system-health-rating uint u95)

;; Data Maps
(define-map crew-health-profiles
  { crew-member-id: uint }
  {
    crew-name: (string-ascii 50),
    age: uint,
    baseline-bone-density: uint,
    baseline-muscle-mass: uint,
    current-bone-density: uint,
    current-muscle-mass: uint,
    gravity-adaptation-score: uint,
    total-gravity-exposure-hours: uint,
    health-status: (string-ascii 20),
    last-health-check: uint,
    medical-clearance: bool
  }
)

(define-map gravity-adaptation-tracking
  { adaptation-id: uint }
  {
    crew-member-id: uint,
    habitat-id: uint,
    adaptation-start-block: uint,
    gravity-level-exposure: uint,
    adaptation-phase: (string-ascii 20),
    motion-sickness-level: uint,
    balance-performance: uint,
    cognitive-function-score: uint,
    adaptation-success-rate: uint,
    intervention-required: bool
  }
)

(define-map bone-density-measurements
  { measurement-id: uint }
  {
    crew-member-id: uint,
    measurement-timestamp: uint,
    bone-density-percentage: uint,
    density-change-rate: int,
    affected-bone-regions: (list 5 (string-ascii 20)),
    measurement-method: (string-ascii 30),
    radiologist-notes: (string-ascii 100),
    intervention-recommended: bool
  }
)

(define-map muscle-mass-assessments
  { assessment-id: uint }
  {
    crew-member-id: uint,
    assessment-timestamp: uint,
    total-muscle-mass: uint,
    muscle-strength-index: uint,
    muscle-groups-affected: (list 8 (string-ascii 25)),
    assessment-method: (string-ascii 30),
    exercise-compliance: uint,
    physiotherapist-notes: (string-ascii 100)
  }
)

(define-map health-interventions
  { intervention-id: uint }
  {
    crew-member-id: uint,
    intervention-type: (string-ascii 30),
    intervention-timestamp: uint,
    gravity-level-adjustment: uint,
    exercise-protocol: (string-ascii 50),
    medication-prescribed: (string-ascii 40),
    expected-duration-blocks: uint,
    intervention-status: (string-ascii 20),
    effectiveness-rating: uint
  }
)

(define-map cardiovascular-monitoring
  { monitoring-id: uint }
  {
    crew-member-id: uint,
    heart-rate: uint,
    blood-pressure-systolic: uint,
    blood-pressure-diastolic: uint,
    cardiovascular-fitness: uint,
    orthostatic-tolerance: uint,
    monitoring-timestamp: uint,
    anomalies-detected: bool
  }
)

(define-map psychological-assessments
  { assessment-id: uint }
  {
    crew-member-id: uint,
    assessment-timestamp: uint,
    stress-level: uint,
    cognitive-performance: uint,
    mood-stability: uint,
    sleep-quality: uint,
    spatial-orientation: uint,
    psychological-support-needed: bool
  }
)

(define-map health-alerts
  { alert-id: uint }
  {
    crew-member-id: uint,
    alert-type: (string-ascii 30),
    severity-level: uint,
    alert-timestamp: uint,
    health-parameter: (string-ascii 40),
    current-value: uint,
    threshold-exceeded: uint,
    immediate-action-required: bool,
    alert-status: (string-ascii 20)
  }
)

;; Authorization Functions
(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT_OWNER)
)

(define-private (is-medical-personnel)
  ;; In production, this would check against a medical personnel registry
  (is-contract-owner)
)

(define-private (is-crew-member-registered (crew-member-id uint))
  (is-some (map-get? crew-health-profiles { crew-member-id: crew-member-id }))
)

;; Crew Registration and Profile Management
(define-public (register-crew-member
  (crew-name (string-ascii 50))
  (age uint)
  (baseline-bone-density uint)
  (baseline-muscle-mass uint))
  (let ((crew-member-id (+ (var-get total-crew-members) u1)))
    (asserts! (is-medical-personnel) ERR_UNAUTHORIZED)
    (asserts! (and (> age u18) (< age u70)) ERR_INVALID_INPUT)
    (asserts! (and (>= baseline-bone-density u70) (<= baseline-bone-density u100)) ERR_INVALID_INPUT)
    (asserts! (and (>= baseline-muscle-mass u80) (<= baseline-muscle-mass u100)) ERR_INVALID_INPUT)
    
    (map-set crew-health-profiles
      { crew-member-id: crew-member-id }
      {
        crew-name: crew-name,
        age: age,
        baseline-bone-density: baseline-bone-density,
        baseline-muscle-mass: baseline-muscle-mass,
        current-bone-density: baseline-bone-density,
        current-muscle-mass: baseline-muscle-mass,
        gravity-adaptation-score: u0,
        total-gravity-exposure-hours: u0,
        health-status: "healthy",
        last-health-check: block-height,
        medical-clearance: true
      }
    )
    
    (var-set total-crew-members crew-member-id)
    (ok crew-member-id)
  )
)

(define-public (start-gravity-adaptation-monitoring
  (crew-member-id uint)
  (habitat-id uint)
  (gravity-level uint))
  (let ((adaptation-id (+ (var-get active-monitoring-sessions) u1)))
    (asserts! (is-medical-personnel) ERR_UNAUTHORIZED)
    (asserts! (is-crew-member-registered crew-member-id) ERR_NOT_FOUND)
    (asserts! (and (>= gravity-level u10) (<= gravity-level u100)) ERR_INVALID_INPUT)
    
    (map-set gravity-adaptation-tracking
      { adaptation-id: adaptation-id }
      {
        crew-member-id: crew-member-id,
        habitat-id: habitat-id,
        adaptation-start-block: block-height,
        gravity-level-exposure: gravity-level,
        adaptation-phase: "initial",
        motion-sickness-level: u0,
        balance-performance: u50,
        cognitive-function-score: u100,
        adaptation-success-rate: u0,
        intervention-required: false
      }
    )
    
    (var-set active-monitoring-sessions adaptation-id)
    (ok adaptation-id)
  )
)

;; Health Measurement Functions
(define-public (record-bone-density-measurement
  (crew-member-id uint)
  (bone-density uint)
  (affected-regions (list 5 (string-ascii 20)))
  (measurement-method (string-ascii 30)))
  (let ((measurement-id (+ (var-get total-crew-members) u1000)))
    (asserts! (is-medical-personnel) ERR_UNAUTHORIZED)
    (asserts! (is-crew-member-registered crew-member-id) ERR_NOT_FOUND)
    (asserts! (<= bone-density u100) ERR_INVALID_INPUT)
    
    ;; Calculate density change rate
    (let ((baseline-density (get-baseline-bone-density crew-member-id))
          (density-change (- (to-int bone-density) (to-int baseline-density))))
      
      (map-set bone-density-measurements
        { measurement-id: measurement-id }
        {
          crew-member-id: crew-member-id,
          measurement-timestamp: block-height,
          bone-density-percentage: bone-density,
          density-change-rate: density-change,
          affected-bone-regions: affected-regions,
          measurement-method: measurement-method,
          radiologist-notes: "",
          intervention-recommended: (< bone-density MIN_BONE_DENSITY)
        }
      )
      
      ;; Update crew health profile
      (update-crew-bone-density crew-member-id bone-density)
      
      ;; Check for health alerts
      (if (< bone-density MIN_BONE_DENSITY)
        (create-health-alert crew-member-id "bone-density-low" u8 bone-density MIN_BONE_DENSITY)
        (ok measurement-id)
      )
    )
  )
)

(define-public (record-muscle-mass-assessment
  (crew-member-id uint)
  (muscle-mass uint)
  (strength-index uint)
  (muscle-groups (list 8 (string-ascii 25))))
  (let ((assessment-id (+ (var-get total-crew-members) u2000)))
    (asserts! (is-medical-personnel) ERR_UNAUTHORIZED)
    (asserts! (is-crew-member-registered crew-member-id) ERR_NOT_FOUND)
    (asserts! (<= muscle-mass u120) ERR_INVALID_INPUT) ;; Allow for muscle gain
    (asserts! (<= strength-index u150) ERR_INVALID_INPUT)
    
    (map-set muscle-mass-assessments
      { assessment-id: assessment-id }
      {
        crew-member-id: crew-member-id,
        assessment-timestamp: block-height,
        total-muscle-mass: muscle-mass,
        muscle-strength-index: strength-index,
        muscle-groups-affected: muscle-groups,
        assessment-method: "dexa-scan",
        exercise-compliance: u85, ;; Default compliance
        physiotherapist-notes: ""
      }
    )
    
    ;; Update crew health profile
    (update-crew-muscle-mass crew-member-id muscle-mass)
    
    ;; Check for health alerts
    (if (< muscle-mass MIN_MUSCLE_MASS)
      (create-health-alert crew-member-id "muscle-mass-low" u7 muscle-mass MIN_MUSCLE_MASS)
      (ok assessment-id)
    )
  )
)

;; Adaptation and Performance Monitoring
(define-public (update-adaptation-progress
  (adaptation-id uint)
  (motion-sickness uint)
  (balance-score uint)
  (cognitive-score uint))
  (begin
    (asserts! (is-medical-personnel) ERR_UNAUTHORIZED)
    (asserts! (<= motion-sickness u100) ERR_INVALID_INPUT)
    (asserts! (<= balance-score u100) ERR_INVALID_INPUT)
    (asserts! (<= cognitive-score u100) ERR_INVALID_INPUT)
    
    (match (map-get? gravity-adaptation-tracking { adaptation-id: adaptation-id })
      adaptation
      (let ((adaptation-phase (calculate-adaptation-phase 
                                (- block-height (get adaptation-start-block adaptation))))
            (success-rate (calculate-adaptation-success motion-sickness balance-score cognitive-score)))
        
        (map-set gravity-adaptation-tracking
          { adaptation-id: adaptation-id }
          (merge adaptation {
            adaptation-phase: adaptation-phase,
            motion-sickness-level: motion-sickness,
            balance-performance: balance-score,
            cognitive-function-score: cognitive-score,
            adaptation-success-rate: success-rate,
            intervention-required: (< success-rate u60)
          })
        )
        
        ;; Update crew adaptation score
        (update-crew-adaptation-score (get crew-member-id adaptation) success-rate)
        (ok true)
      )
      ERR_NOT_FOUND
    )
  )
)

;; Health Intervention Management
(define-public (prescribe-health-intervention
  (crew-member-id uint)
  (intervention-type (string-ascii 30))
  (gravity-adjustment uint)
  (exercise-protocol (string-ascii 50)))
  (let ((intervention-id (+ (var-get health-alerts-count) u1000)))
    (asserts! (is-medical-personnel) ERR_UNAUTHORIZED)
    (asserts! (is-crew-member-registered crew-member-id) ERR_NOT_FOUND)
    
    (map-set health-interventions
      { intervention-id: intervention-id }
      {
        crew-member-id: crew-member-id,
        intervention-type: intervention-type,
        intervention-timestamp: block-height,
        gravity-level-adjustment: gravity-adjustment,
        exercise-protocol: exercise-protocol,
        medication-prescribed: "none",
        expected-duration-blocks: u720, ;; 5 days default
        intervention-status: "active",
        effectiveness-rating: u0
      }
    )
    
    (ok intervention-id)
  )
)

;; Cardiovascular Monitoring
(define-public (record-cardiovascular-data
  (crew-member-id uint)
  (heart-rate uint)
  (bp-systolic uint)
  (bp-diastolic uint)
  (fitness-score uint))
  (let ((monitoring-id (+ (var-get total-crew-members) u3000)))
    (asserts! (is-medical-personnel) ERR_UNAUTHORIZED)
    (asserts! (is-crew-member-registered crew-member-id) ERR_NOT_FOUND)
    (asserts! (and (>= heart-rate u40) (<= heart-rate u200)) ERR_INVALID_INPUT)
    (asserts! (and (>= bp-systolic u80) (<= bp-systolic u200)) ERR_INVALID_INPUT)
    
    (let ((anomalies (or (> heart-rate u120) (> bp-systolic u140))))
      (map-set cardiovascular-monitoring
        { monitoring-id: monitoring-id }
        {
          crew-member-id: crew-member-id,
          heart-rate: heart-rate,
          blood-pressure-systolic: bp-systolic,
          blood-pressure-diastolic: bp-diastolic,
          cardiovascular-fitness: fitness-score,
          orthostatic-tolerance: u85, ;; Default value
          monitoring-timestamp: block-height,
          anomalies-detected: anomalies
        }
      )
      
      ;; Create alert if anomalies detected
      (if anomalies
        (create-health-alert crew-member-id "cardiovascular-anomaly" u6 heart-rate u120)
        (ok monitoring-id)
      )
    )
  )
)

;; Helper Functions
(define-private (get-baseline-bone-density (crew-member-id uint))
  (match (map-get? crew-health-profiles { crew-member-id: crew-member-id })
    profile (get baseline-bone-density profile)
    u100 ;; Default if not found
  )
)

(define-private (update-crew-bone-density (crew-member-id uint) (new-density uint))
  (match (map-get? crew-health-profiles { crew-member-id: crew-member-id })
    profile
    (map-set crew-health-profiles
      { crew-member-id: crew-member-id }
      (merge profile {
        current-bone-density: new-density,
        last-health-check: block-height
      })
    )
    false
  )
)

(define-private (update-crew-muscle-mass (crew-member-id uint) (new-mass uint))
  (match (map-get? crew-health-profiles { crew-member-id: crew-member-id })
    profile
    (map-set crew-health-profiles
      { crew-member-id: crew-member-id }
      (merge profile {
        current-muscle-mass: new-mass,
        last-health-check: block-height
      })
    )
    false
  )
)

(define-private (update-crew-adaptation-score (crew-member-id uint) (adaptation-score uint))
  (match (map-get? crew-health-profiles { crew-member-id: crew-member-id })
    profile
    (map-set crew-health-profiles
      { crew-member-id: crew-member-id }
      (merge profile { gravity-adaptation-score: adaptation-score })
    )
    false
  )
)

(define-private (calculate-adaptation-phase (blocks-elapsed uint))
  (if (< blocks-elapsed u720) "initial"
      (if (< blocks-elapsed u1440) "adjustment"
          (if (< blocks-elapsed ADAPTATION_PERIOD_BLOCKS) "stabilization"
              "adapted")))
)

(define-private (calculate-adaptation-success (motion-sickness uint) (balance uint) (cognitive uint))
  ;; Calculate overall adaptation success based on three metrics
  (let ((motion-score (if (< motion-sickness u30) u100 (- u100 motion-sickness)))
        (weighted-average (/ (+ (* motion-score u2) balance cognitive) u4)))
    weighted-average)
)

(define-private (create-health-alert 
  (crew-member-id uint) 
  (alert-type (string-ascii 30)) 
  (severity uint) 
  (current-value uint) 
  (threshold uint))
  (let ((alert-id (+ (var-get health-alerts-count) u1)))
    (map-set health-alerts
      { alert-id: alert-id }
      {
        crew-member-id: crew-member-id,
        alert-type: alert-type,
        severity-level: severity,
        alert-timestamp: block-height,
        health-parameter: alert-type,
        current-value: current-value,
        threshold-exceeded: threshold,
        immediate-action-required: (>= severity u8),
        alert-status: "active"
      }
    )
    
    (var-set health-alerts-count alert-id)
    (ok alert-id)
  )
)

;; Read-only Functions
(define-read-only (get-crew-health-profile (crew-member-id uint))
  (map-get? crew-health-profiles { crew-member-id: crew-member-id })
)

(define-read-only (get-adaptation-status (adaptation-id uint))
  (map-get? gravity-adaptation-tracking { adaptation-id: adaptation-id })
)

(define-read-only (get-bone-density-measurement (measurement-id uint))
  (map-get? bone-density-measurements { measurement-id: measurement-id })
)

(define-read-only (get-muscle-assessment (assessment-id uint))
  (map-get? muscle-mass-assessments { assessment-id: assessment-id })
)

(define-read-only (get-health-intervention (intervention-id uint))
  (map-get? health-interventions { intervention-id: intervention-id })
)

(define-read-only (get-cardiovascular-data (monitoring-id uint))
  (map-get? cardiovascular-monitoring { monitoring-id: monitoring-id })
)

(define-read-only (get-health-alert (alert-id uint))
  (map-get? health-alerts { alert-id: alert-id })
)

(define-read-only (get-monitoring-statistics)
  {
    total-crew-members: (var-get total-crew-members),
    active-monitoring-sessions: (var-get active-monitoring-sessions),
    health-alerts-count: (var-get health-alerts-count),
    system-health-rating: (var-get system-health-rating)
  }
)
