;; Traffic Offender Registry Smart Contract
;; A transparent system for recording traffic violations and eliminating corruption in fine administration

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-unauthorized (err u101))
(define-constant err-invalid-violation (err u102))
(define-constant err-already-paid (err u103))
(define-constant err-invalid-payment (err u104))
(define-constant err-not-found (err u105))
(define-constant err-invalid-amount (err u106))
(define-constant err-license-suspended (err u107))
(define-constant err-invalid-authority (err u108))
(define-constant err-duplicate-violation (err u109))
(define-constant err-invalid-license (err u110))

;; Authority roles
(define-constant role-officer u1)
(define-constant role-supervisor u2)
(define-constant role-administrator u3)

;; Violation severity levels
(define-constant severity-minor u1)
(define-constant severity-moderate u2)
(define-constant severity-major u3)
(define-constant severity-critical u4)

;; Data Variables
(define-data-var violation-nonce uint u0)
(define-data-var total-fines-collected uint u0)
(define-data-var total-violations-recorded uint u0)
(define-data-var system-active bool true)

;; Data Maps

;; Stores detailed violation records
(define-map violations
  { violation-id: uint }
  {
    offender-license: (string-ascii 20),
    offense-type: (string-ascii 50),
    fine-amount: uint,
    location: (string-ascii 100),
    timestamp: uint,
    recording-officer: principal,
    is-paid: bool,
    payment-timestamp: uint,
    severity: uint,
    points-assessed: uint,
    vehicle-plate: (string-ascii 15),
    notes: (string-ascii 200)
  }
)

;; Maintains offender profiles and history
(define-map offenders
  { license-number: (string-ascii 20) }
  {
    total-violations: uint,
    total-fines: uint,
    total-paid: uint,
    outstanding-balance: uint,
    license-suspended: bool,
    suspension-reason: (string-ascii 100),
    total-points: uint,
    first-violation-timestamp: uint,
    last-violation-timestamp: uint,
    payment-history-count: uint
  }
)

;; Authorized personnel with role assignments
(define-map authorities
  { officer: principal }
  {
    role: uint,
    badge-number: (string-ascii 20),
    assigned-jurisdiction: (string-ascii 50),
    active: bool,
    violations-recorded: uint,
    added-by: principal,
    added-timestamp: uint
  }
)

;; License to violation mapping for quick lookups
(define-map license-violations
  { license-number: (string-ascii 20), index: uint }
  { violation-id: uint }
)

;; Payment records for audit trail
(define-map payments
  { payment-id: uint }
  {
    violation-id: uint,
    license-number: (string-ascii 20),
    amount: uint,
    timestamp: uint,
    payment-method: (string-ascii 20),
    processed-by: principal
  }
)

(define-data-var payment-nonce uint u0)

;; Private Functions

(define-private (is-authorized (caller principal) (minimum-role uint))
  (let ((authority-data (map-get? authorities { officer: caller })))
    (match authority-data
      authority-info
        (and 
          (get active authority-info)
          (>= (get role authority-info) minimum-role)
        )
      false
    )
  )
)

(define-private (increment-violation-nonce)
  (let ((current-nonce (var-get violation-nonce)))
    (var-set violation-nonce (+ current-nonce u1))
    current-nonce
  )
)

(define-private (increment-payment-nonce)
  (let ((current-nonce (var-get payment-nonce)))
    (var-set payment-nonce (+ current-nonce u1))
    current-nonce
  )
)

(define-private (calculate-points (severity uint))
  (if (is-eq severity severity-minor)
    u2
    (if (is-eq severity severity-moderate)
      u4
      (if (is-eq severity severity-major)
        u6
        u10
      )
    )
  )
)

;; Read-only Functions

(define-read-only (get-violation-details (violation-id uint))
  (map-get? violations { violation-id: violation-id })
)

(define-read-only (get-offender-record (license-number (string-ascii 20)))
  (map-get? offenders { license-number: license-number })
)

(define-read-only (get-authority-info (officer principal))
  (map-get? authorities { officer: officer })
)

(define-read-only (get-license-violation (license-number (string-ascii 20)) (index uint))
  (map-get? license-violations { license-number: license-number, index: index })
)

(define-read-only (get-payment-record (payment-id uint))
  (map-get? payments { payment-id: payment-id })
)

(define-read-only (get-total-violations)
  (var-get total-violations-recorded)
)

