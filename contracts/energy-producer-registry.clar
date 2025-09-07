;; Energy Producer Registry
;; A comprehensive registry for renewable energy producers
;; Manages verification, certification, and production tracking

;; ===== CONSTANTS =====
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-producer-not-found (err u102))
(define-constant err-producer-already-exists (err u103))
(define-constant err-invalid-capacity (err u104))
(define-constant err-invalid-technology (err u105))
(define-constant err-verification-failed (err u106))
(define-constant err-already-verified (err u107))
(define-constant err-insufficient-production (err u108))
(define-constant err-invalid-period (err u109))
(define-constant err-unauthorized-verifier (err u110))

;; Technology types
(define-constant tech-solar "solar")
(define-constant tech-wind "wind")
(define-constant tech-hydro "hydro")
(define-constant tech-biomass "biomass")
(define-constant tech-geothermal "geothermal")
(define-constant tech-other "other")

;; Verification levels
(define-constant verification-pending u0)
(define-constant verification-basic u1)
(define-constant verification-advanced u2)
(define-constant verification-certified u3)

;; ===== DATA VARIABLES =====

;; Producer ID counter
(define-data-var producer-id-nonce uint u0)

;; Total registered capacity (in kW)
(define-data-var total-registered-capacity uint u0)

;; Total verified producers
(define-data-var total-verified-producers uint u0)

;; Registry status (active/paused)
(define-data-var registry-active bool true)

;; ===== DATA MAPS =====

;; Energy producer records
(define-map energy-producers
  uint ;; producer-id
  {
    owner: principal,
    facility-name: (string-ascii 128),
    technology-type: (string-ascii 16),
    installed-capacity: uint, ;; in kW
    location: (string-ascii 128),
    registration-date: uint,
    verification-level: uint,
    verified-by: (optional principal),
    verification-date: (optional uint),
    active: bool,
    total-production: uint, ;; cumulative MWh
    certifications: (list 5 (string-ascii 32))
  }
)

;; Principal to producer ID mapping
(define-map owner-to-producer principal uint)

;; Production records by period
(define-map production-records
  { producer-id: uint, period: uint } ;; period in YYYYMM format
  {
    energy-produced: uint, ;; in MWh
    verification-hash: (string-ascii 64),
    reported-date: uint,
    verified: bool,
    verified-by: (optional principal)
  }
)

;; Authorized verifiers
(define-map authorized-verifiers principal bool)

;; Producer statistics
(define-map producer-stats
  uint ;; producer-id
  {
    total-periods-reported: uint,
    average-monthly-production: uint,
    capacity-factor: uint, ;; percentage * 100
    last-report-period: uint,
    compliance-score: uint ;; percentage * 100
  }
)

;; Technology statistics
(define-map technology-stats
  (string-ascii 16) ;; technology type
  {
    producer-count: uint,
    total-capacity: uint,
    total-production: uint,
    average-capacity-factor: uint
  }
)

;; ===== PRIVATE FUNCTIONS =====

;; Check if caller is contract owner
(define-private (is-owner)
  (is-eq tx-sender contract-owner)
)

;; Check if registry is active
(define-private (is-registry-active)
  (var-get registry-active)
)

;; Check if principal is authorized verifier
(define-private (is-authorized-verifier (verifier principal))
  (default-to false (map-get? authorized-verifiers verifier))
)

;; Validate technology type
(define-private (is-valid-technology (tech (string-ascii 16)))
  (or
    (is-eq tech tech-solar)
    (or
      (is-eq tech tech-wind)
      (or
        (is-eq tech tech-hydro)
        (or
          (is-eq tech tech-biomass)
          (or
            (is-eq tech tech-geothermal)
            (is-eq tech tech-other)
          )
        )
      )
    )
  )
)

;; Calculate capacity factor
(define-private (calculate-capacity-factor (production uint) (capacity uint) (hours uint))
  (if (> capacity u0)
    (/ (* production u10000) (* capacity hours))
    u0
  )
)

;; Update technology statistics
(define-private (update-technology-stats 
  (tech (string-ascii 16)) 
  (capacity uint) 
  (production uint)
  (is-new-producer bool)
)
  (let (
    (current-stats (default-to
      { producer-count: u0, total-capacity: u0, total-production: u0, average-capacity-factor: u0 }
      (map-get? technology-stats tech)
    ))
  )
    (map-set technology-stats tech {
      producer-count: (if is-new-producer 
                       (+ (get producer-count current-stats) u1)
                       (get producer-count current-stats)),
      total-capacity: (+ (get total-capacity current-stats) capacity),
      total-production: (+ (get total-production current-stats) production),
      average-capacity-factor: (get average-capacity-factor current-stats)
    })
  )
)

