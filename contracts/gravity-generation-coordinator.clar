;; Gravity Generation Coordinator Contract
;; Coordinates artificial gravity generation systems in space habitats
;; Manages rotational mechanics, magnetic fields, and gravity effectiveness tracking

;; Constants
(define-constant ERR_UNAUTHORIZED (err u401))
(define-constant ERR_NOT_FOUND (err u404))
(define-constant ERR_INVALID_INPUT (err u400))
(define-constant ERR_SYSTEM_OFFLINE (err u503))
(define-constant ERR_SAFETY_VIOLATION (err u422))
(define-constant ERR_INSUFFICIENT_POWER (err u507))

(define-constant CONTRACT_OWNER tx-sender)
(define-constant MIN_GRAVITY_LEVEL u10) ;; 0.1G minimum
(define-constant MAX_GRAVITY_LEVEL u100) ;; 1.0G maximum
(define-constant MAX_ROTATION_RPM u10) ;; Maximum safe rotation speed
(define-constant MIN_MAGNETIC_FIELD u100) ;; Minimum magnetic field strength
(define-constant EMERGENCY_SHUTDOWN_THRESHOLD u300) ;; Emergency threshold

;; Data Variables
(define-data-var total-habitats uint u0)
(define-data-var active-gravity-systems uint u0)
(define-data-var emergency-mode bool false)
(define-data-var system-wide-efficiency uint u85)

;; Data Maps
(define-map habitat-systems
  { habitat-id: uint }
  {
    habitat-name: (string-ascii 50),
    location: (string-ascii 30),
    capacity: uint,
    current-population: uint,
    gravity-method: (string-ascii 20),
    target-gravity-level: uint,
    current-gravity-level: uint,
    status: (string-ascii 20),
    last-maintenance: uint,
    safety-rating: uint
  }
)

(define-map rotation-systems
  { system-id: uint }
  {
    habitat-id: uint,
    rotation-radius-meters: uint,
    current-rpm: uint,
    target-rpm: uint,
    angular-velocity: uint,
    centrifugal-force: uint,
    power-consumption: uint,
    vibration-level: uint,
    operational-status: (string-ascii 20)
  }
)

(define-map magnetic-field-generators
  { generator-id: uint }
  {
    habitat-id: uint,
    field-strength: uint,
    field-frequency: uint,
    coverage-area: uint,
    power-draw: uint,
    temperature: uint,
    efficiency-rating: uint,
    maintenance-due: uint,
    generator-status: (string-ascii 20)
  }
)

(define-map gravity-effectiveness
  { measurement-id: uint }
  {
    habitat-id: uint,
    measurement-timestamp: uint,
    measured-gravity-level: uint,
    gravity-uniformity: uint,
    crew-comfort-rating: uint,
    health-impact-score: uint,
    system-efficiency: uint,
    anomalies-detected: bool
  }
)

(define-map power-management
  { habitat-id: uint }
  {
    total-power-available: uint,
    gravity-system-consumption: uint,
    backup-power-available: uint,
    power-efficiency: uint,
    battery-backup-duration: uint,
    solar-panel-efficiency: uint,
    power-distribution-status: (string-ascii 20)
  }
)

(define-map crew-assignments
  { assignment-id: uint }
  {
    habitat-id: uint,
    crew-member-id: uint,
    role: (string-ascii 30),
    gravity-adaptation-level: uint,
    assignment-start: uint,
    assignment-duration: uint,
    health-monitoring-enabled: bool
  }
)

(define-map emergency-protocols
  { protocol-id: uint }
  {
    habitat-id: uint,
    protocol-type: (string-ascii 30),
    trigger-conditions: (string-ascii 100),
    response-actions: (string-ascii 150),
    activation-threshold: uint,
    last-activation: (optional uint),
    protocol-status: (string-ascii 20)
  }
)

;; Authorization Functions
(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT_OWNER)
)

