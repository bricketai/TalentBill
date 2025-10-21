
;; title: TalentBill
;; version: 1.0.0
;; summary: A freelancer invoicing platform with skill verification, time tracking integration, and automatic tax withholding
;; description: This contract enables freelancers to create invoices, verify skills, track time, and automatically handle tax withholding

;; traits
;;

;; token definitions
;;

;; constants
;;

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVOICE-NOT-FOUND (err u101))
(define-constant ERR-INVOICE-ALREADY-PAID (err u102))
(define-constant ERR-INVOICE-ALREADY-EXISTS (err u103))
(define-constant ERR-INVALID-AMOUNT (err u104))
(define-constant ERR-SKILL-NOT-FOUND (err u105))
(define-constant ERR-SKILL-ALREADY-VERIFIED (err u106))
(define-constant ERR-INSUFFICIENT-PAYMENT (err u107))
(define-constant ERR-TIMESHEET-NOT-FOUND (err u108))
(define-constant ERR-INVALID-TAX-RATE (err u109))
(define-constant ERR-ALREADY-VERIFIED (err u110))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Default tax withholding rate (15% = 1500 basis points)
(define-constant DEFAULT-TAX-RATE u1500)

;; Maximum tax rate (50% = 5000 basis points)
(define-constant MAX-TAX-RATE u5000)

;; Basis points divisor (100 basis points = 1%)
(define-constant BASIS-POINTS u10000)

;; data vars
;;

;; Global counters
(define-data-var invoice-nonce uint u0)
(define-data-var timesheet-nonce uint u0)
(define-data-var skill-nonce uint u0)

;; Platform tax rate (in basis points, e.g., 1500 = 15%)
(define-data-var platform-tax-rate uint DEFAULT-TAX-RATE)

;; Total taxes collected
(define-data-var total-taxes-collected uint u0)

;; data maps
;;

;; Invoice data structure
(define-map invoices
    { invoice-id: uint }
    {
        freelancer: principal,
        client: principal,
        amount: uint,
        tax-withheld: uint,
        description: (string-utf8 500),
        timesheet-id: (optional uint),
        paid: bool,
        created-at: uint,
        paid-at: (optional uint)
    }
)

;; Timesheet data structure
(define-map timesheets
    { timesheet-id: uint }
    {
        freelancer: principal,
        client: principal,
        hours-worked: uint,
        hourly-rate: uint,
        description: (string-utf8 500),
        verified: bool,
        created-at: uint
    }
)

;; Skill verification data structure
(define-map skills
    { skill-id: uint }
    {
        freelancer: principal,
        skill-name: (string-utf8 100),
        verified: bool,
        verifier: (optional principal),
        verified-at: (optional uint),
        created-at: uint
    }
)

;; Freelancer skills mapping (freelancer -> list of skill IDs)
(define-map freelancer-skills
    { freelancer: principal }
    { skill-ids: (list 50 uint) }
)

;; Freelancer invoices mapping (freelancer -> list of invoice IDs)
(define-map freelancer-invoices
    { freelancer: principal }
    { invoice-ids: (list 100 uint) }
)

;; Client invoices mapping (client -> list of invoice IDs)
(define-map client-invoices
    { client: principal }
    { invoice-ids: (list 100 uint) }
)

;; Custom tax rates for specific freelancers (overrides platform default)
(define-map freelancer-tax-rates
    { freelancer: principal }
    { tax-rate: uint }
)

;; public functions
;;

;; Add a skill for verification
(define-public (add-skill (skill-name (string-utf8 100)))
    (let
        (
            (skill-id (+ (var-get skill-nonce) u1))
            (freelancer tx-sender)
        )
        ;; Create skill entry
        (map-set skills
            { skill-id: skill-id }
            {
                freelancer: freelancer,
                skill-name: skill-name,
                verified: false,
                verifier: none,
                verified-at: none,
                created-at: block-height
            }
        )

        ;; Update freelancer's skill list
        (match (map-get? freelancer-skills { freelancer: freelancer })
            existing-skills
                (map-set freelancer-skills
                    { freelancer: freelancer }
                    { skill-ids: (unwrap-panic (as-max-len? (append (get skill-ids existing-skills) skill-id) u50)) }
                )
            ;; First skill for this freelancer
            (map-set freelancer-skills
                { freelancer: freelancer }
                { skill-ids: (list skill-id) }
            )
        )

        ;; Increment nonce
        (var-set skill-nonce skill-id)

        (ok skill-id)
    )
)

