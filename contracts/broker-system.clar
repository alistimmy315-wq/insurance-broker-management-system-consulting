(define-data-var next-broker-id uint u0)
(define-data-var next-workflow-id uint u0)
(define-data-var total-configs-deployed uint u0)

(define-map brokers
  { broker-id: uint }
  {
    broker-name: (string-ascii 100),
    consultant-principal: principal,
    system-type: (string-ascii 50),
    implementation-status: (string-ascii 20),
    user-count: uint,
    training-completion: uint
  }
)

(define-map configurations
  { broker-id: uint, config-id: uint }
  {
    config-name: (string-ascii 50),
    module-type: (string-ascii 30),
    configuration-data: (string-ascii 200),
    applied: bool,
    applied-date: uint
  }
)

(define-map workflows
  { broker-id: uint, workflow-id: uint }
  {
    workflow-name: (string-ascii 50),
    workflow-type: (string-ascii 30),
    steps-count: uint,
    active: bool
  }
)

(define-public (register-broker (broker-name (string-ascii 100)) (system-type (string-ascii 50)))
  (let ((broker-id (var-get next-broker-id)))
    (if (> (len broker-name) u0)
      (begin
        (map-insert brokers
          { broker-id: broker-id }
          {
            broker-name: broker-name,
            consultant-principal: tx-sender,
            system-type: system-type,
            implementation-status: "planning",
            user-count: u0,
            training-completion: u0
          }
        )
        (var-set next-broker-id (+ broker-id u1))
        (ok broker-id)
      )
      (err u1)
    )
  )
)

(define-public (add-configuration (broker-id uint) (config-name (string-ascii 50)) (module-type (string-ascii 30)) (config-data (string-ascii 200)))
  (match (map-get? brokers { broker-id: broker-id })
    broker (let ((config-id (var-get next-workflow-id)))
      (map-insert configurations
        { broker-id: broker-id, config-id: config-id }
        {
          config-name: config-name,
          module-type: module-type,
          configuration-data: config-data,
          applied: false,
          applied-date: u0
        }
      )
      (var-set next-workflow-id (+ config-id u1))
      (ok config-id)
    )
    (err u2)
  )
)

(define-public (apply-configuration (broker-id uint) (config-id uint))
  (match (map-get? configurations { broker-id: broker-id, config-id: config-id })
    config (begin
      (map-insert configurations
        { broker-id: broker-id, config-id: config-id }
        (merge config { applied: true, applied-date: u1 })
      )
      (var-set total-configs-deployed (+ (var-get total-configs-deployed) u1))
      (ok true)
    )
    (err u3)
  )
)

(define-public (create-workflow (broker-id uint) (workflow-name (string-ascii 50)) (workflow-type (string-ascii 30)) (steps-count uint))
  (let ((workflow-id (var-get next-workflow-id)))
    (match (map-get? brokers { broker-id: broker-id })
      broker (if (> steps-count u0)
        (begin
          (map-insert workflows
            { broker-id: broker-id, workflow-id: workflow-id }
            {
              workflow-name: workflow-name,
              workflow-type: workflow-type,
              steps-count: steps-count,
              active: false
            }
          )
          (var-set next-workflow-id (+ workflow-id u1))
          (ok workflow-id)
        )
        (err u4)
      )
      (err u2)
    )
  )
)

(define-public (activate-workflow (broker-id uint) (workflow-id uint))
  (match (map-get? workflows { broker-id: broker-id, workflow-id: workflow-id })
    workflow (begin
      (map-insert workflows
        { broker-id: broker-id, workflow-id: workflow-id }
        (merge workflow { active: true })
      )
      (ok true)
    )
    (err u5)
  )
)

(define-public (update-user-training (broker-id uint) (user-count uint) (training-completion uint))
  (match (map-get? brokers { broker-id: broker-id })
    broker (if (<= training-completion u100)
      (begin
        (map-insert brokers
          { broker-id: broker-id }
          (merge broker { user-count: user-count, training-completion: training-completion })
        )
        (ok true)
      )
      (err u6)
    )
    (err u2)
  )
)

(define-public (update-implementation-status (broker-id uint) (status (string-ascii 20)))
  (match (map-get? brokers { broker-id: broker-id })
    broker (begin
      (map-insert brokers
        { broker-id: broker-id }
        (merge broker { implementation-status: status })
      )
      (ok true)
    )
    (err u2)
  )
)

(define-read-only (get-broker (broker-id uint))
  (map-get? brokers { broker-id: broker-id })
)

(define-read-only (get-configuration (broker-id uint) (config-id uint))
  (map-get? configurations { broker-id: broker-id, config-id: config-id })
)

(define-read-only (get-workflow (broker-id uint) (workflow-id uint))
  (map-get? workflows { broker-id: broker-id, workflow-id: workflow-id })
)

(define-read-only (get-deployment-count)
  (ok (var-get total-configs-deployed))
)

