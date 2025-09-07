;; REC Marketplace
;; A comprehensive marketplace for Renewable Energy Certificates (RECs)
;; Enables issuance, trading, and retirement of RECs with full traceability

;; ===== CONSTANTS =====
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-authorized (err u201))
(define-constant err-insufficient-balance (err u202))
(define-constant err-invalid-amount (err u203))
(define-constant err-rec-not-found (err u204))
(define-constant err-offer-not-found (err u205))
(define-constant err-invalid-price (err u206))
(define-constant err-self-trading (err u207))
(define-constant err-insufficient-payment (err u208))
(define-constant err-trade-failed (err u209))
(define-constant err-marketplace-inactive (err u210))
(define-constant err-unauthorized-action (err u211))
(define-constant err-invalid-vintage (err u212))
(define-constant err-rec-already-retired (err u213))
(define-constant err-invalid-technology (err u214))
(define-constant err-batch-size-exceeded (err u215))

;; REC status constants
(define-constant rec-status-active u1)
(define-constant rec-status-traded u2)
(define-constant rec-status-retired u3)

;; Technology types (matching producer registry)
(define-constant tech-solar "solar")
(define-constant tech-wind "wind")
(define-constant tech-hydro "hydro")
(define-constant tech-biomass "biomass")
(define-constant tech-geothermal "geothermal")
(define-constant tech-other "other")

;; Trading fee (in basis points, 50 = 0.5%)
(define-constant trading-fee-basis-points u50)
(define-constant basis-points-divisor u10000)

;; Maximum batch size for operations
(define-constant max-batch-size u100)

;; ===== DATA VARIABLES =====

;; REC ID counter
(define-data-var rec-id-nonce uint u0)

;; Offer ID counter
(define-data-var offer-id-nonce uint u0)

;; Total RECs issued
(define-data-var total-recs-issued uint u0)

;; Total RECs retired
(define-data-var total-recs-retired uint u0)

;; Total trading volume (in micro-STX)
(define-data-var total-trading-volume uint u0)

;; Total fees collected
(define-data-var total-fees-collected uint u0)

;; Marketplace status
(define-data-var marketplace-active bool true)

;; ===== DATA MAPS =====

;; REC records
(define-map renewable-energy-certificates
  uint ;; rec-id
  {
    issuer: principal,
    current-owner: principal,
    producer-id: uint,
    technology-type: (string-ascii 16),
    vintage-year: uint,
    vintage-month: uint,
    mwh-amount: uint,
    issuance-date: uint,
    location: (string-ascii 128),
    status: uint,
    retirement-date: (optional uint),
    retirement-reason: (optional (string-ascii 64)),
    serial-number: (string-ascii 64),
    verification-hash: (string-ascii 64)
  }
)

;; User REC balances by technology and vintage
(define-map user-rec-balances
  { owner: principal, technology: (string-ascii 16), vintage: uint }
  uint
)

;; REC trading offers
(define-map trading-offers
  uint ;; offer-id
  {
    seller: principal,
    rec-ids: (list 50 uint),
    technology-type: (string-ascii 16),
    vintage-year: uint,
    total-mwh: uint,
    price-per-mwh: uint, ;; in micro-STX
    total-price: uint,
    created-at: uint,
    expires-at: uint,
    active: bool,
    min-purchase: uint,
    location-filter: (optional (string-ascii 128))
  }
)

;; REC trading history
(define-map trading-history
  uint ;; trade-id
  {
    offer-id: uint,
    seller: principal,
    buyer: principal,
    rec-ids: (list 50 uint),
    mwh-amount: uint,
    price-per-mwh: uint,
    total-amount: uint,
    fee-amount: uint,
    trade-timestamp: uint,
    technology-type: (string-ascii 16),
    vintage-year: uint
  }
)

;; User trading statistics
(define-map user-trading-stats
  principal
  {
    total-purchased: uint,
    total-sold: uint,
    total-retired: uint,
    total-volume: uint,
    total-trades: uint,
    reputation-score: uint
  }
)

;; Retirement records
(define-map retirement-records
  uint ;; retirement-id
  {
    retiree: principal,
    rec-ids: (list 100 uint),
    total-mwh: uint,
    retirement-date: uint,
    reason: (string-ascii 64),
    beneficiary: (optional (string-ascii 128)),
    retirement-type: (string-ascii 32)
  }
)

;; Authorized issuers (can mint RECs)
(define-map authorized-issuers principal bool)

;; Market statistics by technology
(define-map technology-market-stats
  (string-ascii 16)
  {
    total-issued: uint,
    total-traded: uint,
    total-retired: uint,
    average-price: uint,
    active-offers: uint
  }
)

;; ===== PRIVATE FUNCTIONS =====