;; Verify a freelancer's skill
(define-public (verify-skill (skill-id uint))
    (let
        (
            (skill-data (unwrap! (map-get? skills { skill-id: skill-id }) ERR-SKILL-NOT-FOUND))
        )
        ;; Check if already verified
        (asserts! (not (get verified skill-data)) ERR-SKILL-ALREADY-VERIFIED)

        ;; Update skill with verification
        (map-set skills
            { skill-id: skill-id }
            (merge skill-data {
                verified: true,
                verifier: (some tx-sender),
                verified-at: (some block-height)
            })
        )

        (ok true)
    )
)

;; Create a timesheet entry
(define-public (create-timesheet (client principal) (hours-worked uint) (hourly-rate uint) (description (string-utf8 500)))
    (let
        (
            (timesheet-id (+ (var-get timesheet-nonce) u1))
            (freelancer tx-sender)
        )
        ;; Validate inputs
        (asserts! (> hours-worked u0) ERR-INVALID-AMOUNT)
        (asserts! (> hourly-rate u0) ERR-INVALID-AMOUNT)

        ;; Create timesheet entry
        (map-set timesheets
            { timesheet-id: timesheet-id }
            {
                freelancer: freelancer,
                client: client,
                hours-worked: hours-worked,
                hourly-rate: hourly-rate,
                description: description,
                verified: false,
                created-at: block-height
            }
        )

        ;; Increment nonce
        (var-set timesheet-nonce timesheet-id)

        (ok timesheet-id)
    )
)

;; Verify a timesheet (by client)
(define-public (verify-timesheet (timesheet-id uint))
    (let
        (
            (timesheet-data (unwrap! (map-get? timesheets { timesheet-id: timesheet-id }) ERR-TIMESHEET-NOT-FOUND))
        )
        ;; Only the client can verify
        (asserts! (is-eq tx-sender (get client timesheet-data)) ERR-NOT-AUTHORIZED)

        ;; Check if already verified
        (asserts! (not (get verified timesheet-data)) ERR-ALREADY-VERIFIED)

        ;; Update timesheet
        (map-set timesheets
            { timesheet-id: timesheet-id }
            (merge timesheet-data { verified: true })
        )

        (ok true)
    )
)

;; Create an invoice
(define-public (create-invoice (client principal) (amount uint) (description (string-utf8 500)) (timesheet-id (optional uint)))
    (let
        (
            (invoice-id (+ (var-get invoice-nonce) u1))
            (freelancer tx-sender)
            (tax-rate (get-tax-rate freelancer))
            (tax-amount (/ (* amount tax-rate) BASIS-POINTS))
        )
        ;; Validate amount
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)

        ;; If timesheet-id is provided, verify it exists and is verified
        (match timesheet-id
            ts-id
                (let ((ts-data (unwrap! (map-get? timesheets { timesheet-id: ts-id }) ERR-TIMESHEET-NOT-FOUND)))
                    (asserts! (get verified ts-data) ERR-NOT-AUTHORIZED)
                    true
                )
            true
        )

        ;; Create invoice
        (map-set invoices
            { invoice-id: invoice-id }
            {
                freelancer: freelancer,
                client: client,
                amount: amount,
                tax-withheld: tax-amount,
                description: description,
                timesheet-id: timesheet-id,
                paid: false,
                created-at: block-height,
                paid-at: none
            }
        )

        ;; Add to freelancer's invoice list
        (match (map-get? freelancer-invoices { freelancer: freelancer })
            existing-invoices
                (map-set freelancer-invoices
                    { freelancer: freelancer }
                    { invoice-ids: (unwrap-panic (as-max-len? (append (get invoice-ids existing-invoices) invoice-id) u100)) }
                )
            ;; First invoice for this freelancer
            (map-set freelancer-invoices
                { freelancer: freelancer }
                { invoice-ids: (list invoice-id) }
            )
        )

        ;; Add to client's invoice list
        (match (map-get? client-invoices { client: client })
            existing-invoices
                (map-set client-invoices
                    { client: client }
                    { invoice-ids: (unwrap-panic (as-max-len? (append (get invoice-ids existing-invoices) invoice-id) u100)) }
                )
            ;; First invoice for this client
            (map-set client-invoices
                { client: client }
                { invoice-ids: (list invoice-id) }
            )
        )

        ;; Increment nonce
        (var-set invoice-nonce invoice-id)

        (ok invoice-id)
    )
)

