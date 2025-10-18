;; title: green-yield
;; version: 1.0.0
;; summary: Carbon credit lending and borrowing protocol
;; description: A DeFi protocol for generating yield through carbon credit lending and borrowing

;; traits
;;

;; token definitions
;; Carbon Credit Token (CCT)
(define-fungible-token carbon-credit-token)

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-insufficient-balance (err u101))
(define-constant err-insufficient-collateral (err u102))
(define-constant err-no-loan-found (err u103))
(define-constant err-loan-not-due (err u104))
(define-constant err-invalid-amount (err u105))
(define-constant err-already-initialized (err u106))
(define-constant err-not-initialized (err u107))

;; Collateral ratio: 150% (represented as 150)
(define-constant collateral-ratio u150)
;; Interest rate: 5% annually (represented as 5 basis points per 1000 blocks ~7 days)
(define-constant interest-rate u5)
(define-constant rate-denominator u1000)
;; Loan duration in blocks (~1 week = 1008 blocks, assuming 10min blocks)
(define-constant loan-duration u1008)

;; data vars
;;
(define-data-var total-deposits uint u0)
(define-data-var total-borrowed uint u0)
(define-data-var contract-initialized bool false)
(define-data-var next-loan-id uint u0)

;; data maps
;;
;; Track user deposits (carbon credits deposited for lending)
(define-map deposits
    { user: principal }
    {
        amount: uint,
        deposit-block: uint
    }
)

;; Track user collateral (STX deposited as collateral)
(define-map collateral
    { user: principal }
    { amount: uint }
)

;; Track active loans
(define-map loans
    { loan-id: uint }
    {
        borrower: principal,
        amount: uint,
        collateral-amount: uint,
        start-block: uint,
        due-block: uint,
        is-active: bool
    }
)

;; Track user's active loan ID
(define-map user-loans
    { user: principal }
    { loan-id: uint }
)

;; public functions
;;

;; Initialize the contract with initial carbon credits
(define-public (initialize (initial-supply uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (not (var-get contract-initialized)) err-already-initialized)
        (try! (ft-mint? carbon-credit-token initial-supply contract-owner))
        (var-set contract-initialized true)
        (ok true)
    )
)

;; Mint new carbon credits (only owner)
(define-public (mint-carbon-credits (amount uint) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (var-get contract-initialized) err-not-initialized)
        (asserts! (> amount u0) err-invalid-amount)
        (try! (ft-mint? carbon-credit-token amount recipient))
        (ok true)
    )
)

;; Deposit carbon credits to earn yield
(define-public (deposit (amount uint))
    (let
        (
            (current-deposit (default-to { amount: u0, deposit-block: u0 }
                (map-get? deposits { user: tx-sender })))
            (current-amount (get amount current-deposit))
        )
        (asserts! (var-get contract-initialized) err-not-initialized)
        (asserts! (> amount u0) err-invalid-amount)

        ;; Transfer carbon credits from user to contract
        (try! (ft-transfer? carbon-credit-token amount tx-sender (as-contract tx-sender)))

        ;; Update user's deposit
        (map-set deposits
            { user: tx-sender }
            {
                amount: (+ current-amount amount),
                deposit-block: stacks-block-height
            }
        )

        ;; Update total deposits
        (var-set total-deposits (+ (var-get total-deposits) amount))

        (ok true)
    )
)

;; Withdraw deposited carbon credits plus earned yield
(define-public (withdraw (amount uint))
    (let
        (
            (user-deposit (unwrap! (map-get? deposits { user: tx-sender }) err-insufficient-balance))
            (deposited-amount (get amount user-deposit))
            (yield-earned (calculate-yield tx-sender))
            (total-available (+ deposited-amount yield-earned))
        )
        (asserts! (var-get contract-initialized) err-not-initialized)
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (<= amount total-available) err-insufficient-balance)

        ;; Transfer carbon credits from contract to user
        (try! (as-contract (ft-transfer? carbon-credit-token amount tx-sender tx-sender)))

        ;; Update user's deposit
        (if (<= amount deposited-amount)
            ;; Withdrawing only principal
            (map-set deposits
                { user: tx-sender }
                {
                    amount: (- deposited-amount amount),
                    deposit-block: (get deposit-block user-deposit)
                }
            )
            ;; Withdrawing principal + yield
            (map-set deposits
                { user: tx-sender }
                {
                    amount: u0,
                    deposit-block: stacks-block-height
                }
            )
        )

        ;; Update total deposits
        (var-set total-deposits (- (var-get total-deposits)
            (if (<= amount deposited-amount) amount deposited-amount)))

        (ok true)
    )
)

;; Borrow carbon credits against STX collateral
(define-public (borrow (amount uint) (collateral-stx uint))
    (let
        (
            (required-collateral (/ (* amount collateral-ratio) u100))
            (new-loan-id (var-get next-loan-id))
        )
        (asserts! (var-get contract-initialized) err-not-initialized)
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (>= collateral-stx required-collateral) err-insufficient-collateral)
        (asserts! (<= amount (get-available-liquidity)) err-insufficient-balance)

        ;; Transfer STX collateral from user to contract
        (try! (stx-transfer? collateral-stx tx-sender (as-contract tx-sender)))

        ;; Create loan record
        (map-set loans
            { loan-id: new-loan-id }
            {
                borrower: tx-sender,
                amount: amount,
                collateral-amount: collateral-stx,
                start-block: stacks-block-height,
                due-block: (+ stacks-block-height loan-duration),
                is-active: true
            }
        )

        ;; Map user to loan
        (map-set user-loans
            { user: tx-sender }
            { loan-id: new-loan-id }
        )

        ;; Update collateral tracking
        (map-set collateral
            { user: tx-sender }
            { amount: collateral-stx }
        )

        ;; Increment loan ID
        (var-set next-loan-id (+ new-loan-id u1))

        ;; Update total borrowed
        (var-set total-borrowed (+ (var-get total-borrowed) amount))

        ;; Transfer carbon credits to borrower
        (try! (as-contract (ft-transfer? carbon-credit-token amount tx-sender tx-sender)))

        (ok new-loan-id)
    )
)

