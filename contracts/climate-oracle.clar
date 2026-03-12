;; ClimateNet - Blockchain Climate Data Oracle
;; Real-time verified emissions data tracking system

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-not-found (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-insufficient-stake (err u105))
(define-constant err-cooldown-active (err u106))
(define-constant err-invalid-data (err u107))
(define-constant err-already-verified (err u108))
(define-constant err-self-verification (err u109))
(define-constant err-data-flagged (err u110))

;; Minimum stake required to become a data provider (100 STX)
(define-constant min-stake-amount u100000000)

;; Cooldown period for stake withdrawal (144 blocks ~ 1 day)
(define-constant stake-cooldown-period u144)

;; Minimum verifications required for data to be considered reliable
(define-constant min-verifications u3)

;; Data Variables
(define-data-var contract-initialized bool false)
(define-data-var total-providers uint u0)
(define-data-var total-data-points uint u0)
(define-data-var data-submission-counter uint u0)

;; Provider Data Structure
(define-map providers
  principal
  {
    authorized: bool,
    stake-amount: uint,
    registration-height: uint,
    total-submissions: uint,
    verified-submissions: uint,
    reputation-score: uint,
    withdrawal-height: (optional uint)
  }
)

;; Emissions Data Structure
(define-map emissions-data
  { data-id: uint }
  {
    provider: principal,
    source-id: (string-ascii 64),
    emissions-value: uint,
    measurement-type: (string-ascii 32),
    timestamp: uint,
    block-height: uint,
    verification-count: uint,
    flagged: bool,
    metadata: (string-ascii 256)
  }
)

;; Data Verification Records
(define-map data-verifications
  { data-id: uint, verifier: principal }
  {
    verified: bool,
    verification-timestamp: uint
  }
)

;; Source to Latest Data Mapping
(define-map source-latest-data
  (string-ascii 64)
  uint
)

;; Provider Authorization List
(define-map authorized-providers
  principal
  bool
)

;; Data Flags for Quality Control
(define-map data-flags
  { data-id: uint, flagger: principal }
  {
    reason: (string-ascii 128),
    flag-timestamp: uint
  }
)

;; Initialize Contract
(define-public (initialize-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (var-get contract-initialized)) err-already-exists)
    (var-set contract-initialized true)
    (ok true)
  )
)

;; Authorize Data Provider
(define-public (authorize-provider (provider principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-providers provider true))
  )
)

;; Revoke Provider Authorization
(define-public (revoke-provider (provider principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-providers provider false))
  )
)

;; Register as Data Provider with Stake
(define-public (register-provider (stake-amount uint))
  (let
    (
      (provider tx-sender)
    )
    (asserts! (is-authorized provider) err-not-authorized)
    (asserts! (>= stake-amount min-stake-amount) err-insufficient-stake)
    (asserts! (is-none (map-get? providers provider)) err-already-exists)
    
    (map-set providers provider {
      authorized: true,
      stake-amount: stake-amount,
      registration-height: stacks-block-height,
      total-submissions: u0,
      verified-submissions: u0,
      reputation-score: u100,
      withdrawal-height: none
    })
    
    (var-set total-providers (+ (var-get total-providers) u1))
    (ok true)
  )
)

;; Submit Emissions Data
(define-public (submit-emissions-data 
    (source-id (string-ascii 64))
    (emissions-value uint)
    (measurement-type (string-ascii 32))
    (timestamp uint)
    (metadata (string-ascii 256))
  )
  (let
    (
      (provider tx-sender)
      (provider-info (unwrap! (map-get? providers provider) err-not-authorized))
      (data-id (+ (var-get data-submission-counter) u1))
    )
    (asserts! (get authorized provider-info) err-not-authorized)
    (asserts! (> emissions-value u0) err-invalid-data)
    
    (map-set emissions-data { data-id: data-id } {
      provider: provider,
      source-id: source-id,
      emissions-value: emissions-value,
      measurement-type: measurement-type,
      timestamp: timestamp,
      block-height: stacks-block-height,
      verification-count: u0,
      flagged: false,
      metadata: metadata
    })
    
    (map-set source-latest-data source-id data-id)
    
    (map-set providers provider
      (merge provider-info { total-submissions: (+ (get total-submissions provider-info) u1) })
    )
    
    (var-set data-submission-counter data-id)
    (var-set total-data-points (+ (var-get total-data-points) u1))
    
    (ok data-id)
  )
)

;; Verify Data Submission
(define-public (verify-data (data-id uint))
  (let
    (
      (verifier tx-sender)
      (verifier-info (unwrap! (map-get? providers verifier) err-not-authorized))
      (data-info (unwrap! (map-get? emissions-data { data-id: data-id }) err-not-found))
      (data-provider (get provider data-info))
    )
    (asserts! (get authorized verifier-info) err-not-authorized)
    (asserts! (not (is-eq verifier data-provider)) err-self-verification)
    (asserts! (not (get flagged data-info)) err-data-flagged)
    (asserts! (is-none (map-get? data-verifications { data-id: data-id, verifier: verifier })) err-already-verified)
    
    (map-set data-verifications { data-id: data-id, verifier: verifier } {
      verified: true,
      verification-timestamp: stacks-block-height
    })
    
    (let
      (
        (new-verification-count (+ (get verification-count data-info) u1))
      )
      (map-set emissions-data { data-id: data-id }
        (merge data-info { verification-count: new-verification-count })
      )
      
      (if (>= new-verification-count min-verifications)
        (let
          (
            (provider-info (unwrap! (map-get? providers data-provider) err-not-found))
          )
          (map-set providers data-provider
            (merge provider-info {
              verified-submissions: (+ (get verified-submissions provider-info) u1),
              reputation-score: (+ (get reputation-score provider-info) u10)
            })
          )
          (ok true)
        )
        (ok true)
      )
    )
  )
)