;; Pay an invoice
(define-public (pay-invoice (invoice-id uint))
    (let
        (
            (invoice-data (unwrap! (map-get? invoices { invoice-id: invoice-id }) ERR-INVOICE-NOT-FOUND))
            (client tx-sender)
            (freelancer (get freelancer invoice-data))
            (total-amount (get amount invoice-data))
            (tax-amount (get tax-withheld invoice-data))
            (net-amount (- total-amount tax-amount))
        )
        ;; Verify client is the one paying
        (asserts! (is-eq client (get client invoice-data)) ERR-NOT-AUTHORIZED)

        ;; Check if already paid
        (asserts! (not (get paid invoice-data)) ERR-INVOICE-ALREADY-PAID)

        ;; Transfer net amount to freelancer
        (try! (stx-transfer? net-amount client freelancer))

        ;; Transfer tax amount to contract (held for tax authority)
        (try! (stx-transfer? tax-amount client (as-contract tx-sender)))

        ;; Update total taxes collected
        (var-set total-taxes-collected (+ (var-get total-taxes-collected) tax-amount))

        ;; Mark invoice as paid
        (map-set invoices
            { invoice-id: invoice-id }
            (merge invoice-data {
                paid: true,
                paid-at: (some block-height)
            })
        )

        (ok true)
    )
)

;; Set custom tax rate for a freelancer (only contract owner)
(define-public (set-freelancer-tax-rate (freelancer principal) (tax-rate uint))
    (begin
        ;; Only contract owner can set tax rates
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

        ;; Validate tax rate
        (asserts! (<= tax-rate MAX-TAX-RATE) ERR-INVALID-TAX-RATE)

        ;; Set custom tax rate
        (map-set freelancer-tax-rates
            { freelancer: freelancer }
            { tax-rate: tax-rate }
        )

        (ok true)
    )
)

;; Update platform-wide tax rate (only contract owner)
(define-public (set-platform-tax-rate (tax-rate uint))
    (begin
        ;; Only contract owner can update
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

        ;; Validate tax rate
        (asserts! (<= tax-rate MAX-TAX-RATE) ERR-INVALID-TAX-RATE)

        ;; Update platform tax rate
        (var-set platform-tax-rate tax-rate)

        (ok true)
    )
)

;; Withdraw collected taxes (only contract owner)
(define-public (withdraw-taxes (recipient principal) (amount uint))
    (begin
        ;; Only contract owner can withdraw
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

        ;; Transfer taxes
        (try! (as-contract (stx-transfer? amount tx-sender recipient)))

        (ok true)
    )
)

;; read only functions
;;

;; Get invoice details
(define-read-only (get-invoice (invoice-id uint))
    (map-get? invoices { invoice-id: invoice-id })
)

;; Get timesheet details
(define-read-only (get-timesheet (timesheet-id uint))
    (map-get? timesheets { timesheet-id: timesheet-id })
)

;; Get skill details
(define-read-only (get-skill (skill-id uint))
    (map-get? skills { skill-id: skill-id })
)

;; Get freelancer's skills
(define-read-only (get-freelancer-skills (freelancer principal))
    (map-get? freelancer-skills { freelancer: freelancer })
)

;; Get freelancer's invoices
(define-read-only (get-freelancer-invoices (freelancer principal))
    (map-get? freelancer-invoices { freelancer: freelancer })
)

;; Get client's invoices
(define-read-only (get-client-invoices (client principal))
    (map-get? client-invoices { client: client })
)

;; Get tax rate for a freelancer
(define-read-only (get-tax-rate (freelancer principal))
    (match (map-get? freelancer-tax-rates { freelancer: freelancer })
        custom-rate (get tax-rate custom-rate)
        (var-get platform-tax-rate)
    )
)

;; Get platform tax rate
(define-read-only (get-platform-tax-rate)
    (var-get platform-tax-rate)
)

;; Get total taxes collected
(define-read-only (get-total-taxes-collected)
    (var-get total-taxes-collected)
)

;; Get current invoice nonce
(define-read-only (get-invoice-nonce)
    (var-get invoice-nonce)
)

;; Get current timesheet nonce
(define-read-only (get-timesheet-nonce)
    (var-get timesheet-nonce)
)

;; Get current skill nonce
(define-read-only (get-skill-nonce)
    (var-get skill-nonce)
)

;; Calculate invoice amount from timesheet
(define-read-only (calculate-invoice-amount (timesheet-id uint))
    (match (map-get? timesheets { timesheet-id: timesheet-id })
        timesheet-data
            (let
                (
                    (hours (get hours-worked timesheet-data))
                    (rate (get hourly-rate timesheet-data))
                    (total-amount (* hours rate))
                    (tax-rate (get-tax-rate (get freelancer timesheet-data)))
                    (tax-amount (/ (* total-amount tax-rate) BASIS-POINTS))
                )
                (ok {
                    total-amount: total-amount,
                    tax-withheld: tax-amount,
                    net-amount: (- total-amount tax-amount)
                })
            )
        ERR-TIMESHEET-NOT-FOUND
    )
)

;; private functions
;;