(define-private (is-habitat-operator (habitat-id uint))
  (match (map-get? habitat-systems { habitat-id: habitat-id })
    habitat true
    false
  )
)

(define-private (is-system-operational (habitat-id uint))
  (match (map-get? habitat-systems { habitat-id: habitat-id })
    habitat (is-eq (get status habitat) "operational")
    false
  )
)

;; Habitat Management Functions
(define-public (register-habitat
  (habitat-name (string-ascii 50))
  (location (string-ascii 30))
  (capacity uint)
  (gravity-method (string-ascii 20)))
  (let ((habitat-id (+ (var-get total-habitats) u1)))
    (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
    (asserts! (> capacity u0) ERR_INVALID_INPUT)
    
    (map-set habitat-systems
      { habitat-id: habitat-id }
      {
        habitat-name: habitat-name,
        location: location,
        capacity: capacity,
        current-population: u0,
        gravity-method: gravity-method,
        target-gravity-level: u100, ;; Default to 1G
        current-gravity-level: u0,
        status: "initializing",
        last-maintenance: block-height,
        safety-rating: u100
      }
    )
    
    (var-set total-habitats habitat-id)
    (ok habitat-id)
  )
)

(define-public (initialize-gravity-system
  (habitat-id uint)
  (rotation-radius uint)
  (target-gravity uint)
  (power-allocation uint))
  (begin
    (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
    (asserts! (>= target-gravity MIN_GRAVITY_LEVEL) ERR_INVALID_INPUT)
    (asserts! (<= target-gravity MAX_GRAVITY_LEVEL) ERR_INVALID_INPUT)
    
    ;; Verify habitat exists
    (asserts! (is-some (map-get? habitat-systems { habitat-id: habitat-id })) ERR_NOT_FOUND)
    
    ;; Calculate optimal RPM for target gravity
    (let ((optimal-rpm (calculate-required-rpm rotation-radius target-gravity))
          (system-id (+ habitat-id u1000)))
      
      ;; Initialize rotation system
      (map-set rotation-systems
        { system-id: system-id }
        {
          habitat-id: habitat-id,
          rotation-radius-meters: rotation-radius,
          current-rpm: u0,
          target-rpm: optimal-rpm,
          angular-velocity: u0,
          centrifugal-force: u0,
          power-consumption: power-allocation,
          vibration-level: u0,
          operational-status: "standby"
        }
      )
      
      ;; Initialize power management
      (map-set power-management
        { habitat-id: habitat-id }
        {
          total-power-available: power-allocation,
          gravity-system-consumption: u0,
          backup-power-available: (/ power-allocation u2),
          power-efficiency: u90,
          battery-backup-duration: u720, ;; 12 hours
          solar-panel-efficiency: u85,
          power-distribution-status: "active"
        }
      )
      
      ;; Update habitat status
      (match (map-get? habitat-systems { habitat-id: habitat-id })
        habitat
        (map-set habitat-systems
          { habitat-id: habitat-id }
          (merge habitat {
            target-gravity-level: target-gravity,
            status: "ready"
          })
        )
        false
      )
      
      (ok system-id)
    )
  )
)

;; Gravity Control Functions
(define-public (start-gravity-generation (habitat-id uint))
  (begin
    (asserts! (is-system-operational habitat-id) ERR_SYSTEM_OFFLINE)
    (asserts! (not (var-get emergency-mode)) ERR_SAFETY_VIOLATION)
    
    (match (map-get? habitat-systems { habitat-id: habitat-id })
      habitat
      (if (is-eq (get status habitat) "ready")
        (begin
          ;; Start rotation system
          (start-rotation-system habitat-id)
          
          ;; Update habitat status
          (map-set habitat-systems
            { habitat-id: habitat-id }
            (merge habitat { status: "operational" })
          )
          
          ;; Increment active systems
          (var-set active-gravity-systems (+ (var-get active-gravity-systems) u1))
          (ok true)
        )
        ERR_INVALID_INPUT
      )
      ERR_NOT_FOUND
    )
  )
)

(define-public (adjust-gravity-level
  (habitat-id uint)
  (new-gravity-level uint))
  (begin
    (asserts! (>= new-gravity-level MIN_GRAVITY_LEVEL) ERR_INVALID_INPUT)
    (asserts! (<= new-gravity-level MAX_GRAVITY_LEVEL) ERR_INVALID_INPUT)
    
    (match (map-get? habitat-systems { habitat-id: habitat-id })
      habitat
      (if (is-eq (get status habitat) "operational")
        (begin
          ;; Calculate new rotation requirements
          (let ((system-id (+ habitat-id u1000))
                (rotation-radius (get-rotation-radius system-id))
                (new-rpm (calculate-required-rpm rotation-radius new-gravity-level)))
            
            ;; Validate safe RPM limits
            (asserts! (<= new-rpm MAX_ROTATION_RPM) ERR_SAFETY_VIOLATION)
            
            ;; Update rotation system
            (update-rotation-system system-id new-rpm)
            
            ;; Update habitat target gravity
            (map-set habitat-systems
              { habitat-id: habitat-id }
              (merge habitat { target-gravity-level: new-gravity-level })
            )
            
            (ok true)
          )
        )
        ERR_SYSTEM_OFFLINE
      )
      ERR_NOT_FOUND
    )
  )
)

;; Magnetic Field Management
(define-public (deploy-magnetic-generator
  (habitat-id uint)
  (field-strength uint)
  (coverage-area uint))
  (let ((generator-id (+ habitat-id u2000)))
    (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
    (asserts! (>= field-strength MIN_MAGNETIC_FIELD) ERR_INVALID_INPUT)
    
    (map-set magnetic-field-generators
      { generator-id: generator-id }
      {
        habitat-id: habitat-id,
        field-strength: field-strength,
        field-frequency: u50, ;; 50 Hz default
        coverage-area: coverage-area,
        power-draw: (* field-strength u10),
        temperature: u25, ;; 25C normal operating temp
        efficiency-rating: u88,
        maintenance-due: (+ block-height u4320), ;; ~30 days
        generator-status: "active"
      }
    )
    
    (ok generator-id)
  )
)

;; Monitoring and Measurement Functions
(define-public (record-gravity-measurement
  (habitat-id uint)
  (measured-gravity uint)
  (uniformity uint)
  (comfort-rating uint))
  (let ((measurement-id (+ (var-get total-habitats) u3000)))
    (asserts! (<= measured-gravity u120) ERR_INVALID_INPUT) ;; Allow 20% over 1G for measurements
    (asserts! (<= uniformity u100) ERR_INVALID_INPUT)
    (asserts! (<= comfort-rating u100) ERR_INVALID_INPUT)
    
    (map-set gravity-effectiveness
      { measurement-id: measurement-id }
      {
        habitat-id: habitat-id,
        measurement-timestamp: block-height,
        measured-gravity-level: measured-gravity,
        gravity-uniformity: uniformity,
        crew-comfort-rating: comfort-rating,
        health-impact-score: (calculate-health-impact measured-gravity uniformity),
        system-efficiency: (calculate-system-efficiency habitat-id),
        anomalies-detected: (< uniformity u80)
      }
    )
    
    ;; Update habitat current gravity level
    (match (map-get? habitat-systems { habitat-id: habitat-id })
      habitat
      (map-set habitat-systems
        { habitat-id: habitat-id }
        (merge habitat { current-gravity-level: measured-gravity })
      )
      false
    )
    
    (ok measurement-id)
  )
)

;; Emergency and Safety Functions
(define-public (emergency-shutdown (habitat-id uint))
  (match (map-get? habitat-systems { habitat-id: habitat-id })
    habitat
    (begin
      ;; Set emergency mode
      (var-set emergency-mode true)
      
      ;; Stop rotation system
      (emergency-stop-rotation habitat-id)
      
      ;; Update habitat status
      (map-set habitat-systems
        { habitat-id: habitat-id }
        (merge habitat { status: "emergency-shutdown" })
      )
      
      ;; Decrement active systems
      (var-set active-gravity-systems (- (var-get active-gravity-systems) u1))
      (ok true)
    )
    ERR_NOT_FOUND
  )
)

;; Helper Functions
(define-private (calculate-required-rpm (radius uint) (target-gravity uint))
  ;; Simplified calculation: RPM = sqrt(target-gravity * 981 / radius) * 9.55
  ;; Using approximation for blockchain computation
  (let ((base-calculation (/ (* target-gravity u981) radius)))
    (if (> base-calculation u900) u9 ;; Cap at safe maximum
        (if (> base-calculation u400) u6
            (if (> base-calculation u100) u3
                u1))) ;; Minimum safe rotation
  )
)

(define-private (start-rotation-system (habitat-id uint))
  (let ((system-id (+ habitat-id u1000)))
    (match (map-get? rotation-systems { system-id: system-id })
      system
      (map-set rotation-systems
        { system-id: system-id }
        (merge system {
          current-rpm: (get target-rpm system),
          operational-status: "active",
          power-consumption: (* (get target-rpm system) u100)
        })
      )
      false
    )
  )
)

(define-private (update-rotation-system (system-id uint) (new-rpm uint))
  (match (map-get? rotation-systems { system-id: system-id })
    system
    (map-set rotation-systems
      { system-id: system-id }
      (merge system {
        target-rpm: new-rpm,
        current-rpm: new-rpm,
        power-consumption: (* new-rpm u100)
      })
    )
    false
  )
)

(define-private (get-rotation-radius (system-id uint))
  (match (map-get? rotation-systems { system-id: system-id })
    system (get rotation-radius-meters system)
    u50 ;; Default radius if not found
  )
)

(define-private (calculate-health-impact (gravity uint) (uniformity uint))
  ;; Health impact score based on gravity level and uniformity
  (let ((gravity-score (if (and (>= gravity u90) (<= gravity u110)) u100 u70))
        (uniformity-score uniformity))
    (/ (+ gravity-score uniformity-score) u2)
  )
)

(define-private (calculate-system-efficiency (habitat-id uint))
  (match (map-get? power-management { habitat-id: habitat-id })
    power-info (get power-efficiency power-info)
    u85 ;; Default efficiency
  )
)

(define-private (emergency-stop-rotation (habitat-id uint))
  (let ((system-id (+ habitat-id u1000)))
    (match (map-get? rotation-systems { system-id: system-id })
      system
      (map-set rotation-systems
        { system-id: system-id }
        (merge system {
          current-rpm: u0,
          operational-status: "emergency-stopped",
          power-consumption: u0
        })
      )
      false
    )
  )
)

;; Read-only Functions
(define-read-only (get-habitat-info (habitat-id uint))
  (map-get? habitat-systems { habitat-id: habitat-id })
)

(define-read-only (get-rotation-system-status (system-id uint))
  (map-get? rotation-systems { system-id: system-id })
)

(define-read-only (get-magnetic-generator-info (generator-id uint))
  (map-get? magnetic-field-generators { generator-id: generator-id })
)

(define-read-only (get-gravity-effectiveness (measurement-id uint))
  (map-get? gravity-effectiveness { measurement-id: measurement-id })
)

(define-read-only (get-power-status (habitat-id uint))
  (map-get? power-management { habitat-id: habitat-id })
)

(define-read-only (get-system-statistics)
  {
    total-habitats: (var-get total-habitats),
    active-gravity-systems: (var-get active-gravity-systems),
    emergency-mode: (var-get emergency-mode),
    system-efficiency: (var-get system-wide-efficiency)
  }
)
