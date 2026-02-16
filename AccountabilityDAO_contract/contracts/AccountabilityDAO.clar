;; title: AccountabilityDAO
;; version: 1.0.0
;; summary: Ecological accountability voting contract for sustainable practice adoption
;; description: A DAO contract that enables voting on regenerative initiatives,
;;              tracks sustainable practice adoption, benchmarks collective progress,
;;              and distributes reward tokens to participants

;; traits
;;

;; token definitions
(define-fungible-token accountability-token)

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-voted (err u102))
(define-constant err-proposal-closed (err u103))
(define-constant err-proposal-active (err u104))
(define-constant err-insufficient-balance (err u105))
(define-constant err-unauthorized (err u106))
(define-constant err-invalid-practice (err u107))
(define-constant err-already-registered (err u108))

;; Voting periods in blocks (~10 min per block on Stacks)
(define-constant voting-period u1008) ;; ~7 days

;; data vars
(define-data-var proposal-nonce uint u0)
(define-data-var practice-nonce uint u0)
(define-data-var total-tokens-distributed uint u0)
(define-data-var rewards-pool uint u1000000) ;; Initial reward pool

;; data maps

;; Track sustainable practices
(define-map sustainable-practices
    uint
    {
        name: (string-ascii 100),
        description: (string-ascii 500),
        impact-score: uint,
        creator: principal,
        active: bool
    }
)

;; Track user adoption of practices
(define-map practice-adoption
    { user: principal, practice-id: uint }
    {
        adopted: bool,
        adoption-date: uint,
        verification-count: uint,
        impact-points: uint
    }
)

;; Proposals for new initiatives
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        practice-id: uint,
        votes-for: uint,
        votes-against: uint,
        start-block: uint,
        end-block: uint,
        executed: bool,
        passed: bool
    }
)

;; Track votes on proposals
(define-map votes
    { proposal-id: uint, voter: principal }
    { vote: bool }
)

;; User stats for benchmarking
(define-map user-stats
    principal
    {
        total-impact-points: uint,
        practices-adopted: uint,
        proposals-created: uint,
        votes-cast: uint,
        tokens-earned: uint,
        registered-block: uint
    }
)

;; Collective benchmarks
(define-map collective-benchmarks
    uint ;; stacks-block-height milestone
    {
        total-participants: uint,
        total-practices: uint,
        total-impact-points: uint,
        average-impact-per-user: uint,
        tokens-distributed: uint
    }
)

;; public functions

;; Initialize user registration
(define-public (register-user)
    (let
        (
            (user tx-sender)
        )
        (asserts! (is-none (map-get? user-stats user)) err-already-registered)
        (map-set user-stats user {
            total-impact-points: u0,
            practices-adopted: u0,
            proposals-created: u0,
            votes-cast: u0,
            tokens-earned: u0,
            registered-block: stacks-block-height
        })
        ;; Mint initial tokens for registration
        (try! (ft-mint? accountability-token u100 user))
        (ok true)
    )
)

;; Create a new sustainable practice
(define-public (create-practice (name (string-ascii 100)) (description (string-ascii 500)) (impact-score uint))
    (let
        (
            (practice-id (var-get practice-nonce))
            (user tx-sender)
        )
        (map-set sustainable-practices practice-id {
            name: name,
            description: description,
            impact-score: impact-score,
            creator: user,
            active: true
        })
        (var-set practice-nonce (+ practice-id u1))

        ;; Update user stats
        (match (map-get? user-stats user)
            stats (begin
                (map-set user-stats user (merge stats { proposals-created: (+ (get proposals-created stats) u1) }))
                (ok practice-id)
            )
            (err err-not-found)
        )
    )
)

;; Adopt a sustainable practice
(define-public (adopt-practice (practice-id uint))
    (let
        (
            (user tx-sender)
            (practice (unwrap! (map-get? sustainable-practices practice-id) err-not-found))
        )
        (asserts! (get active practice) err-invalid-practice)

        ;; Record adoption
        (map-set practice-adoption { user: user, practice-id: practice-id } {
            adopted: true,
            adoption-date: stacks-block-height,
            verification-count: u0,
            impact-points: u0
        })

        ;; Update user stats
        (match (map-get? user-stats user)
            stats (begin
                (map-set user-stats user (merge stats {
                    practices-adopted: (+ (get practices-adopted stats) u1),
                    total-impact-points: (+ (get total-impact-points stats) (get impact-score practice))
                }))
                ;; Reward tokens for adoption
                (try! (mint-reward-tokens user (get impact-score practice)))
                (ok true)
            )
            err-not-found
        )
    )
)

;; Verify another user's practice adoption (peer verification)
(define-public (verify-practice-adoption (target-user principal) (practice-id uint))
    (let
        (
            (verifier tx-sender)
            (adoption-key { user: target-user, practice-id: practice-id })
            (adoption (unwrap! (map-get? practice-adoption adoption-key) err-not-found))
            (practice (unwrap! (map-get? sustainable-practices practice-id) err-not-found))
        )
        (asserts! (not (is-eq verifier target-user)) err-unauthorized)

        ;; Increment verification count
        (map-set practice-adoption adoption-key
            (merge adoption {
                verification-count: (+ (get verification-count adoption) u1),
                impact-points: (+ (get impact-points adoption) u10)
            })
        )

        ;; Reward both verifier and verified user
        (try! (mint-reward-tokens verifier u5))
        (try! (mint-reward-tokens target-user u10))

        (ok true)
    )
)

