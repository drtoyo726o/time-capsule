;; Time Capsule - Decentralized Time-Locked Digital Storage Platform
;; Lock messages, assets, and data with future unlock conditions and inheritance

;; Contract Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u200))
(define-constant ERR_CAPSULE_NOT_FOUND (err u201))
(define-constant ERR_CAPSULE_LOCKED (err u202))
(define-constant ERR_INVALID_UNLOCK_TIME (err u203))
(define-constant ERR_INSUFFICIENT_PAYMENT (err u204))
(define-constant ERR_ALREADY_UNLOCKED (err u205))
(define-constant ERR_INVALID_BENEFICIARY (err u206))
(define-constant ERR_CAPSULE_NOT_EXPIRED (err u207))
(define-constant ERR_INVALID_AMOUNT (err u208))
(define-constant ERR_CONTRACT_PAUSED (err u209))

;; Data Variables
(define-data-var capsule-nonce uint u0)
(define-data-var storage-fee uint u500000) ;; 0.5 STX in microSTX
(define-data-var contract-paused bool false)
(define-data-var platform-treasury uint u0)

;; Data Maps
(define-map time-capsules
  uint
  {
    creator: principal,
    beneficiary: principal,
    unlock-block: uint,
    creation-block: uint,
    content-hash: (buff 32),
    title: (string-ascii 100),
    description: (string-utf8 500),
    locked-amount: uint,
    storage-fee-paid: uint,
    is-unlocked: bool,
    unlock-timestamp: (optional uint),
    capsule-type: (string-ascii 20),
    access-count: uint,
    metadata: (string-utf8 1000)
  }
)

(define-map capsule-inheritance
  uint
  {
    primary-heir: principal,
    secondary-heir: (optional principal),
    inheritance-delay: uint,
    inheritance-claimed: bool,
    inheritance-claim-block: (optional uint)
  }
)

(define-map user-capsule-count
  principal
  {
    created: uint,
    unlocked: uint,
    inherited: uint
  }
)

(define-map capsule-access-log
  {capsule-id: uint, user: principal}
  {
    access-time: uint,
    access-count: uint,
    last-viewed: uint
  }
)

(define-map capsule-categories
  (string-ascii 20)
  {
    total-count: uint,
    active-count: uint,
    description: (string-ascii 100)
  }
)

;; Private Functions

;; Calculate storage fee based on lock duration and content size
(define-private (calculate-storage-fee (lock-duration uint) (content-size uint))
  (let (
    (base-fee (var-get storage-fee))
    (duration-multiplier (if (> lock-duration u52560) u2 u1)) ;; 1 year = ~52,560 blocks
    (size-multiplier (if (> content-size u1000) u2 u1))
  )
    (* base-fee duration-multiplier size-multiplier)
  )
)

;; Check if capsule can be unlocked
(define-private (can-unlock-capsule (capsule-id uint) (user principal))
  (match (map-get? time-capsules capsule-id)
    capsule-data
      (and 
        (>= stacks-block-height (get unlock-block capsule-data))
        (not (get is-unlocked capsule-data))
        (or 
          (is-eq user (get creator capsule-data))
          (is-eq user (get beneficiary capsule-data))
        )
      )
    false
  )
)

;; Check inheritance eligibility
(define-private (can-claim-inheritance (capsule-id uint) (user principal))
  (match (map-get? capsule-inheritance capsule-id)
    inheritance-data
      (match (map-get? time-capsules capsule-id)
        capsule-data
          (let (
            (inheritance-unlock-block (+ (get unlock-block capsule-data) (get inheritance-delay inheritance-data)))
          )
            (and
              (>= stacks-block-height inheritance-unlock-block)
              (not (get is-unlocked capsule-data))
              (not (get inheritance-claimed inheritance-data))
              (or
                (is-eq user (get primary-heir inheritance-data))
                (match (get secondary-heir inheritance-data)
                  secondary-heir (is-eq user secondary-heir)
                  false
                )
              )
            )
          )
        false
      )
    false
  )
)