;; ===== PUBLIC FUNCTIONS =====

;; Initialize the registry
(define-public (initialize)
  (begin
    (asserts! (is-owner) err-owner-only)
    (var-set registry-active true)
    ;; Add contract owner as first authorized verifier
    (map-set authorized-verifiers contract-owner true)
    (ok true)
  )
)

;; Toggle registry status (owner only)
(define-public (toggle-registry)
  (begin
    (asserts! (is-owner) err-owner-only)
    (var-set registry-active (not (var-get registry-active)))
    (print { type: "registry-toggled", active: (var-get registry-active) })
    (ok (var-get registry-active))
  )
)

;; Add authorized verifier
(define-public (add-verifier (verifier principal))
  (begin
    (asserts! (is-owner) err-owner-only)
    (map-set authorized-verifiers verifier true)
    (print { type: "verifier-added", verifier: verifier })
    (ok true)
  )
)

;; Remove authorized verifier
(define-public (remove-verifier (verifier principal))
  (begin
    (asserts! (is-owner) err-owner-only)
    (map-delete authorized-verifiers verifier)
    (print { type: "verifier-removed", verifier: verifier })
    (ok true)
  )
)

;; Register new energy producer
(define-public (register-producer
  (facility-name (string-ascii 128))
  (technology-type (string-ascii 16))
  (installed-capacity uint)
  (location (string-ascii 128))
  (certifications (list 5 (string-ascii 32)))
)
  (let (
    (producer-id (+ (var-get producer-id-nonce) u1))
    (existing-producer (map-get? owner-to-producer tx-sender))
  )
    (begin
      (asserts! (is-registry-active) err-not-authorized)
      (asserts! (is-none existing-producer) err-producer-already-exists)
      (asserts! (is-valid-technology technology-type) err-invalid-technology)
      (asserts! (> installed-capacity u0) err-invalid-capacity)
      
      ;; Update producer ID nonce
      (var-set producer-id-nonce producer-id)
      
      ;; Create producer record
      (map-set energy-producers producer-id {
        owner: tx-sender,
        facility-name: facility-name,
        technology-type: technology-type,
        installed-capacity: installed-capacity,
        location: location,
        registration-date: block-height,
        verification-level: verification-pending,
        verified-by: none,
        verification-date: none,
        active: true,
        total-production: u0,
        certifications: certifications
      })
      
      ;; Map owner to producer ID
      (map-set owner-to-producer tx-sender producer-id)
      
      ;; Initialize producer statistics
      (map-set producer-stats producer-id {
        total-periods-reported: u0,
        average-monthly-production: u0,
        capacity-factor: u0,
        last-report-period: u0,
        compliance-score: u10000
      })
      
      ;; Update global statistics
      (var-set total-registered-capacity 
        (+ (var-get total-registered-capacity) installed-capacity))
      
      ;; Update technology statistics
      (update-technology-stats technology-type installed-capacity u0 true)
      
      (print {
        type: "producer-registered",
        producer-id: producer-id,
        owner: tx-sender,
        facility: facility-name,
        technology: technology-type,
        capacity: installed-capacity
      })
      
      (ok producer-id)
    )
  )
)

;; Verify producer (verifiers only)
(define-public (verify-producer 
  (producer-id uint) 
  (verification-level uint)
)
  (let (
    (producer (unwrap! (map-get? energy-producers producer-id) err-producer-not-found))
  )
    (begin
      (asserts! (is-registry-active) err-not-authorized)
      (asserts! (is-authorized-verifier tx-sender) err-unauthorized-verifier)
      (asserts! (<= verification-level verification-certified) err-verification-failed)
      
      ;; Update producer verification
      (map-set energy-producers producer-id (merge producer {
        verification-level: verification-level,
        verified-by: (some tx-sender),
        verification-date: (some block-height)
      }))
      
      ;; Update verified producers count if newly verified
      (if (is-eq (get verification-level producer) verification-pending)
        (var-set total-verified-producers 
          (+ (var-get total-verified-producers) u1))
        true
      )
      
      (print {
        type: "producer-verified",
        producer-id: producer-id,
        verification-level: verification-level,
        verified-by: tx-sender
      })
      
      (ok true)
    )
  )
)

