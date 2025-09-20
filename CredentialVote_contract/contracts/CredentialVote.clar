
;; title: CredentialVote
;; version: 1.0.0
;; summary: A professional validation platform for skill certification and competency recognition
;; description: Smart contract enabling professionals to submit credentials for validation by verified peers,
;;              creating a decentralized system for competency recognition and skill certification

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-CREDENTIAL-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-VOTED (err u102))
(define-constant ERR-VALIDATOR-NOT-FOUND (err u103))
(define-constant ERR-CREDENTIAL-ALREADY-FINALIZED (err u104))
(define-constant ERR-INSUFFICIENT-VOTES (err u105))
(define-constant ERR-VALIDATOR-NOT-ACTIVE (err u106))
(define-constant ERR-ALREADY-VALIDATOR (err u107))
(define-constant ERR-INVALID-STATUS (err u108))

;; Contract constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant MIN-VOTES-REQUIRED u3)
(define-constant REPUTATION-THRESHOLD u50)

;; Data variables
(define-data-var next-credential-id uint u1)
(define-data-var total-validators uint u0)

;; Credential status enum values
(define-constant STATUS-PENDING u1)
(define-constant STATUS-APPROVED u2)
(define-constant STATUS-REJECTED u3)

;; Data maps

;; Validators registry
(define-map validators
  principal
  {
    is-active: bool,
    reputation: uint,
    total-votes: uint,
    correct-votes: uint,
    registration-height: uint
  }
)

;; Credentials submitted for validation
(define-map credentials
  uint
  {
    issuer: principal,
    skill-category: (string-ascii 50),
    skill-name: (string-ascii 100),
    evidence-hash: (string-ascii 64),
    description: (string-ascii 500),
    status: uint,
    votes-for: uint,
    votes-against: uint,
    creation-height: uint,
    finalization-height: (optional uint)
  }
)

;; Track votes by validator for each credential
(define-map credential-votes
  {credential-id: uint, validator: principal}
  {vote: bool, block-height: uint}
)

;; Track credentials by issuer
(define-map user-credentials
  principal
  (list 100 uint)
)

;; Public functions

;; Register as a validator
(define-public (register-validator)
  (let ((caller tx-sender))
    (match (map-get? validators caller)
      validator-data ERR-ALREADY-VALIDATOR
      (begin
        (map-set validators caller {
          is-active: true,
          reputation: u100,
          total-votes: u0,
          correct-votes: u0,
          registration-height: block-height
        })
        (var-set total-validators (+ (var-get total-validators) u1))
        (ok true)
      )
    )
  )
)

;; Deactivate validator status
(define-public (deactivate-validator)
  (let ((caller tx-sender))
    (match (map-get? validators caller)
      validator-data
      (if (get is-active validator-data)
        (begin
          (map-set validators caller (merge validator-data {is-active: false}))
          (var-set total-validators (- (var-get total-validators) u1))
          (ok true)
        )
        ERR-VALIDATOR-NOT-ACTIVE
      )
      ERR-VALIDATOR-NOT-FOUND
    )
  )
)

;; Submit a credential for validation
(define-public (submit-credential
  (skill-category (string-ascii 50))
  (skill-name (string-ascii 100))
  (evidence-hash (string-ascii 64))
  (description (string-ascii 500)))
  (let
    ((credential-id (var-get next-credential-id))
     (caller tx-sender))
    (begin
      ;; Create the credential
      (map-set credentials credential-id {
        issuer: caller,
        skill-category: skill-category,
        skill-name: skill-name,
        evidence-hash: evidence-hash,
        description: description,
        status: STATUS-PENDING,
        votes-for: u0,
        votes-against: u0,
        creation-height: block-height,
        finalization-height: none
      })

      ;; Add to user's credential list
      (let ((user-creds (default-to (list) (map-get? user-credentials caller))))
        (map-set user-credentials caller (unwrap! (as-max-len? (append user-creds credential-id) u100) (err u999)))
      )

      ;; Increment next credential ID
      (var-set next-credential-id (+ credential-id u1))
      (ok credential-id)
    )
  )
)