;; Update user statistics
(define-private (update-user-stats (user principal) (stat-type (string-ascii 10)))
  (let (
    (current-stats (default-to 
      {created: u0, unlocked: u0, inherited: u0}
      (map-get? user-capsule-count user)
    ))
  )
    (map-set user-capsule-count user
      (if (is-eq stat-type "created")
        (merge current-stats {created: (+ (get created current-stats) u1)})
        (if (is-eq stat-type "unlocked") 
          (merge current-stats {unlocked: (+ (get unlocked current-stats) u1)})
          (if (is-eq stat-type "inherited")
            (merge current-stats {inherited: (+ (get inherited current-stats) u1)})
            current-stats
          )
        )
      )
    )
  )
)

;; Update category statistics
(define-private (update-category-stats (category (string-ascii 20)) (increment bool))
  (let (
    (current-stats (default-to 
      {total-count: u0, active-count: u0, description: ""}
      (map-get? capsule-categories category)
    ))
  )
    (map-set capsule-categories category
      {
        total-count: (+ (get total-count current-stats) u1),
        active-count: (if increment 
          (+ (get active-count current-stats) u1)
          (if (> (get active-count current-stats) u0)
            (- (get active-count current-stats) u1)
            u0
          )
        ),
        description: (get description current-stats)
      }
    )
  )
)

;; Optimized function to batch process multiple capsules for a user
(define-private (process-user-capsules (user principal) (capsule-ids (list 10 uint)))
  (fold check-and-unlock-capsule capsule-ids {user: user, unlocked-count: u0})
)

(define-private (check-and-unlock-capsule 
  (capsule-id uint) 
  (acc {user: principal, unlocked-count: uint})
)
  (if (can-unlock-capsule capsule-id (get user acc))
    {
      user: (get user acc),
      unlocked-count: (+ (get unlocked-count acc) u1)
    }
    acc
  )
)

;; Public Functions

;; Create a time capsule
(define-public (create-capsule
  (beneficiary principal)
  (unlock-blocks uint)
  (content-hash (buff 32))
  (title (string-ascii 100))
  (description (string-utf8 500))
  (locked-amount uint)
  (capsule-type (string-ascii 20))
  (metadata (string-utf8 1000))
)
  (let (
    (capsule-id (+ (var-get capsule-nonce) u1))
    (unlock-block (+ stacks-block-height unlock-blocks))
    (content-size (len metadata))
    (required-fee (calculate-storage-fee unlock-blocks content-size))
    (total-payment (+ required-fee locked-amount))
  )
    (asserts! (not (var-get contract-paused)) ERR_CONTRACT_PAUSED)
    (asserts! (> unlock-blocks u0) ERR_INVALID_UNLOCK_TIME)
    (asserts! (not (is-eq beneficiary tx-sender)) ERR_INVALID_BENEFICIARY)
    (asserts! (> (len content-hash) u0) ERR_INVALID_AMOUNT)
    
    ;; Transfer payment to contract
    (try! (stx-transfer? total-payment tx-sender (as-contract tx-sender)))
    
    ;; Create capsule entry
    (map-set time-capsules capsule-id
      {
        creator: tx-sender,
        beneficiary: beneficiary,
        unlock-block: unlock-block,
        creation-block: stacks-block-height,
        content-hash: content-hash,
        title: title,
        description: description,
        locked-amount: locked-amount,
        storage-fee-paid: required-fee,
        is-unlocked: false,
        unlock-timestamp: none,
        capsule-type: capsule-type,
        access-count: u0,
        metadata: metadata
      }
    )
    
    ;; Update statistics
    (update-user-stats tx-sender "created")
    (update-category-stats capsule-type true)
    (var-set capsule-nonce capsule-id)
    (var-set platform-treasury (+ (var-get platform-treasury) required-fee))
    
    (print {
      event: "capsule-created",
      capsule-id: capsule-id,
      creator: tx-sender,
      beneficiary: beneficiary,
      unlock-block: unlock-block,
      capsule-type: capsule-type
    })
    (ok capsule-id)
  )
)