;; Report energy production
(define-public (report-production
  (producer-id uint)
  (period uint) ;; YYYYMM format
  (energy-produced uint) ;; in MWh
  (verification-hash (string-ascii 64))
)
  (let (
    (producer (unwrap! (map-get? energy-producers producer-id) err-producer-not-found))
    (existing-record (map-get? production-records { producer-id: producer-id, period: period }))
  )
    (begin
      (asserts! (is-registry-active) err-not-authorized)
      (asserts! (is-eq tx-sender (get owner producer)) err-not-authorized)
      (asserts! (get active producer) err-not-authorized)
      (asserts! (> energy-produced u0) err-insufficient-production)
      (asserts! (> period u202300) err-invalid-period) ;; Must be after 2023
      
      ;; Create or update production record
      (map-set production-records 
        { producer-id: producer-id, period: period }
        {
          energy-produced: energy-produced,
          verification-hash: verification-hash,
          reported-date: block-height,
          verified: false,
          verified-by: none
        }
      )
      
      ;; Update producer total production if new record
      (if (is-none existing-record)
        (begin
          (map-set energy-producers producer-id (merge producer {
            total-production: (+ (get total-production producer) energy-produced)
          }))
          
          ;; Update producer statistics
          (let (
            (current-stats (default-to
              { total-periods-reported: u0, average-monthly-production: u0, 
                capacity-factor: u0, last-report-period: u0, compliance-score: u10000 }
              (map-get? producer-stats producer-id)
            ))
          )
            (map-set producer-stats producer-id {
              total-periods-reported: (+ (get total-periods-reported current-stats) u1),
              average-monthly-production: 
                (/ (+ (get total-production producer) energy-produced)
                   (+ (get total-periods-reported current-stats) u1)),
              capacity-factor: (calculate-capacity-factor 
                energy-produced 
                (get installed-capacity producer) 
                u744), ;; ~hours per month
              last-report-period: period,
              compliance-score: (get compliance-score current-stats)
            })
          )
          
          ;; Update technology statistics
          (update-technology-stats 
            (get technology-type producer) 
            u0 
            energy-produced 
            false)
        )
        true
      )
      
      (print {
        type: "production-reported",
        producer-id: producer-id,
        period: period,
        energy-produced: energy-produced,
        reporter: tx-sender
      })
      
      (ok true)
    )
  )
)

;; Verify production report (verifiers only)
(define-public (verify-production
  (producer-id uint)
  (period uint)
)
  (let (
    (production-record (unwrap! 
      (map-get? production-records { producer-id: producer-id, period: period })
      err-producer-not-found
    ))
  )
    (begin
      (asserts! (is-registry-active) err-not-authorized)
      (asserts! (is-authorized-verifier tx-sender) err-unauthorized-verifier)
      
      ;; Update production record verification
      (map-set production-records 
        { producer-id: producer-id, period: period }
        (merge production-record {
          verified: true,
          verified-by: (some tx-sender)
        })
      )
      
      (print {
        type: "production-verified",
        producer-id: producer-id,
        period: period,
        verified-by: tx-sender
      })
      
      (ok true)
    )
  )
)

;; Update producer status
(define-public (update-producer-status (producer-id uint) (active bool))
  (let (
    (producer (unwrap! (map-get? energy-producers producer-id) err-producer-not-found))
  )
    (begin
      (asserts! (is-eq tx-sender (get owner producer)) err-not-authorized)
      
      (map-set energy-producers producer-id (merge producer { active: active }))
      
      (print {
        type: "producer-status-updated",
        producer-id: producer-id,
        active: active,
        updated-by: tx-sender
      })
      
      (ok true)
    )
  )
)

;; ===== READ-ONLY FUNCTIONS =====

;; Get producer information
(define-read-only (get-producer (producer-id uint))
  (map-get? energy-producers producer-id)
)

;; Get producer by owner
(define-read-only (get-producer-by-owner (owner principal))
  (match (map-get? owner-to-producer owner)
    producer-id (map-get? energy-producers producer-id)
    none
  )
)

;; Get production record
(define-read-only (get-production-record (producer-id uint) (period uint))
  (map-get? production-records { producer-id: producer-id, period: period })
)

;; Get producer statistics
(define-read-only (get-producer-stats (producer-id uint))
  (map-get? producer-stats producer-id)
)

;; Get technology statistics
(define-read-only (get-technology-stats (technology (string-ascii 16)))
  (map-get? technology-stats technology)
)

;; Get registry statistics
(define-read-only (get-registry-stats)
  {
    total-producers: (var-get producer-id-nonce),
    total-verified-producers: (var-get total-verified-producers),
    total-registered-capacity: (var-get total-registered-capacity),
    registry-active: (var-get registry-active)
  }
)

;; Check if principal is authorized verifier
(define-read-only (is-verifier (principal principal))
  (is-authorized-verifier principal)
)

;; Get current producer ID nonce
(define-read-only (get-producer-id-nonce)
  (var-get producer-id-nonce)
)

;; Check if registry is active
(define-read-only (is-active)
  (var-get registry-active)
)

;; Get contract owner
(define-read-only (get-contract-owner)
  contract-owner
)

