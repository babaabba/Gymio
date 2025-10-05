;; Gymio - Decentralized Fitness Program Marketplace
;; A smart contract for sharing, purchasing, and tracking workout programs

;; Constants
(define-constant HUB_ADMINISTRATOR tx-sender)
(define-constant ERR_PERMISSION_DENIED (err u100))
(define-constant ERR_PROGRAM_NOT_FOUND (err u101))
(define-constant ERR_ALREADY_EXISTS (err u102))
(define-constant ERR_INVALID_PAYMENT (err u103))
(define-constant ERR_WALLET_INSUFFICIENT (err u104))
(define-constant ERR_INVALID_DURATION (err u105))
(define-constant ERR_INVALID_TYPE (err u106))

;; Data Variables
(define-data-var next-program-id uint u1)
(define-data-var marketplace-cut uint u275) ;; 2.75% in basis points
(define-data-var total-programs uint u0)

;; Data Maps
(define-map workout-programs
  { program-id: uint }
  {
    trainer: principal,
    program-title: (string-ascii 100),
    program-description: (string-ascii 500),
    content-link: (string-ascii 100),
    weeks-duration: uint,
    fitness-category: (string-ascii 50),
    enrollment-fee: uint,
    free-access: bool,
    created-block: uint,
    total-enrollments: uint,
    total-income: uint
  }
)

(define-map trainer-accounts
  { trainer: principal }
  {
    trainer-alias: (string-ascii 50),
    trainer-credentials: (string-ascii 200),
    programs-created: uint,
    total-earnings: uint,
    verified-trainer: bool
  }
)

(define-map program-enrollments
  { member: principal, program-id: uint }
  {
    enrolled-block: uint,
    fee-paid: uint
  }
)

(define-map program-saves
  { member: principal, program-id: uint }
  {
    saved-block: uint
  }
)

(define-map program-statistics
  { program-id: uint }
  {
    saves: uint,
    completions: uint,
    feedback: uint
  }
)

;; Authorization Functions
(define-private (is-hub-administrator)
  (is-eq tx-sender HUB_ADMINISTRATOR)
)

(define-private (is-program-trainer (program-id uint))
  (match (map-get? workout-programs { program-id: program-id })
    program-data (is-eq tx-sender (get trainer program-data))
    false
  )
)

;; Public Functions

;; Create trainer account
(define-public (create-trainer-account (trainer-alias (string-ascii 50)) (trainer-credentials (string-ascii 200)))
  (let ((trainer tx-sender))
    (asserts! (is-none (map-get? trainer-accounts { trainer: trainer })) ERR_ALREADY_EXISTS)
    (ok (map-set trainer-accounts
      { trainer: trainer }
      {
        trainer-alias: trainer-alias,
        trainer-credentials: trainer-credentials,
        programs-created: u0,
        total-earnings: u0,
        verified-trainer: false
      }
    ))
  )
)

;; Update trainer account
(define-public (update-trainer-account (trainer-alias (string-ascii 50)) (trainer-credentials (string-ascii 200)))
  (let ((trainer tx-sender))
    (match (map-get? trainer-accounts { trainer: trainer })
      account-info (ok (map-set trainer-accounts
        { trainer: trainer }
        (merge account-info { trainer-alias: trainer-alias, trainer-credentials: trainer-credentials })
      ))
      ERR_PROGRAM_NOT_FOUND
    )
  )
)

;; Launch workout program
(define-public (launch-program 
  (program-title (string-ascii 100))
  (program-description (string-ascii 500))
  (content-link (string-ascii 100))
  (weeks-duration uint)
  (fitness-category (string-ascii 50))
  (enrollment-fee uint)
  (free-access bool)
)
  (let 
    (
      (program-id (var-get next-program-id))
      (trainer tx-sender)
    )
    (asserts! (> weeks-duration u0) ERR_INVALID_DURATION)
    (asserts! (>= enrollment-fee u0) ERR_INVALID_PAYMENT)
    
    ;; Create program
    (map-set workout-programs
      { program-id: program-id }
      {
        trainer: trainer,
        program-title: program-title,
        program-description: program-description,
        content-link: content-link,
        weeks-duration: weeks-duration,
        fitness-category: fitness-category,
        enrollment-fee: enrollment-fee,
        free-access: free-access,
        created-block: stacks-block-height,
        total-enrollments: u0,
        total-income: u0
      }
    )
    
    ;; Initialize statistics
    (map-set program-statistics
      { program-id: program-id }
      {
        saves: u0,
        completions: u0,
        feedback: u0
      }
    )
    
    ;; Update trainer account
    (match (map-get? trainer-accounts { trainer: trainer })
      account-info (map-set trainer-accounts
        { trainer: trainer }
        (merge account-info { programs-created: (+ (get programs-created account-info) u1) })
      )
      ;; Create account if doesn't exist
      (map-set trainer-accounts
        { trainer: trainer }
        {
          trainer-alias: "",
          trainer-credentials: "",
          programs-created: u1,
          total-earnings: u0,
          verified-trainer: false
        }
      )
    )
    
    ;; Update counters
    (var-set next-program-id (+ program-id u1))
    (var-set total-programs (+ (var-get total-programs) u1))
    
    (ok program-id)
  )
)