;; Create a proposal for a regenerative initiative
(define-public (create-proposal (title (string-ascii 100)) (description (string-ascii 500)) (practice-id uint))
    (let
        (
            (proposal-id (var-get proposal-nonce))
            (proposer tx-sender)
        )
        (map-set proposals proposal-id {
            proposer: proposer,
            title: title,
            description: description,
            practice-id: practice-id,
            votes-for: u0,
            votes-against: u0,
            start-block: stacks-block-height,
            end-block: (+ stacks-block-height voting-period),
            executed: false,
            passed: false
        })
        (var-set proposal-nonce (+ proposal-id u1))

        ;; Update user stats
        (match (map-get? user-stats proposer)
            stats (begin
                (map-set user-stats proposer (merge stats { proposals-created: (+ (get proposals-created stats) u1) }))
                (ok proposal-id)
            )
            (err err-not-found)
        )
    )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
    (let
        (
            (voter tx-sender)
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
        )
        ;; Check if proposal is still active
        (asserts! (< stacks-block-height (get end-block proposal)) err-proposal-closed)

        ;; Check if user has already voted
        (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: voter })) err-already-voted)

        ;; Record vote
        (map-set votes { proposal-id: proposal-id, voter: voter } { vote: vote-for })

        ;; Update proposal vote counts
        (begin
            (if vote-for
                (map-set proposals proposal-id (merge proposal { votes-for: (+ (get votes-for proposal) u1) }))
                (map-set proposals proposal-id (merge proposal { votes-against: (+ (get votes-against proposal) u1) }))
            )

            ;; Update user stats and reward participation
            (match (map-get? user-stats voter)
                stats (begin
                    (map-set user-stats voter (merge stats { votes-cast: (+ (get votes-cast stats) u1) }))
                    (try! (mint-reward-tokens voter u5))
                    (ok true)
                )
                err-not-found
            )
        )
    )
)

;; Execute a proposal after voting period
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
        )
        ;; Check if voting period has ended
        (asserts! (>= stacks-block-height (get end-block proposal)) err-proposal-active)

        ;; Check if not already executed
        (asserts! (not (get executed proposal)) err-proposal-closed)

        ;; Determine if proposal passed (simple majority)
        (let
            (
                (passed (> (get votes-for proposal) (get votes-against proposal)))
            )
            (map-set proposals proposal-id (merge proposal {
                executed: true,
                passed: passed
            }))

            ;; If passed, activate the associated practice or reward proposer
            (if passed
                (begin
                    (try! (mint-reward-tokens (get proposer proposal) u50))
                    (ok { passed: true })
                )
                (ok { passed: false })
            )
        )
    )
)

;; Record collective benchmark snapshot
(define-public (record-benchmark)
    (let
        (
            (milestone stacks-block-height)
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)

        ;; This is simplified - in production would aggregate all user stats
        (map-set collective-benchmarks milestone {
            total-participants: u0, ;; Would count all registered users
            total-practices: (var-get practice-nonce),
            total-impact-points: u0, ;; Would sum all user impact points
            average-impact-per-user: u0,
            tokens-distributed: (var-get total-tokens-distributed)
        })

        (ok milestone)
    )
)

;; Distribute bonus rewards based on benchmarks
(define-public (distribute-benchmark-rewards (user principal) (bonus-amount uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (try! (mint-reward-tokens user bonus-amount))
        (ok true)
    )
)

;; read only functions

;; Get practice details
(define-read-only (get-practice (practice-id uint))
    (ok (map-get? sustainable-practices practice-id))
)

;; Get user's practice adoption
(define-read-only (get-practice-adoption (user principal) (practice-id uint))
    (ok (map-get? practice-adoption { user: user, practice-id: practice-id }))
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (ok (map-get? proposals proposal-id))
)

;; Get user stats
(define-read-only (get-user-stats (user principal))
    (ok (map-get? user-stats user))
)

;; Get collective benchmark
(define-read-only (get-benchmark (milestone uint))
    (ok (map-get? collective-benchmarks milestone))
)

;; Get user's token balance
(define-read-only (get-balance (user principal))
    (ok (ft-get-balance accountability-token user))
)

;; Get total supply of tokens
(define-read-only (get-total-supply)
    (ok (ft-get-supply accountability-token))
)

;; Get current proposal nonce
(define-read-only (get-proposal-count)
    (ok (var-get proposal-nonce))
)

;; Get current practice nonce
(define-read-only (get-practice-count)
    (ok (var-get practice-nonce))
)

;; Check if user has voted on proposal
(define-read-only (has-voted (proposal-id uint) (voter principal))
    (ok (is-some (map-get? votes { proposal-id: proposal-id, voter: voter })))
)

;; private functions

;; Mint reward tokens
(define-private (mint-reward-tokens (recipient principal) (amount uint))
    (begin
        (try! (ft-mint? accountability-token amount recipient))
        (var-set total-tokens-distributed (+ (var-get total-tokens-distributed) amount))

        ;; Update user stats
        (match (map-get? user-stats recipient)
            stats (begin
                (map-set user-stats recipient (merge stats {
                    tokens-earned: (+ (get tokens-earned stats) amount)
                }))
                (ok true)
            )
            (ok true) ;; If user stats don't exist, still mint tokens
        )
    )
)
