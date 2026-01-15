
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
(define-constant err-skill-not-found (err u110))
(define-constant err-cannot-verify-self (err u111))
(define-constant err-verification-exists (err u112))
(define-constant err-invalid-skill (err u113))
(define-constant err-badge-not-found (err u114))
(define-constant err-badge-not-expired (err u115))
(define-constant err-renewal-requirement-not-met (err u116))
(define-constant err-soulbound-transfer (err u117))
(define-constant err-metadata-manager-only (err u118))
(define-constant badge-expiration-blocks u52560)
(define-constant default-token-uri "https://learning-hub.io/badge/metadata/{id}")

(define-data-var last-token-id uint u0)
(define-data-var total-learners uint u0)
(define-data-var next-path-id uint u1)
(define-data-var next-skill-id uint u1)
(define-data-var total-verifications uint u0)
(define-data-var metadata-manager principal contract-owner)

(define-map user-milestones principal (list 10 uint))
(define-map user-completed-count principal uint)
(define-map badge-metadata uint {badge-type: (string-ascii 20), milestone-requirement: uint, description: (string-ascii 100)})
(define-map user-badges principal (list 20 uint))
(define-map milestone-progress principal {completed: (list 10 uint), total: uint})

(define-map learning-paths uint {title: (string-ascii 50), description: (string-ascii 200), steps: (list 5 uint), creator: principal})
(define-map user-path-progress principal (list 10 {path-id: uint, completed-steps: (list 5 uint), completed: bool}))
(define-map path-certificates uint {path-id: uint, recipient: principal, completion-date: uint})

(define-map skills uint {name: (string-ascii 30), category: (string-ascii 20), description: (string-ascii 100)})
(define-map user-skills principal (list 15 {skill-id: uint, verified-count: uint, reputation-score: uint}))
(define-map skill-verifications {verifier: principal, verified: principal, skill-id: uint} {verified: bool, timestamp: uint})
(define-map user-reputation principal {total-verifications-given: uint, total-verifications-received: uint, reputation-score: uint})
(define-map badge-expiration uint {issued-at: uint, expires-at: uint, renewed-at: (optional uint), renewal-count: uint})
(define-map badge-soulbound uint bool)
(define-map token-uris uint (string-ascii 256))

(define-read-only (get-last-token-id)
  (ok (var-get last-token-id))
)

(define-read-only (get-token-uri (token-id uint))
  (let ((custom-uri (map-get? token-uris token-id)))
    (ok (some (default-to default-token-uri custom-uri)))
  )
)

(define-read-only (get-metadata-manager)
  (ok (var-get metadata-manager))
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

(define-read-only (get-skill (skill-id uint))
  (ok (map-get? skills skill-id))
)

(define-read-only (get-user-skills (user principal))
  (ok (default-to (list) (map-get? user-skills user)))
)

(define-read-only (get-skill-verification (verifier principal) (verified principal) (skill-id uint))
  (ok (map-get? skill-verifications {verifier: verifier, verified: verified, skill-id: skill-id}))
)

(define-read-only (get-user-reputation (user principal))
  (ok (default-to {total-verifications-given: u0, total-verifications-received: u0, reputation-score: u0} (map-get? user-reputation user)))
)

(define-read-only (get-next-skill-id)
  (ok (var-get next-skill-id))
)

(define-read-only (get-badge-expiration (token-id uint))
  (ok (map-get? badge-expiration token-id))
)

(define-read-only (is-badge-expired (token-id uint))
  (let ((expiration-data (map-get? badge-expiration token-id)))
    (match expiration-data
      exp-info (ok (> stacks-block-height (get expires-at exp-info)))
      (ok false)
    )
  )
)

(define-read-only (get-badge-renewal-count (token-id uint))
  (let ((expiration-data (map-get? badge-expiration token-id)))
    (match expiration-data
      exp-info (ok (get renewal-count exp-info))
      (ok u0)
    )
  )
)

(define-public (transfer (token-id uint) (sender principal) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender sender) err-not-token-owner)
    (let ((locked (default-to false (map-get? badge-soulbound token-id))))
      (asserts! (not locked) err-soulbound-transfer)
    )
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
    (map-set badge-soulbound new-token-id true)
    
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
    (map-set badge-soulbound new-token-id true)
    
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
    (map-set badge-soulbound new-token-id true)

    (let ((updated-badges (unwrap! (as-max-len? (append user-badge-list u3) u20) err-invalid-badge-type)))
      (map-set user-badges recipient updated-badges)
      (var-set last-token-id new-token-id)
      (ok new-token-id)
    )
  )
)