;; Enroll in program
(define-public (enroll-in-program (program-id uint))
  (match (map-get? workout-programs { program-id: program-id })
    program-data
    (let
      (
        (enrollment-fee (get enrollment-fee program-data))
        (trainer (get trainer program-data))
        (member tx-sender)
        (marketplace-fee (/ (* enrollment-fee (var-get marketplace-cut)) u10000))
        (trainer-revenue (- enrollment-fee marketplace-fee))
      )
      (asserts! (> enrollment-fee u0) ERR_INVALID_PAYMENT)
      (asserts! (not (is-eq member trainer)) ERR_PERMISSION_DENIED)
      (asserts! (is-none (map-get? program-enrollments { member: member, program-id: program-id })) ERR_ALREADY_EXISTS)
      
      ;; Transfer STX to trainer
      (try! (stx-transfer? trainer-revenue member trainer))
      
      ;; Transfer marketplace fee
      (try! (stx-transfer? marketplace-fee member HUB_ADMINISTRATOR))
      
      ;; Record enrollment
      (map-set program-enrollments
        { member: member, program-id: program-id }
        {
          enrolled-block: stacks-block-height,
          fee-paid: enrollment-fee
        }
      )
      
      ;; Update program income
      (map-set workout-programs
        { program-id: program-id }
        (merge program-data { total-income: (+ (get total-income program-data) trainer-revenue), total-enrollments: (+ (get total-enrollments program-data) u1) })
      )
      
      ;; Update trainer earnings
      (match (map-get? trainer-accounts { trainer: trainer })
        account-info (map-set trainer-accounts
          { trainer: trainer }
          (merge account-info { total-earnings: (+ (get total-earnings account-info) trainer-revenue) })
        )
        true
      )
      
      (ok true)
    )
    ERR_PROGRAM_NOT_FOUND
  )
)

;; Save a program
(define-public (save-program (program-id uint))
  (match (map-get? workout-programs { program-id: program-id })
    program-data
    (let ((member tx-sender))
      (asserts! (is-none (map-get? program-saves { member: member, program-id: program-id })) ERR_ALREADY_EXISTS)
      
      ;; Record save
      (map-set program-saves
        { member: member, program-id: program-id }
        { saved-block: stacks-block-height }
      )
      
      ;; Update statistics
      (match (map-get? program-statistics { program-id: program-id })
        stats-data (map-set program-statistics
          { program-id: program-id }
          (merge stats-data { saves: (+ (get saves stats-data) u1) })
        )
        true
      )
      
      (ok true)
    )
    ERR_PROGRAM_NOT_FOUND
  )
)

;; Unsave a program
(define-public (unsave-program (program-id uint))
  (match (map-get? workout-programs { program-id: program-id })
    program-data
    (let ((member tx-sender))
      (asserts! (is-some (map-get? program-saves { member: member, program-id: program-id })) ERR_PROGRAM_NOT_FOUND)
      
      ;; Remove save
      (map-delete program-saves { member: member, program-id: program-id })
      
      ;; Update statistics
      (match (map-get? program-statistics { program-id: program-id })
        stats-data (map-set program-statistics
          { program-id: program-id }
          (merge stats-data { saves: (- (get saves stats-data) u1) })
        )
        true
      )
      
      (ok true)
    )
    ERR_PROGRAM_NOT_FOUND
  )
)

;; Track program completion
(define-public (complete-program (program-id uint))
  (match (map-get? workout-programs { program-id: program-id })
    program-data
    (begin
      ;; Update statistics
      (match (map-get? program-statistics { program-id: program-id })
        stats-data (map-set program-statistics
          { program-id: program-id }
          (merge stats-data { completions: (+ (get completions stats-data) u1) })
        )
        true
      )
      
      (ok true)
    )
    ERR_PROGRAM_NOT_FOUND
  )
)

;; Admin Functions
(define-public (set-marketplace-cut (new-cut uint))
  (begin
    (asserts! (is-hub-administrator) ERR_PERMISSION_DENIED)
    (asserts! (<= new-cut u1000) ERR_INVALID_PAYMENT) ;; Max 10%
    (var-set marketplace-cut new-cut)
    (ok true)
  )
)

(define-public (verify-trainer (trainer principal))
  (begin
    (asserts! (is-hub-administrator) ERR_PERMISSION_DENIED)
    (match (map-get? trainer-accounts { trainer: trainer })
      account-info (ok (map-set trainer-accounts
        { trainer: trainer }
        (merge account-info { verified-trainer: true })
      ))
      ERR_PROGRAM_NOT_FOUND
    )
  )
)

;; Read-only Functions
(define-read-only (get-program-details (program-id uint))
  (map-get? workout-programs { program-id: program-id })
)

(define-read-only (get-trainer-account (trainer principal))
  (map-get? trainer-accounts { trainer: trainer })
)

(define-read-only (get-program-statistics (program-id uint))
  (map-get? program-statistics { program-id: program-id })
)

(define-read-only (is-enrolled (member principal) (program-id uint))
  (is-some (map-get? program-enrollments { member: member, program-id: program-id }))
)

(define-read-only (has-saved (member principal) (program-id uint))
  (is-some (map-get? program-saves { member: member, program-id: program-id }))
)

(define-read-only (can-access-program (member principal) (program-id uint))
  (match (map-get? workout-programs { program-id: program-id })
    program-data
    (or
      (get free-access program-data)
      (is-eq member (get trainer program-data))
      (is-some (map-get? program-enrollments { member: member, program-id: program-id }))
    )
    false
  )
)

(define-read-only (get-marketplace-cut)
  (var-get marketplace-cut)
)

(define-read-only (get-total-programs)
  (var-get total-programs)
)

(define-read-only (get-next-program-id)
  (var-get next-program-id)
)