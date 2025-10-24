;; title: PropertyDAO
;; version: 1.0.0
;; summary: Homeowner governance protocol for residential association rules
;; description: A decentralized governance system allowing homeowners to create, vote on, and execute proposals for association rules

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-member (err u101))
(define-constant err-already-member (err u102))
(define-constant err-proposal-not-found (err u103))
(define-constant err-already-voted (err u104))
(define-constant err-voting-closed (err u105))
(define-constant err-proposal-not-passed (err u106))
(define-constant err-already-executed (err u107))
(define-constant err-invalid-voting-period (err u108))

;; Voting parameters
(define-constant min-voting-period u144) ;; ~1 day in blocks
(define-constant max-voting-period u4320) ;; ~30 days in blocks
(define-constant quorum-percentage u50) ;; 50% quorum required

;; data vars
;;
(define-data-var proposal-count uint u0)
(define-data-var member-count uint u0)

;; data maps
;;

;; Member registry - tracks homeowners in the association
(define-map members
    principal
    {
        joined-at: uint,
        active: bool
    }
)

;; Proposals for association rules
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        created-at: uint,
        voting-end: uint,
        votes-for: uint,
        votes-against: uint,
        executed: bool,
        passed: bool
    }
)

;; Track votes by member for each proposal
(define-map votes
    {proposal-id: uint, voter: principal}
    {vote: bool, voted-at: uint}
)

;; public functions
;;

;; Register as a member of the homeowner association
(define-public (register-member)
    (let
        (
            (caller tx-sender)
        )
        (asserts! (is-none (map-get? members caller)) err-already-member)
        (map-set members caller {
            joined-at: stacks-block-height,
            active: true
        })
        (var-set member-count (+ (var-get member-count) u1))
        (ok true)
    )
)

;; Deactivate membership (can only be done by the member themselves)
(define-public (deactivate-membership)
    (let
        (
            (caller tx-sender)
            (member-data (unwrap! (map-get? members caller) err-not-member))
        )
        (asserts! (get active member-data) err-not-member)
        (map-set members caller (merge member-data {active: false}))
        (var-set member-count (- (var-get member-count) u1))
        (ok true)
    )
)

;; Create a new proposal for association rules
(define-public (create-proposal (title (string-ascii 100)) (description (string-ascii 500)) (voting-period uint))
    (let
        (
            (caller tx-sender)
            (proposal-id (+ (var-get proposal-count) u1))
            (member-data (unwrap! (map-get? members caller) err-not-member))
        )
        (asserts! (get active member-data) err-not-member)
        (asserts! (and (>= voting-period min-voting-period) (<= voting-period max-voting-period)) err-invalid-voting-period)

        (map-set proposals proposal-id {
            proposer: caller,
            title: title,
            description: description,
            created-at: stacks-block-height,
            voting-end: (+ stacks-block-height voting-period),
            votes-for: u0,
            votes-against: u0,
            executed: false,
            passed: false
        })

        (var-set proposal-count proposal-id)
        (ok proposal-id)
    )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
    (let
        (
            (caller tx-sender)
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
            (member-data (unwrap! (map-get? members caller) err-not-member))
        )
        (asserts! (get active member-data) err-not-member)
        (asserts! (<= stacks-block-height (get voting-end proposal)) err-voting-closed)
        (asserts! (is-none (map-get? votes {proposal-id: proposal-id, voter: caller})) err-already-voted)

        ;; Record the vote
        (map-set votes {proposal-id: proposal-id, voter: caller} {
            vote: vote-for,
            voted-at: stacks-block-height
        })

        ;; Update proposal vote counts
        (map-set proposals proposal-id
            (if vote-for
                (merge proposal {votes-for: (+ (get votes-for proposal) u1)})
                (merge proposal {votes-against: (+ (get votes-against proposal) u1)})
            )
        )

        (ok true)
    )
)

;; Execute a proposal if it has passed
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
            (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
            (total-members (var-get member-count))
        )
        (asserts! (> stacks-block-height (get voting-end proposal)) err-voting-closed)
        (asserts! (not (get executed proposal)) err-already-executed)

        ;; Check if quorum is met and proposal passed
        (let
            (
                (quorum-met (>= (* total-votes u100) (* total-members quorum-percentage)))
                (vote-passed (> (get votes-for proposal) (get votes-against proposal)))
            )
            (asserts! (and quorum-met vote-passed) err-proposal-not-passed)

            ;; Mark proposal as executed and passed
            (map-set proposals proposal-id
                (merge proposal {
                    executed: true,
                    passed: true
                })
            )

            (ok true)
        )
    )
)

;; read only functions
;;

;; Get member information
(define-read-only (get-member (member principal))
    (map-get? members member)
)

;; Check if an address is an active member
(define-read-only (is-member (address principal))
    (match (map-get? members address)
        member-data (get active member-data)
        false
    )
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get vote details for a specific member and proposal
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes {proposal-id: proposal-id, voter: voter})
)

;; Check if proposal voting is still open
(define-read-only (is-voting-open (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (<= stacks-block-height (get voting-end proposal))
        false
    )
)

;; Get total number of proposals
(define-read-only (get-proposal-count)
    (ok (var-get proposal-count))
)

;; Get total number of active members
(define-read-only (get-member-count)
    (ok (var-get member-count))
)

;; Calculate if a proposal would pass (without executing)
(define-read-only (check-proposal-status (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
            (let
                (
                    (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
                    (total-members (var-get member-count))
                    (quorum-met (>= (* total-votes u100) (* total-members quorum-percentage)))
                    (vote-passed (> (get votes-for proposal) (get votes-against proposal)))
                )
                (ok {
                    quorum-met: quorum-met,
                    vote-passed: vote-passed,
                    would-pass: (and quorum-met vote-passed),
                    votes-for: (get votes-for proposal),
                    votes-against: (get votes-against proposal),
                    total-votes: total-votes,
                    voting-ended: (> stacks-block-height (get voting-end proposal))
                })
            )
        err-proposal-not-found
    )
)

;; private functions
;;
