;; Green Bond DeFi Platform Smart Contract
;; A decentralized platform for issuing, trading, and managing environmentally-focused bonds
;; with automated interest payments, environmental impact tracking, and third-party verification

;; Error constants for operation failures
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-BOND-NOT-FOUND (err u101))
(define-constant ERR-BOND-ALREADY-EXISTS (err u102))
(define-constant ERR-INSUFFICIENT-FUNDS (err u103))
(define-constant ERR-BOND-NOT-ACTIVE (err u104))
(define-constant ERR-BOND-ALREADY-MATURED (err u105))
(define-constant ERR-INVESTMENT-TOO-SMALL (err u106))
(define-constant ERR-PROJECT-NOT-VERIFIED (err u107))
(define-constant ERR-INVALID-MATURITY-DATE (err u108))
(define-constant ERR-BOND-OVERSUBSCRIBED (err u109))
(define-constant ERR-IMPACT-ALREADY-REPORTED (err u110))
(define-constant ERR-INVALID-IMPACT-DATA (err u111))
(define-constant ERR-COUPON-ALREADY-PAID (err u112))
(define-constant ERR-INVALID-INPUT (err u113))
(define-constant ERR-INVALID-BOND-ID (err u114))

;; Platform configuration constants for business rules
(define-constant min-investment-amount u1000000)
(define-constant max-bond-duration-seconds u31536000)
(define-constant min-bond-duration-seconds u2592000)
(define-constant quarterly-payment-interval u7776000)
(define-constant max-fundraising-target u1000000000000)
(define-constant max-annual-interest-rate u2000)
(define-constant max-platform-fee-bps u1000)

;; Contract administrator address
(define-constant platform-administrator tx-sender)

;; Primary storage for all green bond information
(define-map green-bonds
  { bond-id: uint }
  {
    issuer-principal: principal,
    project-name: (string-utf8 100),
    project-description: (string-utf8 500),
    target-capital: uint,
    capital-raised: uint,
    interest-rate-bps: uint,
    maturity-block-time: uint,
    issue-block-time: uint,
    bond-status: (string-ascii 20),
    project-category: (string-ascii 50),
    environmental-target: uint,
    is-verified: bool
  }
)

;; Tracks individual investor holdings per bond
(define-map bond-investments
  { bond-id: uint, holder-principal: principal }
  {
    invested-amount: uint,
    purchase-block-time: uint,
    last-payment-block-time: uint
  }
)

;; Stores environmental impact data by reporting period
(define-map impact-reports
  { bond-id: uint, period-number: uint }
  {
    reporter-principal: principal,
    carbon-offset-metric-tons: uint,
    energy-saved-kilowatt-hours: uint,
    water-saved-liters: uint,
    report-block-time: uint,
    is-audited: bool
  }
)

;; Maintains historical records of interest payments
(define-map payment-history
  { bond-id: uint, payment-period: uint }
  {
    payment-block-time: uint,
    amount-per-unit: uint,
    total-amount-paid: uint
  }
)

;; Global platform state variables
(define-data-var bond-id-counter uint u0)
(define-data-var platform-fee-rate-bps uint u50)
(define-data-var total-bonds-created uint u0)
(define-data-var total-capital-deployed uint u0)

;; Role-based access control maps
(define-map verified-auditors principal bool)
(define-map approved-issuers principal bool)

;; Initialize contract owner with all permissions
(map-set approved-issuers platform-administrator true)
(map-set verified-auditors platform-administrator true)

;; Validates that bond ID exists within system bounds
(define-private (is-valid-bond-id (bond-id uint))
  (and 
    (> bond-id u0) 
    (<= bond-id (var-get bond-id-counter))
  )
)

;; Checks if UTF-8 string has actual content
(define-private (has-utf8-content (text-string (string-utf8 500)))
  (> (len text-string) u0)
)

;; Checks if ASCII string has actual content
(define-private (has-ascii-content (text-string (string-ascii 50)))
  (> (len text-string) u0)
)

;; Ensures principal is not the contract itself
(define-private (is-external-principal (user-principal principal))
  (not (is-eq user-principal (as-contract tx-sender)))
)

;; Validates monetary values are positive and within limits
(define-private (is-valid-amount (amount uint))
  (and 
    (> amount u0)
    (<= amount max-fundraising-target)
  )
)

;; Retrieves complete bond data structure by ID
(define-read-only (get-bond-details (bond-id uint))
  (if (is-valid-bond-id bond-id)
    (map-get? green-bonds { bond-id: bond-id })
    none
  )
)