;; Repay loan and retrieve collateral
(define-public (repay-loan (loan-id uint))
    (let
        (
            (loan (unwrap! (map-get? loans { loan-id: loan-id }) err-no-loan-found))
            (borrower (get borrower loan))
            (loan-amount (get amount loan))
            (collateral-amount (get collateral-amount loan))
            (interest (calculate-loan-interest loan-id))
            (total-repayment (+ loan-amount interest))
        )
        (asserts! (var-get contract-initialized) err-not-initialized)
        (asserts! (is-eq tx-sender borrower) err-owner-only)
        (asserts! (get is-active loan) err-no-loan-found)

        ;; Transfer carbon credits (principal + interest) from borrower to contract
        (try! (ft-transfer? carbon-credit-token total-repayment tx-sender (as-contract tx-sender)))

        ;; Mark loan as inactive
        (map-set loans
            { loan-id: loan-id }
            (merge loan { is-active: false })
        )

        ;; Clear collateral
        (map-delete collateral { user: tx-sender })

        ;; Update total borrowed
        (var-set total-borrowed (- (var-get total-borrowed) loan-amount))

        ;; Return collateral to borrower
        (try! (as-contract (stx-transfer? collateral-amount tx-sender borrower)))

        (ok true)
    )
)

;; Liquidate undercollateralized or overdue loan
(define-public (liquidate-loan (loan-id uint))
    (let
        (
            (loan (unwrap! (map-get? loans { loan-id: loan-id }) err-no-loan-found))
            (borrower (get borrower loan))
            (due-block (get due-block loan))
            (collateral-amount (get collateral-amount loan))
        )
        (asserts! (var-get contract-initialized) err-not-initialized)
        (asserts! (get is-active loan) err-no-loan-found)
        (asserts! (>= stacks-block-height due-block) err-loan-not-due)

        ;; Mark loan as inactive
        (map-set loans
            { loan-id: loan-id }
            (merge loan { is-active: false })
        )

        ;; Clear collateral
        (map-delete collateral { user: borrower })

        ;; Transfer collateral to contract owner (protocol treasury)
        (try! (as-contract (stx-transfer? collateral-amount tx-sender contract-owner)))

        (ok true)
    )
)

;; read only functions
;;

;; Get user's carbon credit balance
(define-read-only (get-balance (user principal))
    (ok (ft-get-balance carbon-credit-token user))
)

;; Get user's deposit info
(define-read-only (get-deposit (user principal))
    (ok (map-get? deposits { user: user }))
)

;; Get user's collateral
(define-read-only (get-collateral (user principal))
    (ok (map-get? collateral { user: user }))
)

;; Get loan details
(define-read-only (get-loan (loan-id uint))
    (ok (map-get? loans { loan-id: loan-id }))
)

;; Get user's active loan ID
(define-read-only (get-user-loan (user principal))
    (ok (map-get? user-loans { user: user }))
)

;; Get total deposits in the protocol
(define-read-only (get-total-deposits)
    (ok (var-get total-deposits))
)

;; Get total borrowed from the protocol
(define-read-only (get-total-borrowed)
    (ok (var-get total-borrowed))
)

;; Get available liquidity for borrowing
(define-read-only (get-available-liquidity)
    (- (var-get total-deposits) (var-get total-borrowed))
)

;; Calculate yield earned by a depositor
(define-read-only (calculate-yield (user principal))
    (match (map-get? deposits { user: user })
        user-deposit
        (let
            (
                (deposited-amount (get amount user-deposit))
                (blocks-elapsed (- stacks-block-height (get deposit-block user-deposit)))
                (borrowed-amount (var-get total-borrowed))
            )
            ;; Yield = (user's share of deposits) * (interest from borrowers)
            ;; Simple calculation: deposited-amount * interest-rate * time-factor
            (if (> deposited-amount u0)
                (/ (* (* deposited-amount interest-rate) blocks-elapsed)
                   (* rate-denominator loan-duration))
                u0
            )
        )
        u0
    )
)

;; Calculate interest on a loan
(define-read-only (calculate-loan-interest (loan-id uint))
    (match (map-get? loans { loan-id: loan-id })
        loan
        (let
            (
                (loan-amount (get amount loan))
                (blocks-elapsed (- stacks-block-height (get start-block loan)))
            )
            ;; Interest = loan-amount * interest-rate * time-factor
            (/ (* (* loan-amount interest-rate) blocks-elapsed)
               (* rate-denominator loan-duration))
        )
        u0
    )
)

;; Calculate required collateral for a borrow amount
(define-read-only (calculate-required-collateral (borrow-amount uint))
    (ok (/ (* borrow-amount collateral-ratio) u100))
)

;; Get protocol statistics
(define-read-only (get-protocol-stats)
    (ok {
        total-deposits: (var-get total-deposits),
        total-borrowed: (var-get total-borrowed),
        available-liquidity: (get-available-liquidity),
        utilization-rate: (if (> (var-get total-deposits) u0)
            (/ (* (var-get total-borrowed) u100) (var-get total-deposits))
            u0
        )
    })
)

;; private functions
;;
