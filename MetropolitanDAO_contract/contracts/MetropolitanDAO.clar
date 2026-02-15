;; title: MetropolitanDAO
;; version: 1.0.0
;; summary: Locality planning governance contract for district development
;; description: Participatory voting and capital allocation for infrastructure initiatives and district development

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u101))
(define-constant ERR-PROPOSAL-EXPIRED (err u102))
(define-constant ERR-ALREADY-VOTED (err u103))
(define-constant ERR-PROPOSAL-NOT-ACTIVE (err u104))
(define-constant ERR-INSUFFICIENT-FUNDS (err u105))
(define-constant ERR-INVALID-AMOUNT (err u106))
(define-constant ERR-NOT-MEMBER (err u107))

(define-constant PROPOSAL-DURATION u1440) ;; ~10 days in blocks (assuming 10 min blocks)
(define-constant MIN-QUORUM u30) ;; 30% quorum required

;; data vars
;;
(define-data-var proposal-count uint u0)
(define-data-var treasury-balance uint u0)

;; data maps
;;

;; Member registration and voting power
(define-map members principal uint) ;; principal -> voting power

;; Proposal structure
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        proposal-type: (string-ascii 50), ;; "infrastructure", "development", "budget"
        amount-requested: uint,
        votes-for: uint,
        votes-against: uint,
        start-block: uint,
        end-block: uint,
        executed: bool,
        passed: bool
    }
)

;; Track who voted on what
(define-map votes {proposal-id: uint, voter: principal} {vote: bool, weight: uint})

;; District allocations tracking
(define-map district-allocations (string-ascii 50) uint) ;; district name -> allocated amount

;; public functions
;;

;; Register as a DAO member with initial voting power
(define-public (register-member (voting-power uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (> voting-power u0) ERR-INVALID-AMOUNT)
        (ok (map-set members tx-sender voting-power))
    )
)

;; Update member voting power (admin function)
(define-public (update-voting-power (member principal) (new-power uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (ok (map-set members member new-power))
    )
)

;; Create a new governance proposal
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-ascii 500))
    (proposal-type (string-ascii 50))
    (amount-requested uint))
    (let
        (
            (proposal-id (+ (var-get proposal-count) u1))
            (member-power (default-to u0 (map-get? members tx-sender)))
        )
        (asserts! (> member-power u0) ERR-NOT-MEMBER)
        (asserts! (>= (var-get treasury-balance) amount-requested) ERR-INSUFFICIENT-FUNDS)

        (map-set proposals proposal-id {
            proposer: tx-sender,
            title: title,
            description: description,
            proposal-type: proposal-type,
            amount-requested: amount-requested,
            votes-for: u0,
            votes-against: u0,
            start-block: stacks-block-height,
            end-block: (+ stacks-block-height PROPOSAL-DURATION),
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
            (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (voter-power (unwrap! (map-get? members tx-sender) ERR-NOT-MEMBER))
            (vote-key {proposal-id: proposal-id, voter: tx-sender})
        )
        ;; Check proposal is active
        (asserts! (< stacks-block-height (get end-block proposal)) ERR-PROPOSAL-EXPIRED)
        (asserts! (not (get executed proposal)) ERR-PROPOSAL-NOT-ACTIVE)

        ;; Check hasn't voted already
        (asserts! (is-none (map-get? votes vote-key)) ERR-ALREADY-VOTED)

        ;; Record vote
        (map-set votes vote-key {vote: vote-for, weight: voter-power})

        ;; Update proposal vote counts
        (if vote-for
            (map-set proposals proposal-id
                (merge proposal {votes-for: (+ (get votes-for proposal) voter-power)}))
            (map-set proposals proposal-id
                (merge proposal {votes-against: (+ (get votes-against proposal) voter-power)}))
        )

        (ok true)
    )
)

;; Execute a passed proposal
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
        )
        ;; Check proposal voting has ended
        (asserts! (>= stacks-block-height (get end-block proposal)) ERR-PROPOSAL-NOT-ACTIVE)
        (asserts! (not (get executed proposal)) ERR-PROPOSAL-NOT-ACTIVE)

        ;; Check if proposal passed (more votes for than against, and met quorum)
        (let
            (
                (passed (and
                    (> (get votes-for proposal) (get votes-against proposal))
                    (>= (* total-votes u100) (* (get-total-voting-power) MIN-QUORUM))
                ))
            )
            ;; Mark as executed
            (map-set proposals proposal-id (merge proposal {executed: true, passed: passed}))

            ;; If passed, allocate funds
            (if passed
                (begin
                    (var-set treasury-balance (- (var-get treasury-balance) (get amount-requested proposal)))
                    (ok {executed: true, passed: true, amount: (get amount-requested proposal)})
                )
                (ok {executed: true, passed: false, amount: u0})
            )
        )
    )
)

;; Deposit funds to treasury
(define-public (deposit-to-treasury (amount uint))
    (begin
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (var-set treasury-balance (+ (var-get treasury-balance) amount))
        (ok (var-get treasury-balance))
    )
)

;; Allocate budget to a district (after proposal execution)
(define-public (allocate-to-district (district (string-ascii 50)) (amount uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (let
            (
                (current-allocation (default-to u0 (map-get? district-allocations district)))
            )
            (map-set district-allocations district (+ current-allocation amount))
            (ok (+ current-allocation amount))
        )
    )
)

;; read only functions
;;

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get member voting power
(define-read-only (get-voting-power (member principal))
    (default-to u0 (map-get? members member))
)

;; Get vote information
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes {proposal-id: proposal-id, voter: voter})
)

;; Get treasury balance
(define-read-only (get-treasury-balance)
    (ok (var-get treasury-balance))
)

;; Get district allocation
(define-read-only (get-district-allocation (district (string-ascii 50)))
    (ok (default-to u0 (map-get? district-allocations district)))
)

;; Get total proposal count
(define-read-only (get-proposal-count)
    (ok (var-get proposal-count))
)

;; Check if proposal is active
(define-read-only (is-proposal-active (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (ok (and
            (< stacks-block-height (get end-block proposal))
            (not (get executed proposal))
        ))
        (ok false)
    )
)

;; private functions
;;

;; Calculate total voting power across all members
(define-private (get-total-voting-power)
    ;; This is a simplified implementation
    ;; In production, you'd maintain this as a data-var updated on member changes
    u100 ;; Placeholder - assumes 100 total voting power
)
