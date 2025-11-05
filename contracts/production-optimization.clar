(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-status (err u102))

(define-map client-facilities
  { facility-id: uint }
  {
    client: principal,
    facility-name: (string-ascii 100),
    product-type: (string-ascii 100),
    process-optimization-status: (string-ascii 50),
    equipment-selection-status: (string-ascii 50),
    quality-system-status: (string-ascii 50),
    regulatory-compliance-status: (string-ascii 50),
    active: bool
  }
)

(define-map process-optimizations
  { facility-id: uint, process-id: uint }
  {
    process-name: (string-ascii 100),
    current-efficiency: uint,
    target-efficiency: uint,
    recommendations: (string-ascii 256),
    implementation-status: (string-ascii 50)
  }
)

(define-map equipment-recommendations
  { facility-id: uint, equipment-id: uint }
  {
    equipment-type: (string-ascii 100),
    manufacturer: (string-ascii 100),
    capacity: uint,
    cost-estimate: uint,
    approval-status: (string-ascii 50)
  }
)

(define-map quality-systems
  { facility-id: uint }
  {
    system-type: (string-ascii 100),
    certification-target: (string-ascii 100),
    implementation-progress: uint,
    audit-ready: bool
  }
)

(define-data-var facility-nonce uint u0)

(define-public (register-facility (client principal) (facility-name (string-ascii 100)) (product-type (string-ascii 100)))
  (let ((facility-id (+ (var-get facility-nonce) u1)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set client-facilities
      { facility-id: facility-id }
      {
        client: client,
        facility-name: facility-name,
        product-type: product-type,
        process-optimization-status: "assessment",
        equipment-selection-status: "pending",
        quality-system-status: "planning",
        regulatory-compliance-status: "review",
        active: true
      }
    )
    (var-set facility-nonce facility-id)
    (ok facility-id)
  )
)

(define-public (add-process-optimization (facility-id uint) (process-id uint) (process-name (string-ascii 100)) (current-efficiency uint) (target-efficiency uint) (recommendations (string-ascii 256)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-some (map-get? client-facilities { facility-id: facility-id })) err-not-found)
    (ok (map-set process-optimizations
      { facility-id: facility-id, process-id: process-id }
      {
        process-name: process-name,
        current-efficiency: current-efficiency,
        target-efficiency: target-efficiency,
        recommendations: recommendations,
        implementation-status: "planned"
      }
    ))
  )
)

(define-public (update-process-status (facility-id uint) (process-id uint) (status (string-ascii 50)))
  (let ((process (unwrap! (map-get? process-optimizations { facility-id: facility-id, process-id: process-id }) err-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set process-optimizations
      { facility-id: facility-id, process-id: process-id }
      (merge process { implementation-status: status })
    ))
  )
)

(define-public (recommend-equipment (facility-id uint) (equipment-id uint) (equipment-type (string-ascii 100)) (manufacturer (string-ascii 100)) (capacity uint) (cost-estimate uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-some (map-get? client-facilities { facility-id: facility-id })) err-not-found)
    (ok (map-set equipment-recommendations
      { facility-id: facility-id, equipment-id: equipment-id }
      {
        equipment-type: equipment-type,
        manufacturer: manufacturer,
        capacity: capacity,
        cost-estimate: cost-estimate,
        approval-status: "pending-review"
      }
    ))
  )
)

(define-public (update-equipment-approval (facility-id uint) (equipment-id uint) (status (string-ascii 50)))
  (let ((equipment (unwrap! (map-get? equipment-recommendations { facility-id: facility-id, equipment-id: equipment-id }) err-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set equipment-recommendations
      { facility-id: facility-id, equipment-id: equipment-id }
      (merge equipment { approval-status: status })
    ))
  )
)

(define-public (setup-quality-system (facility-id uint) (system-type (string-ascii 100)) (certification-target (string-ascii 100)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-some (map-get? client-facilities { facility-id: facility-id })) err-not-found)
    (ok (map-set quality-systems
      { facility-id: facility-id }
      {
        system-type: system-type,
        certification-target: certification-target,
        implementation-progress: u0,
        audit-ready: false
      }
    ))
  )
)

(define-public (update-quality-progress (facility-id uint) (progress uint) (audit-ready bool))
  (let ((quality-system (unwrap! (map-get? quality-systems { facility-id: facility-id }) err-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set quality-systems
      { facility-id: facility-id }
      (merge quality-system { implementation-progress: progress, audit-ready: audit-ready })
    ))
  )
)

(define-public (update-facility-status (facility-id uint) (process-status (string-ascii 50)) (equipment-status (string-ascii 50)) (quality-status (string-ascii 50)) (compliance-status (string-ascii 50)))
  (let ((facility (unwrap! (map-get? client-facilities { facility-id: facility-id }) err-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set client-facilities
      { facility-id: facility-id }
      (merge facility { 
        process-optimization-status: process-status,
        equipment-selection-status: equipment-status,
        quality-system-status: quality-status,
        regulatory-compliance-status: compliance-status
      })
    ))
  )
)

(define-read-only (get-facility (facility-id uint))
  (ok (map-get? client-facilities { facility-id: facility-id }))
)

(define-read-only (get-process-optimization (facility-id uint) (process-id uint))
  (ok (map-get? process-optimizations { facility-id: facility-id, process-id: process-id }))
)

(define-read-only (get-equipment-recommendation (facility-id uint) (equipment-id uint))
  (ok (map-get? equipment-recommendations { facility-id: facility-id, equipment-id: equipment-id }))
)

(define-read-only (get-quality-system (facility-id uint))
  (ok (map-get? quality-systems { facility-id: facility-id }))
)

(define-read-only (get-facility-count)
  (ok (var-get facility-nonce))
)
