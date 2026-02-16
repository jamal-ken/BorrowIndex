;; title: BorrowIndex
;; version: 1.0.0
;; summary: Capital lending reputation oracle tracking participant creditworthiness
;; description: Immutable tracking system for borrower credit scores, repayment history,
;;              and collateral management with transparent score updates

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_PARTICIPANT_NOT_FOUND (err u101))
(define-constant ERR_PARTICIPANT_ALREADY_EXISTS (err u102))
(define-constant ERR_INVALID_SCORE (err u103))
(define-constant ERR_INVALID_AMOUNT (err u104))
(define-constant ERR_LOAN_NOT_FOUND (err u105))
(define-constant ERR_LOAN_ALREADY_REPAID (err u106))
(define-constant ERR_COLLATERAL_INSUFFICIENT (err u107))

;; Score constants
(define-constant MIN_CREDIT_SCORE u0)
(define-constant MAX_CREDIT_SCORE u1000)
(define-constant INITIAL_CREDIT_SCORE u500)

;; data vars
;;
(define-data-var total-participants uint u0)
(define-data-var total-loans uint u0)

;; data maps
;;

;; Participant credit profile
(define-map participants
    principal
    {
        credit-score: uint,
        total-borrowed: uint,
        total-repaid: uint,
        active-loans: uint,
        defaults: uint,
        on-time-payments: uint,
        late-payments: uint,
        registered-at: uint
    }
)

;; Loan records
(define-map loans
    uint
    {
        borrower: principal,
        lender: principal,
        amount: uint,
        collateral-amount: uint,
        interest-rate: uint,
        due-date: uint,
        repaid: bool,
        repaid-amount: uint,
        repaid-at: (optional uint),
        created-at: uint
    }
)

;; Collateral tracking
(define-map collateral-deposits
    principal
    {
        total-deposited: uint,
        total-locked: uint,
        available: uint
    }
)

;; Credit score history (immutable audit trail)
(define-map score-updates
    {participant: principal, update-id: uint}
    {
        old-score: uint,
        new-score: uint,
        reason: (string-ascii 100),
        updated-at: uint
    }
)

(define-map participant-update-count principal uint)

;; public functions
;;

;; Register a new participant
(define-public (register-participant)
    (let
        (
            (caller tx-sender)
        )
        (asserts! (is-none (map-get? participants caller)) ERR_PARTICIPANT_ALREADY_EXISTS)

        (map-set participants caller {
            credit-score: INITIAL_CREDIT_SCORE,
            total-borrowed: u0,
            total-repaid: u0,
            active-loans: u0,
            defaults: u0,
            on-time-payments: u0,
            late-payments: u0,
            registered-at: burn-block-height
        })

        (var-set total-participants (+ (var-get total-participants) u1))
        (ok true)
    )
)

;; Deposit collateral
(define-public (deposit-collateral (amount uint))
    (let
        (
            (caller tx-sender)
            (current-collateral (default-to
                {total-deposited: u0, total-locked: u0, available: u0}
                (map-get? collateral-deposits caller)
            ))
        )
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (asserts! (is-some (map-get? participants caller)) ERR_PARTICIPANT_NOT_FOUND)

        (map-set collateral-deposits caller {
            total-deposited: (+ (get total-deposited current-collateral) amount),
            total-locked: (get total-locked current-collateral),
            available: (+ (get available current-collateral) amount)
        })

        (ok true)
    )
)

;; Create a loan record
(define-public (create-loan
    (borrower principal)
    (amount uint)
    (collateral-amount uint)
    (interest-rate uint)
    (due-date uint))
    (let
        (
            (loan-id (var-get total-loans))
            (borrower-profile (unwrap! (map-get? participants borrower) ERR_PARTICIPANT_NOT_FOUND))
            (borrower-collateral (default-to
                {total-deposited: u0, total-locked: u0, available: u0}
                (map-get? collateral-deposits borrower)
            ))
        )
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (asserts! (>= (get available borrower-collateral) collateral-amount) ERR_COLLATERAL_INSUFFICIENT)

        ;; Lock collateral
        (map-set collateral-deposits borrower {
            total-deposited: (get total-deposited borrower-collateral),
            total-locked: (+ (get total-locked borrower-collateral) collateral-amount),
            available: (- (get available borrower-collateral) collateral-amount)
        })

        ;; Create loan record
        (map-set loans loan-id {
            borrower: borrower,
            lender: tx-sender,
            amount: amount,
            collateral-amount: collateral-amount,
            interest-rate: interest-rate,
            due-date: due-date,
            repaid: false,
            repaid-amount: u0,
            repaid-at: none,
            created-at: burn-block-height
        })

        ;; Update borrower profile
        (map-set participants borrower
            (merge borrower-profile {
                total-borrowed: (+ (get total-borrowed borrower-profile) amount),
                active-loans: (+ (get active-loans borrower-profile) u1)
            })
        )

        (var-set total-loans (+ loan-id u1))
        (ok loan-id)
    )
)

