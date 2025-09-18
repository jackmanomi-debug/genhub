;; Generator Registry - Rural Power Generator Management System
;; A comprehensive registry for tracking and managing community power generators

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u401))
(define-constant ERR-NOT-FOUND (err u404))
(define-constant ERR-INVALID-DATA (err u400))
(define-constant ERR-ALREADY-EXISTS (err u409))
(define-constant ERR-GENERATOR-INACTIVE (err u410))

;; Generator status constants
(define-constant STATUS-PENDING "pending")
(define-constant STATUS-ACTIVE "active")
(define-constant STATUS-MAINTENANCE "maintenance")
(define-constant STATUS-DECOMMISSIONED "decommissioned")

;; Generator type constants
(define-constant TYPE-SOLAR "solar")
(define-constant TYPE-WIND "wind")
(define-constant TYPE-HYDRO "hydro")
(define-constant TYPE-BIOMASS "biomass")
(define-constant TYPE-DIESEL "diesel")

;; Data Variables
(define-data-var generator-counter uint u0)
(define-data-var total-capacity uint u0)
(define-data-var active-generators uint u0)
(define-data-var total-energy-generated uint u0)

;; Data Maps

;; Main generator registry
(define-map generators
  uint
  {
    owner: principal,
    location: (string-ascii 200),
    generator-type: (string-ascii 20),
    capacity-kw: uint,
    installation-date: uint,
    status: (string-ascii 20),
    community: (string-ascii 100),
    specifications: (string-ascii 500),
    installer: (string-ascii 100),
    warranty-expiry: uint,
    last-maintenance: uint,
    maintenance-interval: uint,
    total-runtime-hours: uint,
    energy-produced-kwh: uint,
    is-certified: bool
  }
)

;; Generator operational data
(define-map generator-operations
  uint
  {
    current-output-kw: uint,
    efficiency-percentage: uint,
    fuel-consumption-rate: uint,
    last-service-date: uint,
    next-service-due: uint,
    operational-status: (string-ascii 20),
    downtime-hours: uint,
    maintenance-cost: uint
  }
)

;; Community benefits tracking
(define-map community-benefits
  { generator-id: uint, community: (string-ascii 100) }
  {
    households-served: uint,
    monthly-energy-kwh: uint,
    cost-savings: uint,
    jobs-created: uint,
    co2-offset-tons: uint,
    reliability-percentage: uint
  }
)

;; Generator certification records
(define-map certifications
  uint
  {
    certifying-body: (string-ascii 100),
    certificate-number: (string-ascii 50),
    issue-date: uint,
    expiry-date: uint,
    certification-type: (string-ascii 50),
    compliance-standards: (string-ascii 200)
  }
)

;; Energy production tracking
(define-map energy-production
  { generator-id: uint, period: uint }
  {
    energy-kwh: uint,
    runtime-hours: uint,
    fuel-consumed: uint,
    maintenance-costs: uint,
    revenue-generated: uint
  }
)

;; Public Functions

;; Register a new generator
(define-public (register-generator
    (location (string-ascii 200))
    (generator-type (string-ascii 20))
    (capacity-kw uint)
    (community (string-ascii 100))
    (specifications (string-ascii 500))
    (installer (string-ascii 100))
    (warranty-months uint)
    (maintenance-interval-days uint)
  )
  (let
    (
      (generator-id (+ (var-get generator-counter) u1))
      (warranty-expiry (+ u1 (* warranty-months u720))) ;; ~30 days per month
    )
    (asserts! (> capacity-kw u0) ERR-INVALID-DATA)
    (asserts! (> maintenance-interval-days u0) ERR-INVALID-DATA)
    
    (map-set generators generator-id {
      owner: tx-sender,
      location: location,
      generator-type: generator-type,
      capacity-kw: capacity-kw,
      installation-date: u1,
      status: STATUS-PENDING,
      community: community,
      specifications: specifications,
      installer: installer,
      warranty-expiry: warranty-expiry,
      last-maintenance: u1,
      maintenance-interval: maintenance-interval-days,
      total-runtime-hours: u0,
      energy-produced-kwh: u0,
      is-certified: false
    })
    
    ;; Initialize operational data
    (map-set generator-operations generator-id {
      current-output-kw: u0,
      efficiency-percentage: u85, ;; Default 85% efficiency
      fuel-consumption-rate: u0,
      last-service-date: u1,
      next-service-due: (+ u1 maintenance-interval-days),
      operational-status: STATUS-PENDING,
      downtime-hours: u0,
      maintenance-cost: u0
    })
    
    (var-set generator-counter generator-id)
    (var-set total-capacity (+ (var-get total-capacity) capacity-kw))
    
    (ok generator-id)
  )
)

;; Update generator status
(define-public (update-generator-status (generator-id uint) (new-status (string-ascii 20)))
  (let
    (
      (generator-data (unwrap! (map-get? generators generator-id) ERR-NOT-FOUND))
      (current-status (get status generator-data))
    )
    (asserts! (or (is-eq tx-sender (get owner generator-data)) (is-eq tx-sender CONTRACT-OWNER)) ERR-UNAUTHORIZED)
    
    ;; Update active generator count
    (if (and (is-eq current-status STATUS-PENDING) (is-eq new-status STATUS-ACTIVE))
      (var-set active-generators (+ (var-get active-generators) u1))
      true)
    
    (if (and (is-eq current-status STATUS-ACTIVE) (not (is-eq new-status STATUS-ACTIVE)))
      (var-set active-generators (- (var-get active-generators) u1))
      true)
    
    (map-set generators generator-id (merge generator-data { status: new-status }))
    
    (ok new-status)
  )
)