(define-public (set-badge-expiration (token-id uint))
  (let (
    (current-block stacks-block-height)
    (expiration-block (+ current-block badge-expiration-blocks))
  )
    (map-set badge-expiration token-id {
      issued-at: current-block,
      expires-at: expiration-block,
      renewed-at: none,
      renewal-count: u0
    })
    (ok true)
  )
)

(define-public (renew-badge (token-id uint))
  (let (
    (badge-owner (unwrap! (nft-get-owner? learning-badge token-id) err-badge-not-found))
    (expiration-data (unwrap! (map-get? badge-expiration token-id) err-badge-not-found))
    (current-block stacks-block-height)
    (is-expired (> current-block (get expires-at expiration-data)))
    (completed-count (default-to u0 (map-get? user-completed-count badge-owner)))
  )
    (asserts! (is-eq tx-sender badge-owner) err-not-token-owner)
    (asserts! is-expired err-badge-not-expired)
    (asserts! (>= completed-count u1) err-renewal-requirement-not-met)

    (let (
      (new-expiration-block (+ current-block badge-expiration-blocks))
      (new-renewal-count (+ (get renewal-count expiration-data) u1))
    )
      (map-set badge-expiration token-id {
        issued-at: (get issued-at expiration-data),
        expires-at: new-expiration-block,
        renewed-at: (some current-block),
        renewal-count: new-renewal-count
      })
      (ok new-renewal-count)
    )
  )
)

(define-public (batch-renew-badges (token-ids (list 10 uint)))
  (fold batch-renew-badge-iter token-ids (ok (list)))
)

(define-private (batch-renew-badge-iter (token-id uint) (previous-result (response (list 10 uint) uint)))
  (match previous-result
    success-list
      (match (renew-badge token-id)
        success (ok (unwrap! (as-max-len? (append success-list token-id) u10) (err u999)))
        error (err error)
      )
    error (err error)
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
    (map-set badge-soulbound new-token-id true)
    
    (var-set last-token-id new-token-id)
    (ok new-token-id)
  )
)

(define-public (set-badge-soulbound (token-id uint) (value bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set badge-soulbound token-id value)
    (ok value)
  )
)