;; Record loan repayment
(define-public (repay-loan (loan-id uint) (amount uint))
    (let
        (
            (loan (unwrap! (map-get? loans loan-id) ERR_LOAN_NOT_FOUND))
            (borrower (get borrower loan))
            (borrower-profile (unwrap! (map-get? participants borrower) ERR_PARTICIPANT_NOT_FOUND))
            (is-on-time (<= burn-block-height (get due-date loan)))
            (borrower-collateral (unwrap! (map-get? collateral-deposits borrower) ERR_PARTICIPANT_NOT_FOUND))
        )
        (asserts! (is-eq tx-sender borrower) ERR_UNAUTHORIZED)
        (asserts! (not (get repaid loan)) ERR_LOAN_ALREADY_REPAID)
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)

        ;; Update loan record
        (map-set loans loan-id
            (merge loan {
                repaid: true,
                repaid-amount: amount,
                repaid-at: (some burn-block-height)
            })
        )

        ;; Release collateral
        (map-set collateral-deposits borrower {
            total-deposited: (get total-deposited borrower-collateral),
            total-locked: (- (get total-locked borrower-collateral) (get collateral-amount loan)),
            available: (+ (get available borrower-collateral) (get collateral-amount loan))
        })

        ;; Update borrower profile
        (map-set participants borrower
            (merge borrower-profile {
                total-repaid: (+ (get total-repaid borrower-profile) amount),
                active-loans: (- (get active-loans borrower-profile) u1),
                on-time-payments: (if is-on-time
                    (+ (get on-time-payments borrower-profile) u1)
                    (get on-time-payments borrower-profile)
                ),
                late-payments: (if (not is-on-time)
                    (+ (get late-payments borrower-profile) u1)
                    (get late-payments borrower-profile)
                )
            })
        )

        ;; Update credit score
        (if is-on-time
            (try! (update-credit-score borrower 50 "On-time loan repayment"))
            (try! (update-credit-score borrower -30 "Late loan repayment"))
        )

        (ok true)
    )
)

;; Record loan default
(define-public (record-default (loan-id uint))
    (let
        (
            (loan (unwrap! (map-get? loans loan-id) ERR_LOAN_NOT_FOUND))
            (borrower (get borrower loan))
            (borrower-profile (unwrap! (map-get? participants borrower) ERR_PARTICIPANT_NOT_FOUND))
        )
        (asserts! (is-eq tx-sender (get lender loan)) ERR_UNAUTHORIZED)
        (asserts! (> burn-block-height (get due-date loan)) ERR_UNAUTHORIZED)
        (asserts! (not (get repaid loan)) ERR_LOAN_ALREADY_REPAID)

        ;; Update borrower profile
        (map-set participants borrower
            (merge borrower-profile {
                defaults: (+ (get defaults borrower-profile) u1),
                active-loans: (- (get active-loans borrower-profile) u1)
            })
        )

        ;; Significant credit score penalty for default
        (try! (update-credit-score borrower -100 "Loan default"))

        (ok true)
    )
)

;; Update credit score with immutable audit trail
(define-public (update-credit-score (participant principal) (score-change int) (reason (string-ascii 100)))
    (let
        (
            (profile (unwrap! (map-get? participants participant) ERR_PARTICIPANT_NOT_FOUND))
            (current-score (get credit-score profile))
            (new-score (calculate-new-score current-score score-change))
            (update-count (default-to u0 (map-get? participant-update-count participant)))
        )
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)

        ;; Record score update in immutable history
        (map-set score-updates
            {participant: participant, update-id: update-count}
            {
                old-score: current-score,
                new-score: new-score,
                reason: reason,
                updated-at: burn-block-height
            }
        )

        (map-set participant-update-count participant (+ update-count u1))

        ;; Update participant profile
        (map-set participants participant
            (merge profile {credit-score: new-score})
        )

        (ok new-score)
    )
)

;; read only functions
;;

;; Get participant profile
(define-read-only (get-participant (participant principal))
    (ok (map-get? participants participant))
)

;; Get credit score
(define-read-only (get-credit-score (participant principal))
    (ok (get credit-score (unwrap! (map-get? participants participant) ERR_PARTICIPANT_NOT_FOUND)))
)

;; Get loan details
(define-read-only (get-loan (loan-id uint))
    (ok (map-get? loans loan-id))
)

;; Get collateral info
(define-read-only (get-collateral (participant principal))
    (ok (map-get? collateral-deposits participant))
)

;; Get score update history
(define-read-only (get-score-update (participant principal) (update-id uint))
    (ok (map-get? score-updates {participant: participant, update-id: update-id}))
)

;; Get total number of score updates for a participant
(define-read-only (get-update-count (participant principal))
    (ok (default-to u0 (map-get? participant-update-count participant)))
)

;; Get contract statistics
(define-read-only (get-contract-stats)
    (ok {
        total-participants: (var-get total-participants),
        total-loans: (var-get total-loans)
    })
)

;; Calculate creditworthiness ratio
(define-read-only (get-creditworthiness (participant principal))
    (let
        (
            (profile (unwrap! (map-get? participants participant) ERR_PARTICIPANT_NOT_FOUND))
            (total-payments (+ (get on-time-payments profile) (get late-payments profile)))
        )
        (ok {
            credit-score: (get credit-score profile),
            repayment-rate: (if (> total-payments u0)
                (/ (* (get on-time-payments profile) u100) total-payments)
                u0
            ),
            default-count: (get defaults profile),
            active-loans: (get active-loans profile)
        })
    )
)

;; private functions
;;

;; Calculate new credit score with bounds checking
(define-private (calculate-new-score (current-score uint) (change int))
    (let
        (
            (new-score-int (+ (to-int current-score) change))
        )
        (if (< new-score-int (to-int MIN_CREDIT_SCORE))
            MIN_CREDIT_SCORE
            (if (> new-score-int (to-int MAX_CREDIT_SCORE))
                MAX_CREDIT_SCORE
                (to-uint new-score-int)
            )
        )
    )
)