;; Update energy production data
(define-public (update-energy-production
    (generator-id uint)
    (period uint)
    (energy-kwh uint)
    (runtime-hours uint)
    (fuel-consumed uint)
  )
  (let
    (
      (generator-data (unwrap! (map-get? generators generator-id) ERR-NOT-FOUND))
    )
    (asserts! (or (is-eq tx-sender (get owner generator-data)) (is-eq tx-sender CONTRACT-OWNER)) ERR-UNAUTHORIZED)
    (asserts! (is-eq (get status generator-data) STATUS-ACTIVE) ERR-GENERATOR-INACTIVE)
    
    (map-set energy-production { generator-id: generator-id, period: period } {
      energy-kwh: energy-kwh,
      runtime-hours: runtime-hours,
      fuel-consumed: fuel-consumed,
      maintenance-costs: u0,
      revenue-generated: u0
    })
    
    ;; Update generator totals
    (map-set generators generator-id (merge generator-data {
      total-runtime-hours: (+ (get total-runtime-hours generator-data) runtime-hours),
      energy-produced-kwh: (+ (get energy-produced-kwh generator-data) energy-kwh)
    }))
    
    (var-set total-energy-generated (+ (var-get total-energy-generated) energy-kwh))
    (ok energy-kwh)
  )
)

;; Record community benefits
(define-public (record-community-benefits
    (generator-id uint)
    (community (string-ascii 100))
    (households-served uint)
    (monthly-energy-kwh uint)
    (cost-savings uint)
    (jobs-created uint)
    (co2-offset-tons uint)
  )
  (let
    (
      (generator-data (unwrap! (map-get? generators generator-id) ERR-NOT-FOUND))
    )
    (asserts! (or (is-eq tx-sender (get owner generator-data)) (is-eq tx-sender CONTRACT-OWNER)) ERR-UNAUTHORIZED)
    
    (map-set community-benefits { generator-id: generator-id, community: community } {
      households-served: households-served,
      monthly-energy-kwh: monthly-energy-kwh,
      cost-savings: cost-savings,
      jobs-created: jobs-created,
      co2-offset-tons: co2-offset-tons,
      reliability-percentage: u95 ;; Default reliability
    })
    
    (ok households-served)
  )
)

;; Certify generator
(define-public (certify-generator
    (generator-id uint)
    (certifying-body (string-ascii 100))
    (certificate-number (string-ascii 50))
    (certification-type (string-ascii 50))
    (validity-months uint)
    (compliance-standards (string-ascii 200))
  )
  (let
    (
      (generator-data (unwrap! (map-get? generators generator-id) ERR-NOT-FOUND))
      (expiry-date (+ u1 (* validity-months u720)))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    
    (map-set certifications generator-id {
      certifying-body: certifying-body,
      certificate-number: certificate-number,
      issue-date: u1,
      expiry-date: expiry-date,
      certification-type: certification-type,
      compliance-standards: compliance-standards
    })
    
    ;; Mark generator as certified
    (map-set generators generator-id (merge generator-data { is-certified: true }))
    
    (ok generator-id)
  )
)

;; Transfer generator ownership
(define-public (transfer-ownership (generator-id uint) (new-owner principal))
  (let
    (
      (generator-data (unwrap! (map-get? generators generator-id) ERR-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get owner generator-data)) ERR-UNAUTHORIZED)
    
    (map-set generators generator-id (merge generator-data { owner: new-owner }))
    
    (ok new-owner)
  )
)

;; Read-only Functions

;; Get generator information
(define-read-only (get-generator (generator-id uint))
  (map-get? generators generator-id)
)

;; Get generator operational data
(define-read-only (get-generator-operations (generator-id uint))
  (map-get? generator-operations generator-id)
)

;; Get community benefits
(define-read-only (get-community-benefits (generator-id uint) (community (string-ascii 100)))
  (map-get? community-benefits { generator-id: generator-id, community: community })
)

;; Get certification info
(define-read-only (get-certification (generator-id uint))
  (map-get? certifications generator-id)
)

;; Get energy production for period
(define-read-only (get-energy-production (generator-id uint) (period uint))
  (map-get? energy-production { generator-id: generator-id, period: period })
)

;; Get registry statistics
(define-read-only (get-registry-stats)
  {
    total-generators: (var-get generator-counter),
    active-generators: (var-get active-generators),
    total-capacity-kw: (var-get total-capacity),
    total-energy-generated-kwh: (var-get total-energy-generated)
  }
)

;; Get generators by type
(define-read-only (get-generators-by-type (generator-type (string-ascii 20)))
  ;; This would require iteration in a real implementation
  ;; Returning a simplified result for demonstration
  { type: generator-type, count: u1 }
)

;; Calculate generator efficiency
(define-read-only (calculate-efficiency (generator-id uint))
  (match (map-get? generators generator-id)
    generator-data 
    (let
      (
        (capacity (get capacity-kw generator-data))
        (runtime-hours (get total-runtime-hours generator-data))
        (energy-produced (get energy-produced-kwh generator-data))
        (theoretical-max (if (> runtime-hours u0) (* capacity runtime-hours) u1))
      )
      (if (> theoretical-max u0) 
        (/ (* energy-produced u100) theoretical-max)
        u0)
    )
    u0
  )
)