;; Check if caller is contract owner
(define-private (is-owner)
  (is-eq tx-sender contract-owner)
)

;; Check if marketplace is active
(define-private (is-marketplace-active)
  (var-get marketplace-active)
)

;; Check if principal is authorized issuer
(define-private (is-authorized-issuer (issuer principal))
  (default-to false (map-get? authorized-issuers issuer))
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

;; Calculate trading fee
(define-private (calculate-fee (amount uint))
  (/ (* amount trading-fee-basis-points) basis-points-divisor)
)

;; Update user REC balance
(define-private (update-user-balance 
  (user principal) 
  (technology (string-ascii 16)) 
  (vintage uint) 
  (amount uint) 
  (is-addition bool)
)
  (let (
    (current-balance (default-to u0 
      (map-get? user-rec-balances { owner: user, technology: technology, vintage: vintage })
    ))
  )
    (map-set user-rec-balances 
      { owner: user, technology: technology, vintage: vintage }
      (if is-addition
        (+ current-balance amount)
        (if (>= current-balance amount)
          (- current-balance amount)
          u0
        )
      )
    )
  )
)

;; Update user trading statistics
(define-private (update-user-stats 
  (user principal) 
  (amount uint) 
  (volume uint) 
  (is-buyer bool)
  (is-retirement bool)
)
  (let (
    (current-stats (default-to
      { total-purchased: u0, total-sold: u0, total-retired: u0, 
        total-volume: u0, total-trades: u0, reputation-score: u0 }
      (map-get? user-trading-stats user)
    ))
  )
    (map-set user-trading-stats user {
      total-purchased: (if is-buyer 
                         (+ (get total-purchased current-stats) amount)
                         (get total-purchased current-stats)),
      total-sold: (if (and (not is-buyer) (not is-retirement))
                    (+ (get total-sold current-stats) amount)
                    (get total-sold current-stats)),
      total-retired: (if is-retirement
                       (+ (get total-retired current-stats) amount)
                       (get total-retired current-stats)),
      total-volume: (+ (get total-volume current-stats) volume),
      total-trades: (+ (get total-trades current-stats) u1),
      reputation-score: (if (< (+ (get reputation-score current-stats) u1) u100)
                          (+ (get reputation-score current-stats) u1)
                          u100)
    })
  )
)

;; Update technology market statistics
(define-private (update-tech-stats 
  (technology (string-ascii 16)) 
  (amount uint) 
  (price uint)
  (action (string-ascii 16))
)
  (let (
    (current-stats (default-to
      { total-issued: u0, total-traded: u0, total-retired: u0, 
        average-price: u0, active-offers: u0 }
      (map-get? technology-market-stats technology)
    ))
  )
    (map-set technology-market-stats technology {
      total-issued: (if (is-eq action "issued")
                      (+ (get total-issued current-stats) amount)
                      (get total-issued current-stats)),
      total-traded: (if (is-eq action "traded")
                      (+ (get total-traded current-stats) amount)
                      (get total-traded current-stats)),
      total-retired: (if (is-eq action "retired")
                       (+ (get total-retired current-stats) amount)
                       (get total-retired current-stats)),
      average-price: (if (and (is-eq action "traded") (> price u0))
                       (/ (+ (* (get average-price current-stats) 
                               (get total-traded current-stats)) 
                             price) 
                          (+ (get total-traded current-stats) u1))
                       (get average-price current-stats)),
      active-offers: (get active-offers current-stats)
    })
  )
)

;; ===== PUBLIC FUNCTIONS =====

;; Initialize the marketplace
(define-public (initialize)
  (begin
    (asserts! (is-owner) err-owner-only)
    (var-set marketplace-active true)
    ;; Add contract owner as first authorized issuer
    (map-set authorized-issuers contract-owner true)
    (ok true)
  )
)

;; Toggle marketplace status
(define-public (toggle-marketplace)
  (begin
    (asserts! (is-owner) err-owner-only)
    (var-set marketplace-active (not (var-get marketplace-active)))
    (print { type: "marketplace-toggled", active: (var-get marketplace-active) })
    (ok (var-get marketplace-active))
  )
)

;; Add authorized issuer
(define-public (add-issuer (issuer principal))
  (begin
    (asserts! (is-owner) err-owner-only)
    (map-set authorized-issuers issuer true)
    (print { type: "issuer-added", issuer: issuer })
    (ok true)
  )
)

;; Remove authorized issuer
(define-public (remove-issuer (issuer principal))
  (begin
    (asserts! (is-owner) err-owner-only)
    (map-delete authorized-issuers issuer)
    (print { type: "issuer-removed", issuer: issuer })
    (ok true)
  )
)

;; Issue new RECs
(define-public (issue-recs
  (producer-id uint)
  (technology-type (string-ascii 16))
  (vintage-year uint)
  (vintage-month uint)
  (mwh-amount uint)
  (location (string-ascii 128))
  (serial-number (string-ascii 64))
  (verification-hash (string-ascii 64))
)
  (let (
    (rec-id (+ (var-get rec-id-nonce) u1))
  )
    (begin
      (asserts! (is-marketplace-active) err-marketplace-inactive)
      (asserts! (is-authorized-issuer tx-sender) err-not-authorized)
      (asserts! (is-valid-technology technology-type) err-invalid-technology)
      (asserts! (> mwh-amount u0) err-invalid-amount)
      (asserts! (>= vintage-year u2020) err-invalid-vintage)
      (asserts! (<= vintage-month u12) err-invalid-vintage)
      
      ;; Update REC ID nonce
      (var-set rec-id-nonce rec-id)
      
      ;; Create REC record
      (map-set renewable-energy-certificates rec-id {
        issuer: tx-sender,
        current-owner: tx-sender,
        producer-id: producer-id,
        technology-type: technology-type,
        vintage-year: vintage-year,
        vintage-month: vintage-month,
        mwh-amount: mwh-amount,
        issuance-date: block-height,
        location: location,
        status: rec-status-active,
        retirement-date: none,
        retirement-reason: none,
        serial-number: serial-number,
        verification-hash: verification-hash
      })
      
      ;; Update user balance
      (update-user-balance tx-sender technology-type vintage-year mwh-amount true)
      
      ;; Update global statistics
      (var-set total-recs-issued (+ (var-get total-recs-issued) mwh-amount))
      
      ;; Update technology statistics
      (update-tech-stats technology-type mwh-amount u0 "issued")
      
      (print {
        type: "rec-issued",
        rec-id: rec-id,
        issuer: tx-sender,
        producer-id: producer-id,
        technology: technology-type,
        vintage: vintage-year,
        amount: mwh-amount
      })
      
      (ok rec-id)
    )
  )
)

;; Create trading offer
(define-public (create-offer
  (rec-ids (list 50 uint))
  (price-per-mwh uint)
  (expires-in-blocks uint)
  (min-purchase uint)
  (location-filter (optional (string-ascii 128)))
)
  (let (
    (offer-id (+ (var-get offer-id-nonce) u1))
    (first-rec-id (unwrap! (element-at rec-ids u0) err-rec-not-found))
    (first-rec (unwrap! (map-get? renewable-energy-certificates first-rec-id) err-rec-not-found))
    (technology-type (get technology-type first-rec))
    (vintage-year (get vintage-year first-rec))
    (total-mwh (fold + rec-ids u0)) ;; This would need a proper fold implementation
    (expires-at (+ block-height expires-in-blocks))
  )
    (begin
      (asserts! (is-marketplace-active) err-marketplace-inactive)
      (asserts! (> price-per-mwh u0) err-invalid-price)
      (asserts! (> expires-in-blocks u0) err-invalid-amount)
      (asserts! (<= (len rec-ids) u50) err-batch-size-exceeded)
      
      ;; Verify ownership of all RECs
      ;; (This would require a helper function to check all RECs)
      
      ;; Update offer ID nonce
      (var-set offer-id-nonce offer-id)
      
      ;; Create trading offer
      (map-set trading-offers offer-id {
        seller: tx-sender,
        rec-ids: rec-ids,
        technology-type: technology-type,
        vintage-year: vintage-year,
        total-mwh: total-mwh,
        price-per-mwh: price-per-mwh,
        total-price: (* total-mwh price-per-mwh),
        created-at: block-height,
        expires-at: expires-at,
        active: true,
        min-purchase: min-purchase,
        location-filter: location-filter
      })
      
      (print {
        type: "offer-created",
        offer-id: offer-id,
        seller: tx-sender,
        technology: technology-type,
        vintage: vintage-year,
        amount: total-mwh,
        price: price-per-mwh
      })
      
      (ok offer-id)
    )
  )
)

;; Purchase from offer
(define-public (purchase-from-offer (offer-id uint) (mwh-amount uint))
  (let (
    (offer (unwrap! (map-get? trading-offers offer-id) err-offer-not-found))
    (total-price (* mwh-amount (get price-per-mwh offer)))
    (fee-amount (calculate-fee total-price))
    (seller-proceeds (- total-price fee-amount))
  )
    (begin
      (asserts! (is-marketplace-active) err-marketplace-inactive)
      (asserts! (get active offer) err-offer-not-found)
      (asserts! (<= block-height (get expires-at offer)) err-offer-not-found)
      (asserts! (not (is-eq tx-sender (get seller offer))) err-self-trading)
      (asserts! (>= mwh-amount (get min-purchase offer)) err-invalid-amount)
      (asserts! (<= mwh-amount (get total-mwh offer)) err-invalid-amount)
      
      ;; Transfer RECs ownership (simplified)
      ;; In a real implementation, this would need to handle partial fills
      
      ;; Update user balances
      (update-user-balance 
        (get seller offer) 
        (get technology-type offer) 
        (get vintage-year offer) 
        mwh-amount 
        false)
      (update-user-balance 
        tx-sender 
        (get technology-type offer) 
        (get vintage-year offer) 
        mwh-amount 
        true)
      
      ;; Update trading statistics
      (update-user-stats (get seller offer) mwh-amount seller-proceeds false false)
      (update-user-stats tx-sender mwh-amount total-price true false)
      
      ;; Update global statistics
      (var-set total-trading-volume (+ (var-get total-trading-volume) total-price))
      (var-set total-fees-collected (+ (var-get total-fees-collected) fee-amount))
      
      ;; Update technology statistics
      (update-tech-stats 
        (get technology-type offer) 
        mwh-amount 
        (get price-per-mwh offer) 
        "traded")
      
      (print {
        type: "recs-purchased",
        offer-id: offer-id,
        seller: (get seller offer),
        buyer: tx-sender,
        amount: mwh-amount,
        price: (get price-per-mwh offer),
        total: total-price
      })
      
      (ok true)
    )
  )
)

;; Retire RECs
(define-public (retire-recs
  (rec-ids (list 100 uint))
  (reason (string-ascii 64))
  (beneficiary (optional (string-ascii 128)))
  (retirement-type (string-ascii 32))
)
  (let (
    (total-mwh u0) ;; This would need to be calculated from rec-ids
  )
    (begin
      (asserts! (is-marketplace-active) err-marketplace-inactive)
      (asserts! (<= (len rec-ids) max-batch-size) err-batch-size-exceeded)
      
      ;; Verify ownership and retire RECs
      ;; (This would require iterating through all rec-ids)
      
      ;; Update global statistics
      (var-set total-recs-retired (+ (var-get total-recs-retired) total-mwh))
      
      ;; Update user statistics
      (update-user-stats tx-sender total-mwh u0 false true)
      
      (print {
        type: "recs-retired",
        retiree: tx-sender,
        amount: total-mwh,
        reason: reason,
        retirement-type: retirement-type
      })
      
      (ok true)
    )
  )
)

;; Cancel trading offer
(define-public (cancel-offer (offer-id uint))
  (let (
    (offer (unwrap! (map-get? trading-offers offer-id) err-offer-not-found))
  )
    (begin
      (asserts! (is-eq tx-sender (get seller offer)) err-unauthorized-action)
      (asserts! (get active offer) err-offer-not-found)
      
      ;; Deactivate offer
      (map-set trading-offers offer-id (merge offer { active: false }))
      
      (print {
        type: "offer-cancelled",
        offer-id: offer-id,
        seller: tx-sender
      })
      
      (ok true)
    )
  )
)

;; ===== READ-ONLY FUNCTIONS =====

;; Get REC information
(define-read-only (get-rec (rec-id uint))
  (map-get? renewable-energy-certificates rec-id)
)

;; Get trading offer
(define-read-only (get-offer (offer-id uint))
  (map-get? trading-offers offer-id)
)

;; Get user REC balance
(define-read-only (get-user-balance 
  (user principal) 
  (technology (string-ascii 16)) 
  (vintage uint)
)
  (default-to u0 (map-get? user-rec-balances 
    { owner: user, technology: technology, vintage: vintage }
  ))
)

;; Get user trading statistics
(define-read-only (get-user-stats (user principal))
  (map-get? user-trading-stats user)
)

;; Get technology market statistics
(define-read-only (get-technology-stats (technology (string-ascii 16)))
  (map-get? technology-market-stats technology)
)

;; Get marketplace statistics
(define-read-only (get-marketplace-stats)
  {
    total-recs-issued: (var-get total-recs-issued),
    total-recs-retired: (var-get total-recs-retired),
    total-trading-volume: (var-get total-trading-volume),
    total-fees-collected: (var-get total-fees-collected),
    total-offers: (var-get offer-id-nonce),
    marketplace-active: (var-get marketplace-active)
  }
)

;; Check if principal is authorized issuer
(define-read-only (is-issuer (principal principal))
  (is-authorized-issuer principal)
)

;; Get current REC ID nonce
(define-read-only (get-rec-id-nonce)
  (var-get rec-id-nonce)
)

;; Get current offer ID nonce
(define-read-only (get-offer-id-nonce)
  (var-get offer-id-nonce)
)

;; Check if marketplace is active
(define-read-only (is-active)
  (var-get marketplace-active)
)

;; Get contract owner
(define-read-only (get-contract-owner)
  contract-owner
)

