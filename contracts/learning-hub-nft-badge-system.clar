
(define-non-fungible-token learning-badge uint)

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-token-owner (err u101))
(define-constant err-invalid-badge-type (err u102))
(define-constant err-milestone-not-completed (err u103))
(define-constant err-badge-already-earned (err u104))
(define-constant err-invalid-milestone (err u105))
(define-constant err-path-not-found (err u106))
(define-constant err-prerequisite-not-met (err u107))
(define-constant err-path-already-completed (err u108))
(define-constant err-invalid-path-step (err u109))

(define-data-var last-token-id uint u0)
(define-data-var total-learners uint u0)
(define-data-var next-path-id uint u1)

(define-map user-milestones principal (list 10 uint))
(define-map user-completed-count principal uint)
(define-map badge-metadata uint {badge-type: (string-ascii 20), milestone-requirement: uint, description: (string-ascii 100)})
(define-map user-badges principal (list 20 uint))
(define-map milestone-progress principal {completed: (list 10 uint), total: uint})

(define-map learning-paths uint {title: (string-ascii 50), description: (string-ascii 200), steps: (list 5 uint), creator: principal})
(define-map user-path-progress principal (list 10 {path-id: uint, completed-steps: (list 5 uint), completed: bool}))
(define-map path-certificates uint {path-id: uint, recipient: principal, completion-date: uint})

(define-read-only (get-last-token-id)
  (ok (var-get last-token-id))
)

(define-read-only (get-token-uri (token-id uint))
  (ok (some "https://learning-hub.io/badge/metadata/{id}"))
)

(define-read-only (get-owner (token-id uint))
  (ok (nft-get-owner? learning-badge token-id))
)

(define-read-only (get-total-learners)
  (ok (var-get total-learners))
)

(define-read-only (get-user-milestones (user principal))
  (ok (default-to (list) (map-get? user-milestones user)))
)

(define-read-only (get-user-badges (user principal))
  (ok (default-to (list) (map-get? user-badges user)))
)

(define-read-only (get-user-completed-count (user principal))
  (ok (default-to u0 (map-get? user-completed-count user)))
)

(define-read-only (get-badge-metadata (badge-id uint))
  (ok (map-get? badge-metadata badge-id))
)

(define-read-only (get-milestone-progress (user principal))
  (ok (map-get? milestone-progress user))
)

(define-read-only (get-learning-path (path-id uint))
  (ok (map-get? learning-paths path-id))
)

(define-read-only (get-user-path-progress (user principal))
  (ok (default-to (list) (map-get? user-path-progress user)))
)

(define-read-only (get-path-certificate (cert-id uint))
  (ok (map-get? path-certificates cert-id))
)

(define-read-only (get-next-path-id)
  (ok (var-get next-path-id))
)

(define-public (transfer (token-id uint) (sender principal) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender sender) err-not-token-owner)
    (nft-transfer? learning-badge token-id sender recipient)
  )
)

(define-public (register-learner)
  (let ((current-milestones (default-to (list) (map-get? user-milestones tx-sender))))
    (if (is-eq (len current-milestones) u0)
      (begin
        (map-set user-milestones tx-sender (list))
        (map-set user-completed-count tx-sender u0)
        (map-set milestone-progress tx-sender {completed: (list), total: u0})
        (var-set total-learners (+ (var-get total-learners) u1))
        (ok true)
      )
      (ok false)
    )
  )
)

(define-public (complete-milestone (milestone-id uint))
  (let (
    (current-milestones (default-to (list) (map-get? user-milestones tx-sender)))
    (current-count (default-to u0 (map-get? user-completed-count tx-sender)))
    (current-progress (default-to {completed: (list), total: u0} (map-get? milestone-progress tx-sender)))
  )
    (asserts! (and (>= milestone-id u1) (<= milestone-id u10)) err-invalid-milestone)
    (asserts! (is-none (index-of current-milestones milestone-id)) err-milestone-not-completed)
    
    (let ((updated-milestones (unwrap! (as-max-len? (append current-milestones milestone-id) u10) err-invalid-milestone)))
      (map-set user-milestones tx-sender updated-milestones)
      (map-set user-completed-count tx-sender (+ current-count u1))
      (map-set milestone-progress tx-sender {
        completed: (get completed current-progress),
        total: (+ (get total current-progress) u1)
      })
      (ok true)
    )
  )
)