(define-read-only (get-total-fines-collected)
  (var-get total-fines-collected)
)

(define-read-only (is-license-suspended (license-number (string-ascii 20)))
  (match (map-get? offenders { license-number: license-number })
    offender-data (get license-suspended offender-data)
    false
  )
)

(define-read-only (get-outstanding-balance (license-number (string-ascii 20)))
  (match (map-get? offenders { license-number: license-number })
    offender-data (ok (get outstanding-balance offender-data))
    err-not-found
  )
)

(define-read-only (check-authority (officer principal))
  (is-authorized officer role-officer)
)

(define-read-only (get-system-status)
  {
    active: (var-get system-active),
    total-violations: (var-get total-violations-recorded),
    total-fines-collected: (var-get total-fines-collected),
    next-violation-id: (var-get violation-nonce)
  }
)

;; Public Functions

;; Initialize contract owner as administrator
(define-public (initialize-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set authorities
      { officer: contract-owner }
      {
        role: role-administrator,
        badge-number: "ADMIN-001",
        assigned-jurisdiction: "SYSTEM",
        active: true,
        violations-recorded: u0,
        added-by: contract-owner,
        added-timestamp: stacks-block-height
      }
    )
    (ok true)
  )
)

;; Add authorized personnel
(define-public (add-authority 
    (officer principal) 
    (role uint) 
    (badge-number (string-ascii 20))
    (jurisdiction (string-ascii 50))
  )
  (begin
    (asserts! (is-authorized tx-sender role-administrator) err-unauthorized)
    (asserts! (<= role role-administrator) err-invalid-authority)
    (map-set authorities
      { officer: officer }
      {
        role: role,
        badge-number: badge-number,
        assigned-jurisdiction: jurisdiction,
        active: true,
        violations-recorded: u0,
        added-by: tx-sender,
        added-timestamp: stacks-block-height
      }
    )
    (ok true)
  )
)

;; Deactivate authority
(define-public (deactivate-authority (officer principal))
  (let ((authority-data (unwrap! (map-get? authorities { officer: officer }) err-not-found)))
    (asserts! (is-authorized tx-sender role-administrator) err-unauthorized)
    (map-set authorities
      { officer: officer }
      (merge authority-data { active: false })
    )
    (ok true)
  )
)

;; Register a new traffic violation
(define-public (register-violation
    (license-number (string-ascii 20))
    (offense-type (string-ascii 50))
    (fine-amount uint)
    (location (string-ascii 100))
    (severity uint)
    (vehicle-plate (string-ascii 15))
    (notes (string-ascii 200))
  )
  (let
    (
      (violation-id (increment-violation-nonce))
      (points (calculate-points severity))
      (current-offender (default-to
        {
          total-violations: u0,
          total-fines: u0,
          total-paid: u0,
          outstanding-balance: u0,
          license-suspended: false,
          suspension-reason: "",
          total-points: u0,
          first-violation-timestamp: stacks-block-height,
          last-violation-timestamp: stacks-block-height,
          payment-history-count: u0
        }
        (map-get? offenders { license-number: license-number })
      ))
      (authority-data (unwrap! (map-get? authorities { officer: tx-sender }) err-unauthorized))
    )
    (asserts! (var-get system-active) err-unauthorized)
    (asserts! (is-authorized tx-sender role-officer) err-unauthorized)
    (asserts! (> fine-amount u0) err-invalid-amount)
    (asserts! (<= severity severity-critical) err-invalid-violation)
    
    ;; Record violation
    (map-set violations
      { violation-id: violation-id }
      {
        offender-license: license-number,
        offense-type: offense-type,
        fine-amount: fine-amount,
        location: location,
        timestamp: stacks-block-height,
        recording-officer: tx-sender,
        is-paid: false,
        payment-timestamp: u0,
        severity: severity,
        points-assessed: points,
        vehicle-plate: vehicle-plate,
        notes: notes
      }
    )
    
    ;; Update offender record
    (map-set offenders
      { license-number: license-number }
      {
        total-violations: (+ (get total-violations current-offender) u1),
        total-fines: (+ (get total-fines current-offender) fine-amount),
        total-paid: (get total-paid current-offender),
        outstanding-balance: (+ (get outstanding-balance current-offender) fine-amount),
        license-suspended: (get license-suspended current-offender),
        suspension-reason: (get suspension-reason current-offender),
        total-points: (+ (get total-points current-offender) points),
        first-violation-timestamp: (get first-violation-timestamp current-offender),
        last-violation-timestamp: stacks-block-height,
        payment-history-count: (get payment-history-count current-offender)
      }
    )
    
    ;; Add to license-violations index
    (map-set license-violations
      { license-number: license-number, index: (get total-violations current-offender) }
      { violation-id: violation-id }
    )
    
    ;; Update authority statistics
    (map-set authorities
      { officer: tx-sender }
      (merge authority-data { violations-recorded: (+ (get violations-recorded authority-data) u1) })
    )
    
    ;; Update global counters
    (var-set total-violations-recorded (+ (var-get total-violations-recorded) u1))
    
    (ok violation-id)
  )
)