;; Set inheritance options for a capsule
(define-public (set-inheritance
  (capsule-id uint)
  (primary-heir principal)
  (secondary-heir (optional principal))
  (inheritance-delay uint)
)
  (let (
    (capsule-data (unwrap! (map-get? time-capsules capsule-id) ERR_CAPSULE_NOT_FOUND))
  )
    (asserts! (not (var-get contract-paused)) ERR_CONTRACT_PAUSED)
    (asserts! (is-eq tx-sender (get creator capsule-data)) ERR_UNAUTHORIZED)
    (asserts! (not (get is-unlocked capsule-data)) ERR_ALREADY_UNLOCKED)
    (asserts! (not (is-eq primary-heir (get creator capsule-data))) ERR_INVALID_BENEFICIARY)
    
    (map-set capsule-inheritance capsule-id
      {
        primary-heir: primary-heir,
        secondary-heir: secondary-heir,
        inheritance-delay: inheritance-delay,
        inheritance-claimed: false,
        inheritance-claim-block: none
      }
    )
    
    (print {
      event: "inheritance-set",
      capsule-id: capsule-id,
      primary-heir: primary-heir,
      inheritance-delay: inheritance-delay
    })
    (ok true)
  )
)

;; Unlock a time capsule
(define-public (unlock-capsule (capsule-id uint))
  (let (
    (capsule-data (unwrap! (map-get? time-capsules capsule-id) ERR_CAPSULE_NOT_FOUND))
  )
    (asserts! (not (var-get contract-paused)) ERR_CONTRACT_PAUSED)
    (asserts! (can-unlock-capsule capsule-id tx-sender) ERR_CAPSULE_LOCKED)
    
    ;; Mark capsule as unlocked
    (map-set time-capsules capsule-id
      (merge capsule-data 
        {
          is-unlocked: true,
          unlock-timestamp: (some stacks-block-height),
          access-count: (+ (get access-count capsule-data) u1)
        }
      )
    )
    
    ;; Transfer locked amount to beneficiary
    (if (> (get locked-amount capsule-data) u0)
      (try! (as-contract (stx-transfer? 
        (get locked-amount capsule-data) 
        tx-sender 
        (get beneficiary capsule-data)
      )))
      true
    )
    
    ;; Update statistics
    (update-user-stats tx-sender "unlocked")
    (update-category-stats (get capsule-type capsule-data) false)
    
    ;; Log access
    (map-set capsule-access-log 
      {capsule-id: capsule-id, user: tx-sender}
      {
        access-time: stacks-block-height,
        access-count: u1,
        last-viewed: stacks-block-height
      }
    )
    
    (print {
      event: "capsule-unlocked",
      capsule-id: capsule-id,
      unlocker: tx-sender,
      unlock-time: stacks-block-height
    })
    (ok true)
  )
)

;; Claim inheritance for an unclaimed capsule
(define-public (claim-inheritance (capsule-id uint))
  (let (
    (capsule-data (unwrap! (map-get? time-capsules capsule-id) ERR_CAPSULE_NOT_FOUND))
    (inheritance-data (unwrap! (map-get? capsule-inheritance capsule-id) ERR_CAPSULE_NOT_FOUND))
  )
    (asserts! (not (var-get contract-paused)) ERR_CONTRACT_PAUSED)
    (asserts! (can-claim-inheritance capsule-id tx-sender) ERR_UNAUTHORIZED)
    
    ;; Mark inheritance as claimed
    (map-set capsule-inheritance capsule-id
      (merge inheritance-data 
        {
          inheritance-claimed: true,
          inheritance-claim-block: (some stacks-block-height)
        }
      )
    )
    
    ;; Transfer locked amount to heir
    (if (> (get locked-amount capsule-data) u0)
      (try! (as-contract (stx-transfer? 
        (get locked-amount capsule-data) 
        tx-sender 
        tx-sender
      )))
      true
    )
    
    ;; Update statistics
    (update-user-stats tx-sender "inherited")
    
    (print {
      event: "inheritance-claimed",
      capsule-id: capsule-id,
      heir: tx-sender,
      claim-time: stacks-block-height
    })
    (ok true)
  )
)