;; Retrieves investor's position in a specific bond
(define-read-only (get-investment-position (bond-id uint) (holder-principal principal))
  (if (and (is-valid-bond-id bond-id) (is-external-principal holder-principal))
    (map-get? bond-investments { bond-id: bond-id, holder-principal: holder-principal })
    none
  )
)

;; Retrieves environmental impact report for specified period
(define-read-only (get-impact-report (bond-id uint) (period-number uint))
  (if (is-valid-bond-id bond-id)
    (map-get? impact-reports { bond-id: bond-id, period-number: period-number })
    none
  )
)

;; Retrieves payment record for specific distribution period
(define-read-only (get-payment-record (bond-id uint) (payment-period uint))
  (if (is-valid-bond-id bond-id)
    (map-get? payment-history { bond-id: bond-id, payment-period: payment-period })
    none
  )
)

;; Calculates quarterly interest payment for investor's position
(define-read-only (calculate-quarterly-payment (bond-id uint) (holder-principal principal))
  (let (
    (bond-details (get-bond-details bond-id))
    (investment-details (get-investment-position bond-id holder-principal))
  )
    (match bond-details
      bond-data
      (match investment-details
        investment-data
        (let (
          (principal-amount (get invested-amount investment-data))
          (annual-rate (get interest-rate-bps bond-data))
          (quarterly-interest (/ (* principal-amount annual-rate) u40000))
        )
          (ok quarterly-interest)
        )
        ERR-BOND-NOT-FOUND
      )
      ERR-BOND-NOT-FOUND
    )
  )
)

;; Verifies if principal has issuer privileges
(define-read-only (is-authorized-issuer (user-principal principal))
  (default-to false (map-get? approved-issuers user-principal))
)

;; Verifies if principal has auditor privileges
(define-read-only (is-authorized-auditor (user-principal principal))
  (default-to false (map-get? verified-auditors user-principal))
)

;; Returns aggregated platform statistics
(define-read-only (get-platform-statistics)
  {
    bonds-issued: (var-get total-bonds-created),
    capital-invested: (var-get total-capital-deployed),
    next-bond-id: (var-get bond-id-counter),
    fee-rate: (var-get platform-fee-rate-bps)
  }
)

;; Grants bond issuance authorization to new principal
(define-public (grant-issuer-role (issuer-principal principal))
  (begin
    (asserts! (is-eq tx-sender platform-administrator) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-external-principal issuer-principal) ERR-INVALID-INPUT)
    (ok (map-set approved-issuers issuer-principal true))
  )
)

;; Grants auditor authorization to new principal
(define-public (grant-auditor-role (auditor-principal principal))
  (begin
    (asserts! (is-eq tx-sender platform-administrator) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-external-principal auditor-principal) ERR-INVALID-INPUT)
    (ok (map-set verified-auditors auditor-principal true))
  )
)

