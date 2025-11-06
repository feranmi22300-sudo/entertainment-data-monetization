;; Entertainment Data Analytics Platform

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-insufficient-balance (err u103))

;; Data Variables
(define-data-var content-counter uint u0)
(define-data-var license-counter uint u0)

;; Data Maps
(define-map audience-insights
  { content-id: uint }
  {
    content-owner: principal,
    content-type: (string-ascii 50),
    total-views: uint,
    unique-viewers: uint,
    engagement-rate: uint,
    demographic-data: (string-ascii 200),
    last-updated: uint
  }
)

(define-map content-performance
  { content-id: uint, period-id: uint }
  {
    period-start: uint,
    period-end: uint,
    revenue-generated: uint,
    view-count: uint,
    average-watch-time: uint,
    retention-rate: uint
  }
)

(define-map licensing-opportunities
  { license-id: uint }
  {
    content-id: uint,
    licensee: principal,
    license-type: (string-ascii 50),
    territory: (string-ascii 100),
    license-fee: uint,
    start-date: uint,
    end-date: uint,
    status: (string-ascii 20)
  }
)

(define-map revenue-optimization
  { content-id: uint }
  {
    base-revenue: uint,
    optimized-revenue: uint,
    revenue-streams: (string-ascii 200),
    optimization-strategy: (string-ascii 200),
    projected-growth: uint
  }
)

(define-map data-access-rights
  { accessor: principal }
  { authorized: bool, access-level: uint }
)

;; Authorization Functions
(define-public (grant-data-access (accessor principal) (access-level uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set data-access-rights { accessor: accessor } { authorized: true, access-level: access-level }))
  )
)

(define-public (revoke-data-access (accessor principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set data-access-rights { accessor: accessor } { authorized: false, access-level: u0 }))
  )
)

(define-read-only (has-data-access (accessor principal))
  (default-to false (get authorized (map-get? data-access-rights { accessor: accessor })))
)

;; Audience Insights Functions
(define-public (register-content
  (content-type (string-ascii 50))
  (demographic-data (string-ascii 200)))
  (let
    (
      (content-id (+ (var-get content-counter) u1))
    )
    (map-set audience-insights
      { content-id: content-id }
      {
        content-owner: tx-sender,
        content-type: content-type,
        total-views: u0,
        unique-viewers: u0,
        engagement-rate: u0,
        demographic-data: demographic-data,
        last-updated: burn-block-height
      }
    )
    
    (var-set content-counter content-id)
    (ok content-id)
  )
)

(define-public (update-audience-metrics
  (content-id uint)
  (views uint)
  (unique-viewers uint)
  (engagement-rate uint))
  (let
    (
      (content (unwrap! (map-get? audience-insights { content-id: content-id }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get content-owner content)) (has-data-access tx-sender)) err-unauthorized)
    
    (ok (map-set audience-insights
      { content-id: content-id }
      (merge content {
        total-views: (+ (get total-views content) views),
        unique-viewers: unique-viewers,
        engagement-rate: engagement-rate,
        last-updated: burn-block-height
      })
    ))
  )
)

;; Content Performance Functions
(define-public (record-performance
  (content-id uint)
  (period-id uint)
  (period-start uint)
  (period-end uint)
  (revenue-generated uint)
  (view-count uint)
  (average-watch-time uint)
  (retention-rate uint))
  (let
    (
      (content (unwrap! (map-get? audience-insights { content-id: content-id }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get content-owner content)) (has-data-access tx-sender)) err-unauthorized)
    
    (ok (map-set content-performance
      { content-id: content-id, period-id: period-id }
      {
        period-start: period-start,
        period-end: period-end,
        revenue-generated: revenue-generated,
        view-count: view-count,
        average-watch-time: average-watch-time,
        retention-rate: retention-rate
      }
    ))
  )
)

;; Licensing Opportunities Functions
(define-public (create-licensing-opportunity
  (content-id uint)
  (licensee principal)
  (license-type (string-ascii 50))
  (territory (string-ascii 100))
  (license-fee uint)
  (start-date uint)
  (end-date uint))
  (let
    (
      (license-id (+ (var-get license-counter) u1))
      (content (unwrap! (map-get? audience-insights { content-id: content-id }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get content-owner content))) err-unauthorized)
    
    (map-set licensing-opportunities
      { license-id: license-id }
      {
        content-id: content-id,
        licensee: licensee,
        license-type: license-type,
        territory: territory,
        license-fee: license-fee,
        start-date: start-date,
        end-date: end-date,
        status: "pending"
      }
    )
    
    (var-set license-counter license-id)
    (ok license-id)
  )
)

(define-public (update-license-status (license-id uint) (new-status (string-ascii 20)))
  (let
    (
      (license (unwrap! (map-get? licensing-opportunities { license-id: license-id }) err-not-found))
      (content (unwrap! (map-get? audience-insights { content-id: (get content-id license) }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get content-owner content)) (is-eq tx-sender (get licensee license))) err-unauthorized)
    
    (ok (map-set licensing-opportunities
      { license-id: license-id }
      (merge license { status: new-status })
    ))
  )
)

;; Revenue Optimization Functions
(define-public (set-revenue-optimization
  (content-id uint)
  (base-revenue uint)
  (optimized-revenue uint)
  (revenue-streams (string-ascii 200))
  (optimization-strategy (string-ascii 200))
  (projected-growth uint))
  (let
    (
      (content (unwrap! (map-get? audience-insights { content-id: content-id }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get content-owner content)) (has-data-access tx-sender)) err-unauthorized)
    
    (ok (map-set revenue-optimization
      { content-id: content-id }
      {
        base-revenue: base-revenue,
        optimized-revenue: optimized-revenue,
        revenue-streams: revenue-streams,
        optimization-strategy: optimization-strategy,
        projected-growth: projected-growth
      }
    ))
  )
)

;; Read-Only Functions
(define-read-only (get-audience-insights (content-id uint))
  (ok (map-get? audience-insights { content-id: content-id }))
)

(define-read-only (get-content-performance (content-id uint) (period-id uint))
  (ok (map-get? content-performance { content-id: content-id, period-id: period-id }))
)

(define-read-only (get-licensing-opportunity (license-id uint))
  (ok (map-get? licensing-opportunities { license-id: license-id }))
)

(define-read-only (get-revenue-optimization (content-id uint))
  (ok (map-get? revenue-optimization { content-id: content-id }))
)

(define-read-only (get-content-count)
  (ok (var-get content-counter))
)

(define-read-only (get-license-count)
  (ok (var-get license-counter))
)