;; Record payment for a violation
(define-public (record-payment
    (violation-id uint)
    (payment-amount uint)
    (payment-method (string-ascii 20))
  )
  (let
    (
      (violation-data (unwrap! (map-get? violations { violation-id: violation-id }) err-not-found))
      (license-number (get offender-license violation-data))
      (offender-data (unwrap! (map-get? offenders { license-number: license-number }) err-not-found))
      (payment-id (increment-payment-nonce))
    )
    (asserts! (not (get is-paid violation-data)) err-already-paid)
    (asserts! (is-eq payment-amount (get fine-amount violation-data)) err-invalid-payment)
    (asserts! (> payment-amount u0) err-invalid-amount)
    
    ;; Update violation status
    (map-set violations
      { violation-id: violation-id }
      (merge violation-data 
        { 
          is-paid: true,
          payment-timestamp: stacks-block-height
        }
      )
    )
    
    ;; Update offender balance
    (map-set offenders
      { license-number: license-number }
      (merge offender-data
        {
          total-paid: (+ (get total-paid offender-data) payment-amount),
          outstanding-balance: (- (get outstanding-balance offender-data) payment-amount),
          payment-history-count: (+ (get payment-history-count offender-data) u1)
        }
      )
    )
    
    ;; Record payment transaction
    (map-set payments
      { payment-id: payment-id }
      {
        violation-id: violation-id,
        license-number: license-number,
        amount: payment-amount,
        timestamp: stacks-block-height,
        payment-method: payment-method,
        processed-by: tx-sender
      }
    )
    
    ;; Update total fines collected
    (var-set total-fines-collected (+ (var-get total-fines-collected) payment-amount))
    
    (ok payment-id)
  )
)

;; Suspend driver license
(define-public (suspend-license
    (license-number (string-ascii 20))
    (reason (string-ascii 100))
  )
  (let
    (
      (offender-data (unwrap! (map-get? offenders { license-number: license-number }) err-not-found))
    )
    (asserts! (is-authorized tx-sender role-supervisor) err-unauthorized)
    (asserts! (not (get license-suspended offender-data)) err-license-suspended)
    
    (map-set offenders
      { license-number: license-number }
      (merge offender-data
        {
          license-suspended: true,
          suspension-reason: reason
        }
      )
    )
    (ok true)
  )
)

;; Reinstate driver license
(define-public (reinstate-license (license-number (string-ascii 20)))
  (let
    (
      (offender-data (unwrap! (map-get? offenders { license-number: license-number }) err-not-found))
    )
    (asserts! (is-authorized tx-sender role-administrator) err-unauthorized)
    (asserts! (get license-suspended offender-data) err-invalid-violation)
    (asserts! (is-eq (get outstanding-balance offender-data) u0) err-invalid-payment)
    
    (map-set offenders
      { license-number: license-number }
      (merge offender-data
        {
          license-suspended: false,
          suspension-reason: ""
        }
      )
    )
    (ok true)
  )
)

;; Toggle system status (emergency shutdown)
(define-public (toggle-system-status)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set system-active (not (var-get system-active)))
    (ok (var-get system-active))
  )
)

;; Update violation notes (for corrections or additional info)
(define-public (update-violation-notes
    (violation-id uint)
    (new-notes (string-ascii 200))
  )
  (let
    (
      (violation-data (unwrap! (map-get? violations { violation-id: violation-id }) err-not-found))
    )
    (asserts! (is-authorized tx-sender role-supervisor) err-unauthorized)
    (asserts! (is-eq tx-sender (get recording-officer violation-data)) err-unauthorized)
    
    (map-set violations
      { violation-id: violation-id }
      (merge violation-data { notes: new-notes })
    )
    (ok true)
  )
)

;; title: traffic-registry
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