(define-public (award-bronze-badge (recipient principal))
  (let (
    (completed-count (default-to u0 (map-get? user-completed-count recipient)))
    (user-badge-list (default-to (list) (map-get? user-badges recipient)))
    (new-token-id (+ (var-get last-token-id) u1))
  )
    (asserts! (>= completed-count u3) err-milestone-not-completed)
    (asserts! (is-none (index-of user-badge-list u1)) err-badge-already-earned)
    
    (try! (nft-mint? learning-badge new-token-id recipient))
    (map-set badge-metadata new-token-id {
      badge-type: "Bronze",
      milestone-requirement: u3,
      description: "Completed 3 learning milestones"
    })
    
    (let ((updated-badges (unwrap! (as-max-len? (append user-badge-list u1) u20) err-invalid-badge-type)))
      (map-set user-badges recipient updated-badges)
      (var-set last-token-id new-token-id)
      (ok new-token-id)
    )
  )
)

(define-public (award-silver-badge (recipient principal))
  (let (
    (completed-count (default-to u0 (map-get? user-completed-count recipient)))
    (user-badge-list (default-to (list) (map-get? user-badges recipient)))
    (new-token-id (+ (var-get last-token-id) u1))
  )
    (asserts! (>= completed-count u5) err-milestone-not-completed)
    (asserts! (is-none (index-of user-badge-list u2)) err-badge-already-earned)
    
    (try! (nft-mint? learning-badge new-token-id recipient))
    (map-set badge-metadata new-token-id {
      badge-type: "Silver",
      milestone-requirement: u5,
      description: "Completed 5 learning milestones"
    })
    
    (let ((updated-badges (unwrap! (as-max-len? (append user-badge-list u2) u20) err-invalid-badge-type)))
      (map-set user-badges recipient updated-badges)
      (var-set last-token-id new-token-id)
      (ok new-token-id)
    )
  )
)

(define-public (award-gold-badge (recipient principal))
  (let (
    (completed-count (default-to u0 (map-get? user-completed-count recipient)))
    (user-badge-list (default-to (list) (map-get? user-badges recipient)))
    (new-token-id (+ (var-get last-token-id) u1))
  )
    (asserts! (>= completed-count u10) err-milestone-not-completed)
    (asserts! (is-none (index-of user-badge-list u3)) err-badge-already-earned)
    
    (try! (nft-mint? learning-badge new-token-id recipient))
    (map-set badge-metadata new-token-id {
      badge-type: "Gold",
      milestone-requirement: u10,
      description: "Completed 10 learning milestones"
    })
    
    (let ((updated-badges (unwrap! (as-max-len? (append user-badge-list u3) u20) err-invalid-badge-type)))
      (map-set user-badges recipient updated-badges)
      (var-set last-token-id new-token-id)
      (ok new-token-id)
    )
  )
)

(define-public (batch-complete-milestones (milestone-ids (list 5 uint)))
  (fold batch-complete-milestone-iter milestone-ids (ok (list)))
)

(define-private (batch-complete-milestone-iter (milestone-id uint) (previous-result (response (list 5 uint) uint)))
  (match previous-result
    success-list 
      (match (complete-milestone milestone-id)
        success (ok (unwrap! (as-max-len? (append success-list milestone-id) u5) (err u999)))
        error (err error)
      )
    error (err error)
  )
)

(define-public (check-badge-eligibility (user principal))
  (let ((completed-count (default-to u0 (map-get? user-completed-count user))))
    (ok {
      bronze: (>= completed-count u3),
      silver: (>= completed-count u5),
      gold: (>= completed-count u10),
      completed-milestones: completed-count
    })
  )
)