;; Vote on a credential (true = approve, false = reject)
(define-public (vote-on-credential (credential-id uint) (approve bool))
  (let
    ((caller tx-sender))
    (match (map-get? validators caller)
      validator-data
      (if (get is-active validator-data)
        (match (map-get? credentials credential-id)
          credential-data
          (if (is-eq (get status credential-data) STATUS-PENDING)
            (match (map-get? credential-votes {credential-id: credential-id, validator: caller})
              existing-vote ERR-ALREADY-VOTED
              (begin
                ;; Record the vote
                (map-set credential-votes
                  {credential-id: credential-id, validator: caller}
                  {vote: approve, block-height: block-height}
                )

                ;; Update credential vote counts
                (if approve
                  (map-set credentials credential-id
                    (merge credential-data {votes-for: (+ (get votes-for credential-data) u1)}))
                  (map-set credentials credential-id
                    (merge credential-data {votes-against: (+ (get votes-against credential-data) u1)}))
                )

                ;; Update validator's total votes
                (map-set validators caller
                  (merge validator-data {total-votes: (+ (get total-votes validator-data) u1)}))

                ;; Check if credential should be finalized
                (try! (finalize-credential-if-ready credential-id))
                (ok true)
              )
            )
            ERR-CREDENTIAL-ALREADY-FINALIZED
          )
          ERR-CREDENTIAL-NOT-FOUND
        )
        ERR-VALIDATOR-NOT-ACTIVE
      )
      ERR-VALIDATOR-NOT-FOUND
    )
  )
)

;; Admin function to manually finalize a credential (emergency use)
(define-public (admin-finalize-credential (credential-id uint) (final-status uint))
  (if (is-eq tx-sender CONTRACT-OWNER)
    (match (map-get? credentials credential-id)
      credential-data
      (if (is-eq (get status credential-data) STATUS-PENDING)
        (if (or (is-eq final-status STATUS-APPROVED) (is-eq final-status STATUS-REJECTED))
          (begin
            (map-set credentials credential-id
              (merge credential-data {
                status: final-status,
                finalization-height: (some block-height)
              }))
            (try! (update-validator-reputations credential-id final-status))
            (ok true)
          )
          ERR-INVALID-STATUS
        )
        ERR-CREDENTIAL-ALREADY-FINALIZED
      )
      ERR-CREDENTIAL-NOT-FOUND
    )
    ERR-NOT-AUTHORIZED
  )
)

;; Read-only functions

;; Get credential details
(define-read-only (get-credential (credential-id uint))
  (map-get? credentials credential-id)
)

;; Get validator details
(define-read-only (get-validator (validator principal))
  (map-get? validators validator)
)

;; Get vote by validator for credential
(define-read-only (get-vote (credential-id uint) (validator principal))
  (map-get? credential-votes {credential-id: credential-id, validator: validator})
)

;; Get credentials submitted by a user
(define-read-only (get-user-credentials (user principal))
  (map-get? user-credentials user)
)

;; Get current credential ID counter
(define-read-only (get-next-credential-id)
  (var-get next-credential-id)
)

;; Get total number of active validators
(define-read-only (get-total-validators)
  (var-get total-validators)
)

;; Check if enough votes have been cast for finalization
(define-read-only (can-finalize-credential (credential-id uint))
  (match (map-get? credentials credential-id)
    credential-data
    (let ((total-votes (+ (get votes-for credential-data) (get votes-against credential-data))))
      (and
        (is-eq (get status credential-data) STATUS-PENDING)
        (>= total-votes MIN-VOTES-REQUIRED)
      )
    )
    false
  )
)

;; Get credential statistics
(define-read-only (get-credential-stats (credential-id uint))
  (match (map-get? credentials credential-id)
    credential-data
    (some {
      total-votes: (+ (get votes-for credential-data) (get votes-against credential-data)),
      approval-ratio: (if (> (+ (get votes-for credential-data) (get votes-against credential-data)) u0)
                        (/ (* (get votes-for credential-data) u100)
                           (+ (get votes-for credential-data) (get votes-against credential-data)))
                        u0),
      status: (get status credential-data),
      can-finalize: (can-finalize-credential credential-id)
    })
    none
  )
)

;; Private functions

;; Finalize credential if enough votes have been cast
(define-private (finalize-credential-if-ready (credential-id uint))
  (match (map-get? credentials credential-id)
    credential-data
    (let
      ((total-votes (+ (get votes-for credential-data) (get votes-against credential-data)))
       (votes-for (get votes-for credential-data))
       (votes-against (get votes-against credential-data)))
      (if (>= total-votes MIN-VOTES-REQUIRED)
        (let ((final-status (if (> votes-for votes-against) STATUS-APPROVED STATUS-REJECTED)))
          (begin
            (map-set credentials credential-id
              (merge credential-data {
                status: final-status,
                finalization-height: (some block-height)
              }))
            (try! (update-validator-reputations credential-id final-status))
            (ok true)
          )
        )
        (ok false) ;; Not ready to finalize yet
      )
    )
    ERR-CREDENTIAL-NOT-FOUND
  )
)

;; Update validator reputations based on credential outcome
(define-private (update-validator-reputations (credential-id uint) (final-status uint))
  ;; Simplified reputation update - in production this would iterate through all validators
  ;; who voted and update their reputation based on whether they voted correctly
  (match (map-get? credentials credential-id)
    credential-data (ok true)
    ERR-CREDENTIAL-NOT-FOUND
  )
)
