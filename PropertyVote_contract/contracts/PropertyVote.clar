
;; title: PropertyVote
;; version: 1.0.0
;; summary: A homeowner democracy platform for community rules and neighborhood governance
;; description: This contract enables homeowners to register, create proposals, and vote on community rules and neighborhood governance decisions

;; Error constants
(define-constant ERR-UNAUTHORIZED (err u401))
(define-constant ERR-ALREADY-REGISTERED (err u402))
(define-constant ERR-NOT-REGISTERED (err u403))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u404))
(define-constant ERR-VOTING-CLOSED (err u405))
(define-constant ERR-ALREADY-VOTED (err u406))
(define-constant ERR-INVALID-PROPOSAL (err u407))
(define-constant ERR-INSUFFICIENT-STAKE (err u408))

;; Contract constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant MIN-REGISTRATION-STAKE u100000) ;; 0.1 STX in microSTX
(define-constant VOTING-PERIOD u1440) ;; 1440 blocks (~1 week assuming 10-minute blocks)
(define-constant QUORUM-PERCENTAGE u25) ;; 25% of registered homeowners needed for quorum

;; Data variables
(define-data-var proposal-counter uint u0)
(define-data-var total-homeowners uint u0)

;; Data maps
;; Homeowner registration: principal -> registration info
(define-map homeowners principal {
    registered-at: uint,
    stake: uint,
    property-address: (string-ascii 200),
    active: bool
})

;; Proposals: proposal-id -> proposal info
(define-map proposals uint {
    creator: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    category: (string-ascii 50),
    created-at: uint,
    voting-ends-at: uint,
    yes-votes: uint,
    no-votes: uint,
    total-voters: uint,
    executed: bool,
    passed: bool
})

;; Votes: (proposal-id, voter) -> vote
(define-map votes {proposal-id: uint, voter: principal} {
    vote: bool, ;; true = yes, false = no
    voted-at: uint,
    stake-weight: uint
})

;; Public functions

;; Register as a homeowner
(define-public (register-homeowner (property-address (string-ascii 200)))
    (let (
        (caller tx-sender)
        (stake-amount (stx-get-balance caller))
    )
        ;; Check if already registered
        (asserts! (is-none (map-get? homeowners caller)) ERR-ALREADY-REGISTERED)

        ;; Check minimum stake requirement
        (asserts! (>= stake-amount MIN-REGISTRATION-STAKE) ERR-INSUFFICIENT-STAKE)

        ;; Register the homeowner
        (map-set homeowners caller {
            registered-at: block-height,
            stake: stake-amount,
            property-address: property-address,
            active: true
        })

        ;; Increment total homeowners count
        (var-set total-homeowners (+ (var-get total-homeowners) u1))

        (ok true)
    )
)