(define-public (get-leaderboard)
  (ok {
    total-learners: (var-get total-learners),
    total-badges: (var-get last-token-id)
  })
)

(define-public (create-learning-path (title (string-ascii 50)) (description (string-ascii 200)) (steps (list 5 uint)))
  (let ((path-id (var-get next-path-id)))
    (map-set learning-paths path-id {
      title: title,
      description: description,
      steps: steps,
      creator: tx-sender
    })
    (var-set next-path-id (+ path-id u1))
    (ok path-id)
  )
)

(define-public (enroll-in-path (path-id uint))
  (let (
    (path-info (unwrap! (map-get? learning-paths path-id) err-path-not-found))
    (current-progress (default-to (list) (map-get? user-path-progress tx-sender)))
  )
    (asserts! (is-none (index-of current-progress {path-id: path-id, completed-steps: (list), completed: false})) err-path-already-completed)
    
    (let ((new-progress {path-id: path-id, completed-steps: (list), completed: false}))
      (let ((updated-progress (unwrap! (as-max-len? (append current-progress new-progress) u10) err-invalid-path-step)))
        (map-set user-path-progress tx-sender updated-progress)
        (ok true)
      )
    )
  )
)

(define-public (complete-path-step (path-id uint) (step-id uint))
  (let (
    (path-info (unwrap! (map-get? learning-paths path-id) err-path-not-found))
    (current-progress (default-to (list) (map-get? user-path-progress tx-sender)))
    (path-steps (get steps path-info))
  )
    (asserts! (is-some (index-of path-steps step-id)) err-invalid-path-step)
    
    (let ((updated-progress (map update-path-progress current-progress)))
      (map-set user-path-progress tx-sender updated-progress)
      (ok true)
    )
  )
)

(define-private (update-path-progress (progress-item {path-id: uint, completed-steps: (list 5 uint), completed: bool}))
  progress-item
)

(define-public (award-path-certificate (recipient principal) (path-id uint))
  (let (
    (path-info (unwrap! (map-get? learning-paths path-id) err-path-not-found))
    (user-progress (default-to (list) (map-get? user-path-progress recipient)))
    (new-token-id (+ (var-get last-token-id) u1))
    (path-steps (get steps path-info))
  )
    (asserts! (check-path-completion recipient path-id) err-prerequisite-not-met)
    
    (try! (nft-mint? learning-badge new-token-id recipient))
    (map-set path-certificates new-token-id {
      path-id: path-id,
      recipient: recipient,
      completion-date: stacks-block-height
    })
    
    (map-set badge-metadata new-token-id {
      badge-type: "Certificate",
      milestone-requirement: u0,
      description: (get title path-info)
    })
    
    (var-set last-token-id new-token-id)
    (ok new-token-id)
  )
)

(define-private (check-path-completion (user principal) (path-id uint))
  (let (
    (user-progress (default-to (list) (map-get? user-path-progress user)))
    (path-info (unwrap! (map-get? learning-paths path-id) false))
    (required-steps (get steps path-info))
  )
    (match (find-path-progress user-progress path-id)
      path-progress (get completed path-progress)
      false
    )
  )
)

(define-private (find-path-progress (progress-list (list 10 {path-id: uint, completed-steps: (list 5 uint), completed: bool})) (target-path-id uint))
  (fold find-matching-path progress-list none)
)

(define-private (find-matching-path 
  (item {path-id: uint, completed-steps: (list 5 uint), completed: bool}) 
  (current (optional {path-id: uint, completed-steps: (list 5 uint), completed: bool}))
)
  (if (is-eq (get path-id item) u1)
    (some item)
    current
  )
)

(define-public (get-path-statistics)
  (ok {
    total-paths: (- (var-get next-path-id) u1),
    total-certificates: (var-get last-token-id)
  })
)