;; Extend unlock time for owned capsules (before unlock)
(define-public (extend-unlock-time (capsule-id uint) (additional-blocks uint))
  (let (
    (capsule-data (unwrap! (map-get? time-capsules capsule-id) ERR_CAPSULE_NOT_FOUND))
    (extension-fee (calculate-storage-fee additional-blocks u500))
  )
    (asserts! (not (var-get contract-paused)) ERR_CONTRACT_PAUSED)
    (asserts! (is-eq tx-sender (get creator capsule-data)) ERR_UNAUTHORIZED)
    (asserts! (not (get is-unlocked capsule-data)) ERR_ALREADY_UNLOCKED)
    (asserts! (> additional-blocks u0) ERR_INVALID_UNLOCK_TIME)
    
    ;; Pay extension fee
    (try! (stx-transfer? extension-fee tx-sender (as-contract tx-sender)))
    
    ;; Update unlock block
    (map-set time-capsules capsule-id
      (merge capsule-data 
        {
          unlock-block: (+ (get unlock-block capsule-data) additional-blocks),
          storage-fee-paid: (+ (get storage-fee-paid capsule-data) extension-fee)
        }
      )
    )
    
    (var-set platform-treasury (+ (var-get platform-treasury) extension-fee))
    
    (print {
      event: "unlock-time-extended",
      capsule-id: capsule-id,
      additional-blocks: additional-blocks,
      new-unlock-block: (+ (get unlock-block capsule-data) additional-blocks)
    })
    (ok true)
  )
)

;; Admin Functions

;; Update storage fee (owner only)
(define-public (set-storage-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set storage-fee new-fee)
    (print {event: "storage-fee-updated", new-fee: new-fee})
    (ok true)
  )
)

;; Emergency pause (owner only)
(define-public (toggle-contract-pause)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set contract-paused (not (var-get contract-paused)))
    (print {event: "contract-pause-toggled", paused: (var-get contract-paused)})
    (ok true)
  )
)

;; Withdraw treasury (owner only)
(define-public (withdraw-treasury (amount uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (<= amount (var-get platform-treasury)) ERR_INSUFFICIENT_PAYMENT)
    
    (try! (as-contract (stx-transfer? amount tx-sender CONTRACT_OWNER)))
    (var-set platform-treasury (- (var-get platform-treasury) amount))
    
    (print {event: "treasury-withdrawal", amount: amount})
    (ok true)
  )
)

;; Read-only Functions

;; Get capsule details
(define-read-only (get-capsule (capsule-id uint))
  (map-get? time-capsules capsule-id)
)

;; Get inheritance details
(define-read-only (get-inheritance (capsule-id uint))
  (map-get? capsule-inheritance capsule-id)
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (default-to 
    {created: u0, unlocked: u0, inherited: u0}
    (map-get? user-capsule-count user)
  )
)

;; Get category statistics
(define-read-only (get-category-stats (category (string-ascii 20)))
  (map-get? capsule-categories category)
)

;; Check if capsule can be unlocked
(define-read-only (can-unlock (capsule-id uint) (user principal))
  (can-unlock-capsule capsule-id user)
)

;; Check inheritance eligibility
(define-read-only (can-inherit (capsule-id uint) (user principal))
  (can-claim-inheritance capsule-id user)
)

;; Get capsule status
(define-read-only (get-capsule-status (capsule-id uint))
  (match (map-get? time-capsules capsule-id)
    capsule-data (ok {
      is-unlocked: (get is-unlocked capsule-data),
      blocks-until-unlock: (if (>= stacks-block-height (get unlock-block capsule-data)) 
        u0 
        (- (get unlock-block capsule-data) stacks-block-height)
      ),
      unlock-block: (get unlock-block capsule-data),
      current-block: stacks-block-height,
      has-inheritance: (is-some (map-get? capsule-inheritance capsule-id)),
      access-count: (get access-count capsule-data)
    })
    ERR_CAPSULE_NOT_FOUND
  )
)

;; Get platform information
(define-read-only (get-platform-info)
  {
    storage-fee: (var-get storage-fee),
    contract-paused: (var-get contract-paused),
    total-capsules: (var-get capsule-nonce),
    treasury-balance: (var-get platform-treasury),
    contract-owner: CONTRACT_OWNER
  }
)

;; Get access log for capsule
(define-read-only (get-access-log (capsule-id uint) (user principal))
  (map-get? capsule-access-log {capsule-id: capsule-id, user: user})
)