(define-read-only (is-badge-soulbound (token-id uint))
  (ok (default-to false (map-get? badge-soulbound token-id)))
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

(define-public (create-skill (name (string-ascii 30)) (category (string-ascii 20)) (description (string-ascii 100)))
  (let ((skill-id (var-get next-skill-id)))
    (map-set skills skill-id {
      name: name,
      category: category,
      description: description
    })
    (var-set next-skill-id (+ skill-id u1))
    (ok skill-id)
  )
)

(define-public (claim-skill (skill-id uint))
  (let (
    (skill-info (unwrap! (map-get? skills skill-id) err-skill-not-found))
    (current-skills (default-to (list) (map-get? user-skills tx-sender)))
  )
    (let ((new-skill {skill-id: skill-id, verified-count: u0, reputation-score: u0}))
      (let ((updated-skills (unwrap! (as-max-len? (append current-skills new-skill) u15) err-invalid-skill)))
        (map-set user-skills tx-sender updated-skills)
        (ok true)
      )
    )
  )
)

(define-public (verify-skill (verified-user principal) (skill-id uint))
  (let (
    (skill-info (unwrap! (map-get? skills skill-id) err-skill-not-found))
    (verification-key {verifier: tx-sender, verified: verified-user, skill-id: skill-id})
    (existing-verification (map-get? skill-verifications verification-key))
  )
    (asserts! (not (is-eq tx-sender verified-user)) err-cannot-verify-self)
    (asserts! (is-none existing-verification) err-verification-exists)
    
    (map-set skill-verifications verification-key {
      verified: true,
      timestamp: stacks-block-height
    })
    
    (let (
      (verifier-rep (default-to {total-verifications-given: u0, total-verifications-received: u0, reputation-score: u0} (map-get? user-reputation tx-sender)))
      (verified-rep (default-to {total-verifications-given: u0, total-verifications-received: u0, reputation-score: u0} (map-get? user-reputation verified-user)))
    )
      (map-set user-reputation tx-sender {
        total-verifications-given: (+ (get total-verifications-given verifier-rep) u1),
        total-verifications-received: (get total-verifications-received verifier-rep),
        reputation-score: (+ (get reputation-score verifier-rep) u1)
      })
      
      (map-set user-reputation verified-user {
        total-verifications-given: (get total-verifications-given verified-rep),
        total-verifications-received: (+ (get total-verifications-received verified-rep) u1),
        reputation-score: (+ (get reputation-score verified-rep) u2)
      })
      
      (var-set total-verifications (+ (var-get total-verifications) u1))
      (ok true)
    )
  )
)

(define-public (update-skill-verification-count (user principal) (skill-id uint))
  (let (
    (current-skills (default-to (list) (map-get? user-skills user)))
    (updated-skills (map increment-skill-verification current-skills))
  )
    (map-set user-skills user updated-skills)
    (ok true)
  )
)

(define-private (increment-skill-verification (skill {skill-id: uint, verified-count: uint, reputation-score: uint}))
  {
    skill-id: (get skill-id skill),
    verified-count: (+ (get verified-count skill) u1),
    reputation-score: (+ (get reputation-score skill) u3)
  }
)

(define-public (get-skill-leaderboard (skill-id uint))
  (let ((skill-info (unwrap! (map-get? skills skill-id) err-skill-not-found)))
    (ok {
      skill-name: (get name skill-info),
      total-verifications: (var-get total-verifications)
    })
  )
)

(define-public (calculate-trust-score (user1 principal) (user2 principal))
  (let (
    (user1-rep (default-to {total-verifications-given: u0, total-verifications-received: u0, reputation-score: u0} (map-get? user-reputation user1)))
    (user2-rep (default-to {total-verifications-given: u0, total-verifications-received: u0, reputation-score: u0} (map-get? user-reputation user2)))
  )
    (ok {
      user1-reputation: (get reputation-score user1-rep),
      user2-reputation: (get reputation-score user2-rep),
      combined-trust: (+ (get reputation-score user1-rep) (get reputation-score user2-rep))
    })
  )
)

(define-public (get-verification-statistics)
  (ok {
    total-verifications: (var-get total-verifications),
    total-skills: (- (var-get next-skill-id) u1)
  })
)

(define-public (set-metadata-manager (new-manager principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set metadata-manager new-manager)
    (ok new-manager)
  )
)

(define-public (set-token-uri (token-id uint) (token-uri (string-ascii 256)))
  (begin
    (asserts! (is-eq tx-sender (var-get metadata-manager)) err-metadata-manager-only)
    (asserts! (is-some (nft-get-owner? learning-badge token-id)) err-badge-not-found)
    (map-set token-uris token-id token-uri)
    (ok token-uri)
  )
)

(define-public (clear-token-uri (token-id uint))
  (begin
    (asserts! (is-eq tx-sender (var-get metadata-manager)) err-metadata-manager-only)
    (asserts! (is-some (nft-get-owner? learning-badge token-id)) err-badge-not-found)
    (map-delete token-uris token-id)
    (ok true)
  )
)