;; Flag Data for Review
(define-public (flag-data (data-id uint) (reason (string-ascii 128)))
  (let
    (
      (flagger tx-sender)
      (flagger-info (unwrap! (map-get? providers flagger) err-not-authorized))
      (data-info (unwrap! (map-get? emissions-data { data-id: data-id }) err-not-found))
    )
    (asserts! (get authorized flagger-info) err-not-authorized)
    
    (map-set data-flags { data-id: data-id, flagger: flagger } {
      reason: reason,
      flag-timestamp: stacks-block-height
    })
    
    (map-set emissions-data { data-id: data-id }
      (merge data-info { flagged: true })
    )
    
    (ok true)
  )
)

;; Initiate Stake Withdrawal
(define-public (initiate-stake-withdrawal)
  (let
    (
      (provider tx-sender)
      (provider-info (unwrap! (map-get? providers provider) err-not-found))
    )
    (asserts! (is-none (get withdrawal-height provider-info)) err-cooldown-active)
    
    (map-set providers provider
      (merge provider-info { withdrawal-height: (some stacks-block-height) })
    )
    
    (ok true)
  )
)

;; Complete Stake Withdrawal
(define-public (complete-stake-withdrawal)
  (let
    (
      (provider tx-sender)
      (provider-info (unwrap! (map-get? providers provider) err-not-found))
      (withdrawal-height (unwrap! (get withdrawal-height provider-info) err-not-found))
    )
    (asserts! (>= stacks-block-height (+ withdrawal-height stake-cooldown-period)) err-cooldown-active)
    
    (map-delete providers provider)
    (var-set total-providers (- (var-get total-providers) u1))
    
    (ok (get stake-amount provider-info))
  )
)

;; Increase Provider Stake
(define-public (increase-stake (additional-amount uint))
  (let
    (
      (provider tx-sender)
      (provider-info (unwrap! (map-get? providers provider) err-not-found))
    )
    (asserts! (> additional-amount u0) err-invalid-amount)
    
    (map-set providers provider
      (merge provider-info {
        stake-amount: (+ (get stake-amount provider-info) additional-amount)
      })
    )
    
    (ok true)
  )
)

;; Read-only Functions

;; Check if provider is authorized
(define-read-only (is-authorized (provider principal))
  (default-to false (map-get? authorized-providers provider))
)

;; Get Provider Information
(define-read-only (get-provider-info (provider principal))
  (map-get? providers provider)
)

;; Get Emissions Data
(define-read-only (get-emissions-data (data-id uint))
  (map-get? emissions-data { data-id: data-id })
)

;; Get Latest Data for Source
(define-read-only (get-latest-data-for-source (source-id (string-ascii 64)))
  (match (map-get? source-latest-data source-id)
    latest-id (map-get? emissions-data { data-id: latest-id })
    none
  )
)

;; Get Verification Status
(define-read-only (get-verification-status (data-id uint) (verifier principal))
  (map-get? data-verifications { data-id: data-id, verifier: verifier })
)

;; Get Data Flag
(define-read-only (get-data-flag (data-id uint) (flagger principal))
  (map-get? data-flags { data-id: data-id, flagger: flagger })
)

;; Get Total Providers
(define-read-only (get-total-providers)
  (ok (var-get total-providers))
)

;; Get Total Data Points
(define-read-only (get-total-data-points)
  (ok (var-get total-data-points))
)

;; Get Current Data ID Counter
(define-read-only (get-data-counter)
  (ok (var-get data-submission-counter))
)

;; Check if Data is Verified
(define-read-only (is-data-verified (data-id uint))
  (match (map-get? emissions-data { data-id: data-id })
    data-info (ok (>= (get verification-count data-info) min-verifications))
    (err err-not-found)
  )
)

;; Get Provider Reputation
(define-read-only (get-provider-reputation (provider principal))
  (match (map-get? providers provider)
    provider-info (ok (get reputation-score provider-info))
    (err err-not-found)
  )
)

;; Check Contract Initialization Status
(define-read-only (is-contract-initialized)
  (ok (var-get contract-initialized))
)

;; Get Minimum Stake Requirement
(define-read-only (get-min-stake)
  (ok min-stake-amount)
)

;; Get Stake Cooldown Period
(define-read-only (get-cooldown-period)
  (ok stake-cooldown-period)
)

;; Get Minimum Verifications Required
(define-read-only (get-min-verifications)
  (ok min-verifications)
)

;; title: climate-oracle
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