;; Issues a new green bond with specified parameters
(define-public (issue-green-bond 
  (project-name (string-utf8 100))
  (project-description (string-utf8 500))
  (target-capital uint)
  (interest-rate-bps uint)
  (bond-duration-seconds uint)
  (project-category (string-ascii 50))
  (environmental-target uint))
  (let (
    (new-bond-id (+ (var-get bond-id-counter) u1))
    (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
    (maturity-time (+ current-time bond-duration-seconds))
  )
    (asserts! (is-authorized-issuer tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (has-utf8-content project-name) ERR-INVALID-INPUT)
    (asserts! (has-utf8-content project-description) ERR-INVALID-INPUT)
    (asserts! (has-ascii-content project-category) ERR-INVALID-INPUT)
    (asserts! (is-valid-amount target-capital) ERR-INVALID-INPUT)
    (asserts! (is-valid-amount environmental-target) ERR-INVALID-INPUT)
    (asserts! (>= bond-duration-seconds min-bond-duration-seconds) ERR-INVALID-MATURITY-DATE)
    (asserts! (<= bond-duration-seconds max-bond-duration-seconds) ERR-INVALID-MATURITY-DATE)
    (asserts! (<= interest-rate-bps max-annual-interest-rate) ERR-INVALID-IMPACT-DATA)
    
    (map-set green-bonds
      { bond-id: new-bond-id }
      {
        issuer-principal: tx-sender,
        project-name: project-name,
        project-description: project-description,
        target-capital: target-capital,
        capital-raised: u0,
        interest-rate-bps: interest-rate-bps,
        maturity-block-time: maturity-time,
        issue-block-time: current-time,
        bond-status: "active",
        project-category: project-category,
        environmental-target: environmental-target,
        is-verified: false
      }
    )
    
    (var-set bond-id-counter new-bond-id)
    (var-set total-bonds-created (+ (var-get total-bonds-created) u1))
    
    (ok new-bond-id)
  )
)

;; Allows investors to purchase bond units
(define-public (invest-in-bond (bond-id uint) (investment-amount uint))
  (let (
    (bond-details (get-bond-details bond-id))
    (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
    (platform-fee (/ (* investment-amount (var-get platform-fee-rate-bps)) u10000))
    (net-investment (- investment-amount platform-fee))
  )
    (asserts! (is-valid-bond-id bond-id) ERR-INVALID-BOND-ID)
    (asserts! (is-valid-amount investment-amount) ERR-INVALID-INPUT)
    
    (match bond-details
      bond-data
      (begin
        (asserts! (>= investment-amount min-investment-amount) ERR-INVESTMENT-TOO-SMALL)
        (asserts! (is-eq (get bond-status bond-data) "active") ERR-BOND-NOT-ACTIVE)
        (asserts! (< current-time (get maturity-block-time bond-data)) ERR-BOND-ALREADY-MATURED)
        (asserts! (<= (+ (get capital-raised bond-data) net-investment) (get target-capital bond-data)) ERR-BOND-OVERSUBSCRIBED)
        
        (try! (stx-transfer? investment-amount tx-sender (as-contract tx-sender)))
        
        (let (
          (existing-position (get-investment-position bond-id tx-sender))
        )
          (match existing-position
            position-data
            (map-set bond-investments
              { bond-id: bond-id, holder-principal: tx-sender }
              {
                invested-amount: (+ (get invested-amount position-data) net-investment),
                purchase-block-time: (get purchase-block-time position-data),
                last-payment-block-time: (get last-payment-block-time position-data)
              }
            )
            (map-set bond-investments
              { bond-id: bond-id, holder-principal: tx-sender }
              {
                invested-amount: net-investment,
                purchase-block-time: current-time,
                last-payment-block-time: current-time
              }
            )
          )
        )
        
        (map-set green-bonds
          { bond-id: bond-id }
          (merge bond-data { capital-raised: (+ (get capital-raised bond-data) net-investment) })
        )
        
        (var-set total-capital-deployed (+ (var-get total-capital-deployed) net-investment))
        
        (ok net-investment)
      )
      ERR-BOND-NOT-FOUND
    )
  )
)

;; Verifies and certifies environmental project legitimacy
(define-public (verify-environmental-project (bond-id uint))
  (let (
    (bond-details (get-bond-details bond-id))
  )
    (asserts! (is-valid-bond-id bond-id) ERR-INVALID-BOND-ID)
    
    (match bond-details
      bond-data
      (begin
        (asserts! (is-authorized-auditor tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (not (get is-verified bond-data)) ERR-IMPACT-ALREADY-REPORTED)
        
        (map-set green-bonds
          { bond-id: bond-id }
          (merge bond-data { is-verified: true })
        )
        
        (ok true)
      )
      ERR-BOND-NOT-FOUND
    )
  )
)

;; Submits environmental impact metrics for reporting period
(define-public (submit-impact-report 
  (bond-id uint) 
  (period-number uint)
  (carbon-offset-metric-tons uint)
  (energy-saved-kilowatt-hours uint)
  (water-saved-liters uint))
  (let (
    (bond-details (get-bond-details bond-id))
    (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
    (existing-report (get-impact-report bond-id period-number))
  )
    (asserts! (is-valid-bond-id bond-id) ERR-INVALID-BOND-ID)
    (asserts! (> period-number u0) ERR-INVALID-INPUT)
    
    (match bond-details
      bond-data
      (begin
        (asserts! (is-eq tx-sender (get issuer-principal bond-data)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-none existing-report) ERR-IMPACT-ALREADY-REPORTED)
        (asserts! (or (> carbon-offset-metric-tons u0) (> energy-saved-kilowatt-hours u0) (> water-saved-liters u0)) ERR-INVALID-IMPACT-DATA)
        
        (map-set impact-reports
          { bond-id: bond-id, period-number: period-number }
          {
            reporter-principal: tx-sender,
            carbon-offset-metric-tons: carbon-offset-metric-tons,
            energy-saved-kilowatt-hours: energy-saved-kilowatt-hours,
            water-saved-liters: water-saved-liters,
            report-block-time: current-time,
            is-audited: false
          }
        )
        
        (ok true)
      )
      ERR-BOND-NOT-FOUND
    )
  )
)

;; Audits and certifies environmental impact report
(define-public (audit-impact-report (bond-id uint) (period-number uint))
  (let (
    (report-details (get-impact-report bond-id period-number))
  )
    (asserts! (is-valid-bond-id bond-id) ERR-INVALID-BOND-ID)
    (asserts! (> period-number u0) ERR-INVALID-INPUT)
    
    (match report-details
      report-data
      (begin
        (asserts! (is-authorized-auditor tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (not (get is-audited report-data)) ERR-IMPACT-ALREADY-REPORTED)
        
        (map-set impact-reports
          { bond-id: bond-id, period-number: period-number }
          (merge report-data { is-audited: true })
        )
        
        (ok true)
      )
      ERR-BOND-NOT-FOUND
    )
  )
)

;; Allows investors to claim quarterly interest payments
(define-public (claim-interest-payment (bond-id uint))
  (let (
    (bond-details (get-bond-details bond-id))
    (investment-details (get-investment-position bond-id tx-sender))
    (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
  )
    (asserts! (is-valid-bond-id bond-id) ERR-INVALID-BOND-ID)
    
    (match bond-details
      bond-data
      (match investment-details
        investment-data
        (let (
          (last-claim-time (get last-payment-block-time investment-data))
          (time-elapsed (- current-time last-claim-time))
        )
          (asserts! (>= time-elapsed quarterly-payment-interval) ERR-COUPON-ALREADY-PAID)
          (asserts! (or (is-eq (get bond-status bond-data) "active") (is-eq (get bond-status bond-data) "mature")) ERR-BOND-NOT-ACTIVE)
          
          (let (
            (principal-amount (get invested-amount investment-data))
            (annual-rate (get interest-rate-bps bond-data))
            (quarterly-payment (/ (* principal-amount annual-rate) u40000))
          )
            (try! (as-contract (stx-transfer? quarterly-payment tx-sender tx-sender)))
            
            (map-set bond-investments
              { bond-id: bond-id, holder-principal: tx-sender }
              (merge investment-data { last-payment-block-time: current-time })
            )
            
            (ok quarterly-payment)
          )
        )
        ERR-BOND-NOT-FOUND
      )
      ERR-BOND-NOT-FOUND
    )
  )
)

;; Marks bond as matured when maturity date is reached
(define-public (mark-bond-matured (bond-id uint))
  (let (
    (bond-details (get-bond-details bond-id))
    (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
  )
    (asserts! (is-valid-bond-id bond-id) ERR-INVALID-BOND-ID)
    
    (match bond-details
      bond-data
      (begin
        (asserts! (is-eq tx-sender (get issuer-principal bond-data)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (>= current-time (get maturity-block-time bond-data)) ERR-BOND-NOT-ACTIVE)
        (asserts! (is-eq (get bond-status bond-data) "active") ERR-BOND-ALREADY-MATURED)
        
        (map-set green-bonds
          { bond-id: bond-id }
          (merge bond-data { bond-status: "mature" })
        )
        
        (ok true)
      )
      ERR-BOND-NOT-FOUND
    )
  )
)

;; Allows investors to redeem principal at bond maturity
(define-public (redeem-bond-principal (bond-id uint))
  (let (
    (bond-details (get-bond-details bond-id))
    (investment-details (get-investment-position bond-id tx-sender))
  )
    (asserts! (is-valid-bond-id bond-id) ERR-INVALID-BOND-ID)
    
    (match bond-details
      bond-data
      (match investment-details
        investment-data
        (begin
          (asserts! (is-eq (get bond-status bond-data) "mature") ERR-BOND-NOT-ACTIVE)
          
          (let (
            (redemption-amount (get invested-amount investment-data))
          )
            (try! (as-contract (stx-transfer? redemption-amount tx-sender tx-sender)))
            
            (map-delete bond-investments { bond-id: bond-id, holder-principal: tx-sender })
            
            (ok redemption-amount)
          )
        )
        ERR-BOND-NOT-FOUND
      )
      ERR-BOND-NOT-FOUND
    )
  )
)

;; Updates platform fee rate (admin only)
(define-public (update-platform-fee (new-fee-rate-bps uint))
  (begin
    (asserts! (is-eq tx-sender platform-administrator) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (<= new-fee-rate-bps max-platform-fee-bps) ERR-INVALID-IMPACT-DATA)
    (ok (var-set platform-fee-rate-bps new-fee-rate-bps))
  )
)