;; Create a new proposal
(define-public (create-proposal (title (string-ascii 100)) (description (string-ascii 500)) (category (string-ascii 50)))
    (let (
        (caller tx-sender)
        (proposal-id (+ (var-get proposal-counter) u1))
        (voting-end (+ block-height VOTING-PERIOD))
    )
        ;; Check if caller is registered homeowner
        (asserts! (is-registered-homeowner caller) ERR-NOT-REGISTERED)

        ;; Create the proposal
        (map-set proposals proposal-id {
            creator: caller,
            title: title,
            description: description,
            category: category,
            created-at: block-height,
            voting-ends-at: voting-end,
            yes-votes: u0,
            no-votes: u0,
            total-voters: u0,
            executed: false,
            passed: false
        })

        ;; Increment proposal counter
        (var-set proposal-counter proposal-id)

        (ok proposal-id)
    )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-yes bool))
    (let (
        (caller tx-sender)
        (homeowner-info (unwrap! (map-get? homeowners caller) ERR-NOT-REGISTERED))
        (proposal-info (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
        (stake-weight (get stake homeowner-info))
    )
        ;; Check if homeowner is registered and active
        (asserts! (get active homeowner-info) ERR-NOT-REGISTERED)

        ;; Check if voting is still open
        (asserts! (<= block-height (get voting-ends-at proposal-info)) ERR-VOTING-CLOSED)

        ;; Check if user hasn't voted yet
        (asserts! (is-none (map-get? votes {proposal-id: proposal-id, voter: caller})) ERR-ALREADY-VOTED)

        ;; Record the vote
        (map-set votes {proposal-id: proposal-id, voter: caller} {
            vote: vote-yes,
            voted-at: block-height,
            stake-weight: stake-weight
        })

        ;; Update proposal vote counts
        (map-set proposals proposal-id
            (merge proposal-info {
                yes-votes: (if vote-yes
                    (+ (get yes-votes proposal-info) stake-weight)
                    (get yes-votes proposal-info)),
                no-votes: (if vote-yes
                    (get no-votes proposal-info)
                    (+ (get no-votes proposal-info) stake-weight)),
                total-voters: (+ (get total-voters proposal-info) u1)
            })
        )

        (ok true)
    )
)

;; Finalize a proposal (can be called by anyone after voting period ends)
(define-public (finalize-proposal (proposal-id uint))
    (let (
        (proposal-info (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
        (total-votes (+ (get yes-votes proposal-info) (get no-votes proposal-info)))
        (required-quorum (/ (* (var-get total-homeowners) QUORUM-PERCENTAGE) u100))
        (proposal-passed (and
            (>= (get total-voters proposal-info) required-quorum)
            (> (get yes-votes proposal-info) (get no-votes proposal-info))
        ))
    )
        ;; Check if voting period has ended
        (asserts! (> block-height (get voting-ends-at proposal-info)) ERR-VOTING-CLOSED)

        ;; Check if not already executed
        (asserts! (not (get executed proposal-info)) ERR-INVALID-PROPOSAL)

        ;; Update proposal status
        (map-set proposals proposal-id
            (merge proposal-info {
                executed: true,
                passed: proposal-passed
            })
        )

        (ok proposal-passed)
    )
)

;; Deactivate homeowner (only contract owner)
(define-public (deactivate-homeowner (homeowner principal))
    (let (
        (homeowner-info (unwrap! (map-get? homeowners homeowner) ERR-NOT-REGISTERED))
    )
        ;; Only contract owner can deactivate
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)

        ;; Deactivate the homeowner
        (map-set homeowners homeowner
            (merge homeowner-info {active: false})
        )

        ;; Decrease total homeowners count if they were active
        (if (get active homeowner-info)
            (var-set total-homeowners (- (var-get total-homeowners) u1))
            true
        )

        (ok true)
    )
)

;; Read-only functions

;; Check if a principal is a registered and active homeowner
(define-read-only (is-registered-homeowner (homeowner principal))
    (match (map-get? homeowners homeowner)
        info (get active info)
        false
    )
)

;; Get homeowner information
(define-read-only (get-homeowner-info (homeowner principal))
    (map-get? homeowners homeowner)
)

;; Get proposal information
(define-read-only (get-proposal-info (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get vote information
(define-read-only (get-vote-info (proposal-id uint) (voter principal))
    (map-get? votes {proposal-id: proposal-id, voter: voter})
)

;; Get current proposal counter
(define-read-only (get-proposal-counter)
    (var-get proposal-counter)
)

;; Get total number of registered homeowners
(define-read-only (get-total-homeowners)
    (var-get total-homeowners)
)

;; Check if proposal has reached quorum
(define-read-only (has-quorum (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal-info
            (let (
                (required-quorum (/ (* (var-get total-homeowners) QUORUM-PERCENTAGE) u100))
            )
                (>= (get total-voters proposal-info) required-quorum)
            )
        false
    )
)

;; Get proposal results
(define-read-only (get-proposal-results (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal-info
            (some {
                proposal-id: proposal-id,
                yes-votes: (get yes-votes proposal-info),
                no-votes: (get no-votes proposal-info),
                total-voters: (get total-voters proposal-info),
                quorum-met: (has-quorum proposal-id),
                passed: (get passed proposal-info),
                executed: (get executed proposal-info)
            })
        none
    )
)
