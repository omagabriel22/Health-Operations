;; MediChain: Decentralized Healthcare Claims Management System Contract
;; A blockchain-based platform for transparent, automated healthcare insurance claim processing
;; that connects patients, healthcare providers, and insurance companies in a trustless environment.
;; The system handles claim submissions, approvals, payment processing, and maintains an emergency
;; fund for critical healthcare payment situations.

;; The deploying wallet becomes the contract administrator
(define-constant contract-administrator tx-sender)

;; Blockchain timing and size constraints
(define-constant blocks-per-day u144)
(define-constant maximum-description-length u100)
(define-constant maximum-id-length u50)
(define-constant maximum-coverage-types u10)
(define-constant maximum-rejection-length u200)

;; Error codes for failed operations
(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-EXISTS (err u102))
(define-constant ERR-INSUFFICIENT-FUNDS (err u103))
(define-constant ERR-INVALID-AMOUNT (err u104))
(define-constant ERR-UNAUTHORIZED-ACCESS (err u105))
(define-constant ERR-SYSTEM-PAUSED (err u106))
(define-constant ERR-CLAIM-EXPIRED (err u107))
(define-constant ERR-ALREADY-PROCESSED (err u108))
(define-constant ERR-COVERAGE-LIMIT-EXCEEDED (err u109))
(define-constant ERR-PROVIDER-NOT-VERIFIED (err u110))
(define-constant ERR-INVALID-INPUT (err u111))
(define-constant ERR-PAYMENT-FAILED (err u112))
(define-constant ERR-EMERGENCY-FUND-DEPLETED (err u113))

;; Global system state variables
(define-data-var system-operational bool true)
(define-data-var emergency-fund-balance uint u0)

;; Sequential ID generators for entities
(define-data-var patient-counter uint u1)
(define-data-var provider-counter uint u1)
(define-data-var claim-counter uint u1)
(define-data-var payment-counter uint u1)

;; Patient healthcare records with insurance policy details
(define-map patient-records
    { patient-id: uint }
    {
        wallet-address: principal,
        full-name: (string-ascii 100),
        policy-identifier: (string-ascii 50),
        total-coverage-limit: uint,
        coverage-utilized: uint,
        account-active: bool,
        registration-block: uint
    }
)

;; Healthcare provider credentials and verification status
(define-map provider-records
    { provider-id: uint }
    {
        wallet-address: principal,
        organization-name: (string-ascii 100),
        medical-license: (string-ascii 50),
        medical-specialty: (string-ascii 50),
        verification-status: bool,
        account-active: bool,
        registration-block: uint
    }
)

;; Insurance company configurations and coverage offerings
(define-map insurance-companies
    { insurer-identifier: (string-ascii 50) }
    {
        company-name: (string-ascii 100),
        wallet-address: principal,
        supported-coverage: (list 10 (string-ascii 50)),
        company-active: bool
    }
)

;; Healthcare insurance claims with complete lifecycle tracking
(define-map claim-records
    { claim-id: uint }
    {
        patient-id: uint,
        provider-id: uint,
        insurer-identifier: (string-ascii 50),
        service-details: (string-ascii 100),
        requested-amount: uint,
        processing-status: (string-ascii 20),
        submission-block: uint,
        completion-block: (optional uint),
        expiration-block: uint,
        reimbursement-amount: (optional uint),
        denial-explanation: (optional (string-ascii 200))
    }
)

;; Payment transaction records with settlement tracking
(define-map payment-transactions
    { payment-id: uint }
    {
        associated-claim: uint,
        payer-address: principal,
        payee-address: principal,
        transfer-amount: uint,
        transaction-category: (string-ascii 20),
        settlement-status: (string-ascii 20),
        initiation-block: uint,
        completion-block: (optional uint)
    }
)

;; Address-to-ID lookup tables for quick entity resolution
(define-map patient-wallet-lookup principal uint)
(define-map provider-wallet-lookup principal uint)

;; Administrative privilege registry
(define-map administrator-registry principal bool)

;; Validates text fields meet minimum and maximum length requirements
(define-private (validate-description-field (input-text (string-ascii 100)))
    (and 
        (> (len input-text) u0) 
        (<= (len input-text) maximum-description-length)
    )
)

;; Validates identifier fields meet length constraints
(define-private (validate-identifier-field (input-id (string-ascii 50)))
    (and 
        (> (len input-id) u0) 
        (<= (len input-id) maximum-id-length)
    )
)

;; Ensures wallet address is not the contract's own address
(define-private (validate-wallet-address (wallet principal))
    (not (is-eq wallet (as-contract tx-sender)))
)

;; Checks that numeric amount is greater than zero
(define-private (validate-positive-amount (amount uint))
    (> amount u0)
)

;; Verifies coverage type list contains at least one entry
(define-private (validate-coverage-list (coverage-types (list 10 (string-ascii 50))))
    (> (len coverage-types) u0)
)

;; Confirms transaction sender is the contract owner
(define-private (check-owner-privileges)
    (is-eq tx-sender contract-administrator)
)

;; Confirms transaction sender has admin rights
(define-private (check-admin-privileges)
    (or 
        (check-owner-privileges)
        (default-to false (map-get? administrator-registry tx-sender))
    )
)

;; Verifies system is not in maintenance mode
(define-private (check-system-status)
    (var-get system-operational)
)

;; Adds a new administrator to the privilege list
(define-public (grant-admin-access (admin-candidate principal))
    (begin
        (asserts! (check-owner-privileges) ERR-OWNER-ONLY)
        (asserts! (validate-wallet-address admin-candidate) ERR-INVALID-INPUT)
        (ok (map-set administrator-registry admin-candidate true))
    )
)

;; Removes administrator privileges from an address
(define-public (revoke-admin-access (admin-address principal))
    (begin
        (asserts! (check-owner-privileges) ERR-OWNER-ONLY)
        (asserts! (validate-wallet-address admin-address) ERR-INVALID-INPUT)
        (ok (map-delete administrator-registry admin-address))
    )
)

;; Enables or disables system-wide operations
(define-public (toggle-system-operation)
    (begin
        (asserts! (check-owner-privileges) ERR-OWNER-ONLY)
        (ok (var-set system-operational (not (var-get system-operational))))
    )
)

;; Deposits funds into emergency payment reserve
(define-public (contribute-emergency-funds)
    (begin
        (asserts! (check-admin-privileges) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (check-system-status) ERR-SYSTEM-PAUSED)
        (let ((contribution-amount (stx-get-balance tx-sender)))
            (asserts! (validate-positive-amount contribution-amount) ERR-INVALID-AMOUNT)
            (try! (stx-transfer? contribution-amount tx-sender (as-contract tx-sender)))
            (ok (var-set emergency-fund-balance (+ (var-get emergency-fund-balance) contribution-amount)))
        )
    )
)

;; Enrolls a new patient with insurance coverage details
(define-public (enroll-patient
    (patient-name (string-ascii 100))
    (policy-number (string-ascii 50))
    (coverage-amount uint)
)
    (begin
        (asserts! (check-system-status) ERR-SYSTEM-PAUSED)
        (asserts! (is-none (map-get? patient-wallet-lookup tx-sender)) ERR-ALREADY-EXISTS)
        (asserts! (validate-description-field patient-name) ERR-INVALID-INPUT)
        (asserts! (validate-identifier-field policy-number) ERR-INVALID-INPUT)
        (asserts! (validate-positive-amount coverage-amount) ERR-INVALID-AMOUNT)
        
        (let ((assigned-patient-id (var-get patient-counter)))
            (map-set patient-records
                { patient-id: assigned-patient-id }
                {
                    wallet-address: tx-sender,
                    full-name: patient-name,
                    policy-identifier: policy-number,
                    total-coverage-limit: coverage-amount,
                    coverage-utilized: u0,
                    account-active: true,
                    registration-block: block-height
                }
            )
            (map-set patient-wallet-lookup tx-sender assigned-patient-id)
            (var-set patient-counter (+ assigned-patient-id u1))
            (ok assigned-patient-id)
        )
    )
)

;; Modifies existing patient's coverage limit
(define-public (adjust-patient-coverage
    (patient-id uint)
    (updated-limit uint)
)
    (begin
        (asserts! (check-admin-privileges) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (check-system-status) ERR-SYSTEM-PAUSED)
        (asserts! (validate-positive-amount patient-id) ERR-INVALID-INPUT)
        (asserts! (validate-positive-amount updated-limit) ERR-INVALID-AMOUNT)
        
        (match (map-get? patient-records { patient-id: patient-id })
            existing-patient
            (begin
                (map-set patient-records
                    { patient-id: patient-id }
                    (merge existing-patient { total-coverage-limit: updated-limit })
                )
                (ok true)
            )
            ERR-NOT-FOUND
        )
    )
)

;; Registers a new healthcare provider in the network
(define-public (register-healthcare-provider
    (provider-name (string-ascii 100))
    (license-number (string-ascii 50))
    (specialty-field (string-ascii 50))
)
    (begin
        (asserts! (check-system-status) ERR-SYSTEM-PAUSED)
        (asserts! (is-none (map-get? provider-wallet-lookup tx-sender)) ERR-ALREADY-EXISTS)
        (asserts! (validate-description-field provider-name) ERR-INVALID-INPUT)
        (asserts! (validate-identifier-field license-number) ERR-INVALID-INPUT)
        (asserts! (validate-identifier-field specialty-field) ERR-INVALID-INPUT)
        
        (let ((assigned-provider-id (var-get provider-counter)))
            (map-set provider-records
                { provider-id: assigned-provider-id }
                {
                    wallet-address: tx-sender,
                    organization-name: provider-name,
                    medical-license: license-number,
                    medical-specialty: specialty-field,
                    verification-status: false,
                    account-active: true,
                    registration-block: block-height
                }
            )
            (map-set provider-wallet-lookup tx-sender assigned-provider-id)
            (var-set provider-counter (+ assigned-provider-id u1))
            (ok assigned-provider-id)
        )
    )
)

;; Approves provider credentials for claim processing
(define-public (certify-provider (provider-id uint))
    (begin
        (asserts! (check-admin-privileges) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (check-system-status) ERR-SYSTEM-PAUSED)
        (asserts! (validate-positive-amount provider-id) ERR-INVALID-INPUT)
        
        (match (map-get? provider-records { provider-id: provider-id })
            existing-provider
            (begin
                (map-set provider-records
                    { provider-id: provider-id }
                    (merge existing-provider { verification-status: true })
                )
                (ok true)
            )
            ERR-NOT-FOUND
        )
    )
)

;; Adds insurance company to the platform
(define-public (onboard-insurance-company
    (insurer-id (string-ascii 50))
    (company-name (string-ascii 100))
    (coverage-types (list 10 (string-ascii 50)))
)
    (begin
        (asserts! (check-admin-privileges) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (check-system-status) ERR-SYSTEM-PAUSED)
        (asserts! (validate-identifier-field insurer-id) ERR-INVALID-INPUT)
        (asserts! (validate-description-field company-name) ERR-INVALID-INPUT)
        (asserts! (validate-coverage-list coverage-types) ERR-INVALID-INPUT)
        (asserts! (is-none (map-get? insurance-companies { insurer-identifier: insurer-id })) ERR-ALREADY-EXISTS)
        
        (map-set insurance-companies
            { insurer-identifier: insurer-id }
            {
                company-name: company-name,
                wallet-address: tx-sender,
                supported-coverage: coverage-types,
                company-active: true
            }
        )
        (ok true)
    )
)

;; Creates new insurance claim for review
(define-public (file-insurance-claim
    (patient-id uint)
    (provider-id uint)
    (insurer-id (string-ascii 50))
    (treatment-description (string-ascii 100))
    (billed-amount uint)
)
    (begin
        (asserts! (check-system-status) ERR-SYSTEM-PAUSED)
        (asserts! (validate-positive-amount patient-id) ERR-INVALID-INPUT)
        (asserts! (validate-positive-amount provider-id) ERR-INVALID-INPUT)
        (asserts! (validate-identifier-field insurer-id) ERR-INVALID-INPUT)
        (asserts! (validate-description-field treatment-description) ERR-INVALID-INPUT)
        (asserts! (validate-positive-amount billed-amount) ERR-INVALID-AMOUNT)
        
        ;; Confirm submitter is authorized provider
        (let ((submitter-provider-id (unwrap! (map-get? provider-wallet-lookup tx-sender) ERR-UNAUTHORIZED-ACCESS)))
            (asserts! (is-eq submitter-provider-id provider-id) ERR-UNAUTHORIZED-ACCESS)
        )
        
        ;; Verify provider certification status
        (let ((provider-info (unwrap! (map-get? provider-records { provider-id: provider-id }) ERR-NOT-FOUND)))
            (asserts! (get verification-status provider-info) ERR-PROVIDER-NOT-VERIFIED)
        )
        
        ;; Check patient has sufficient coverage available
        (match (map-get? patient-records { patient-id: patient-id })
            patient-info
            (begin
                (asserts! (>= (- (get total-coverage-limit patient-info) (get coverage-utilized patient-info)) billed-amount) ERR-COVERAGE-LIMIT-EXCEEDED)
                
                ;; Record new claim submission
                (let ((assigned-claim-id (var-get claim-counter)))
                    (map-set claim-records
                        { claim-id: assigned-claim-id }
                        {
                            patient-id: patient-id,
                            provider-id: provider-id,
                            insurer-identifier: insurer-id,
                            service-details: treatment-description,
                            requested-amount: billed-amount,
                            processing-status: "pending",
                            submission-block: block-height,
                            completion-block: none,
                            expiration-block: (+ block-height blocks-per-day),
                            reimbursement-amount: none,
                            denial-explanation: none
                        }
                    )
                    (var-set claim-counter (+ assigned-claim-id u1))
                    (ok assigned-claim-id)
                )
            )
            ERR-NOT-FOUND
        )
    )
)

;; Reviews and adjudicates submitted claim
(define-public (adjudicate-claim
    (claim-id uint)
    (approval-decision bool)
    (reimbursement-value (optional uint))
    (denial-reason (optional (string-ascii 200)))
)
    (begin
        (asserts! (check-admin-privileges) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (check-system-status) ERR-SYSTEM-PAUSED)
        (asserts! (validate-positive-amount claim-id) ERR-INVALID-INPUT)
        
        (match (map-get? claim-records { claim-id: claim-id })
            claim-info
            (begin
                (asserts! (is-eq (get processing-status claim-info) "pending") ERR-ALREADY-PROCESSED)
                (asserts! (<= block-height (get expiration-block claim-info)) ERR-CLAIM-EXPIRED)
                
                (let ((adjudication-result (if approval-decision "approved" "rejected")))
                    (map-set claim-records
                        { claim-id: claim-id }
                        (merge claim-info {
                            processing-status: adjudication-result,
                            completion-block: (some block-height),
                            reimbursement-amount: reimbursement-value,
                            denial-explanation: denial-reason
                        })
                    )
                    
                    ;; Initialize payment if claim approved
                    (if approval-decision
                        (match reimbursement-value
                            approved-amount
                            (begin
                                (try! (initialize-payment-transaction claim-id approved-amount))
                                true
                            )
                            (begin
                                (try! (initialize-payment-transaction claim-id (get requested-amount claim-info)))
                                true
                            )
                        )
                        true
                    )
                    (ok true)
                )
            )
            ERR-NOT-FOUND
        )
    )
)

;; Generates payment record for approved claim
(define-private (initialize-payment-transaction (claim-id uint) (payment-value uint))
    (begin
        (match (map-get? claim-records { claim-id: claim-id })
            claim-details
            (begin
                (let ((assigned-payment-id (var-get payment-counter))
                      (patient-data (unwrap! (map-get? patient-records { patient-id: (get patient-id claim-details) }) ERR-NOT-FOUND))
                      (provider-data (unwrap! (map-get? provider-records { provider-id: (get provider-id claim-details) }) ERR-NOT-FOUND))
                      (insurer-data (unwrap! (map-get? insurance-companies { insurer-identifier: (get insurer-identifier claim-details) }) ERR-NOT-FOUND)))
                    
                    ;; Create new payment entry
                    (map-set payment-transactions
                        { payment-id: assigned-payment-id }
                        {
                            associated-claim: claim-id,
                            payer-address: (get wallet-address insurer-data),
                            payee-address: (get wallet-address provider-data),
                            transfer-amount: payment-value,
                            transaction-category: "claim-reimbursement",
                            settlement-status: "pending",
                            initiation-block: block-height,
                            completion-block: none
                        }
                    )
                    
                    ;; Update patient coverage utilization
                    (map-set patient-records
                        { patient-id: (get patient-id claim-details) }
                        (merge patient-data { coverage-utilized: (+ (get coverage-utilized patient-data) payment-value) })
                    )
                    
                    (var-set payment-counter (+ assigned-payment-id u1))
                    (ok assigned-payment-id)
                )
            )
            ERR-NOT-FOUND
        )
    )
)

;; Settles payment from insurer to provider
(define-public (settle-payment (payment-id uint))
    (begin
        (asserts! (check-system-status) ERR-SYSTEM-PAUSED)
        (asserts! (validate-positive-amount payment-id) ERR-INVALID-INPUT)
        
        (match (map-get? payment-transactions { payment-id: payment-id })
            payment-info
            (begin
                (asserts! (is-eq (get settlement-status payment-info) "pending") ERR-ALREADY-PROCESSED)
                (asserts! (is-eq tx-sender (get payer-address payment-info)) ERR-UNAUTHORIZED-ACCESS)
                
                ;; Execute fund transfer
                (try! (stx-transfer? (get transfer-amount payment-info) tx-sender (get payee-address payment-info)))
                
                ;; Mark payment as complete
                (map-set payment-transactions
                    { payment-id: payment-id }
                    (merge payment-info {
                        settlement-status: "completed",
                        completion-block: (some block-height)
                    })
                )
                
                (ok true)
            )
            ERR-NOT-FOUND
        )
    )
)

;; Processes payment from emergency reserve fund
(define-public (process-emergency-settlement (payment-id uint))
    (begin
        (asserts! (check-admin-privileges) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (check-system-status) ERR-SYSTEM-PAUSED)
        (asserts! (validate-positive-amount payment-id) ERR-INVALID-INPUT)
        
        (match (map-get? payment-transactions { payment-id: payment-id })
            payment-info
            (begin
                (asserts! (is-eq (get settlement-status payment-info) "pending") ERR-ALREADY-PROCESSED)
                (asserts! (>= (var-get emergency-fund-balance) (get transfer-amount payment-info)) ERR-EMERGENCY-FUND-DEPLETED)
                
                ;; Disburse from emergency fund
                (try! (as-contract (stx-transfer? (get transfer-amount payment-info) tx-sender (get payee-address payment-info))))
                
                ;; Reduce emergency fund balance
                (var-set emergency-fund-balance (- (var-get emergency-fund-balance) (get transfer-amount payment-info)))
                
                ;; Update payment record
                (map-set payment-transactions
                    { payment-id: payment-id }
                    (merge payment-info {
                        settlement-status: "emergency-completed",
                        completion-block: (some block-height)
                    })
                )
                
                (ok true)
            )
            ERR-NOT-FOUND
        )
    )
)

;; Retrieves patient profile by ID
(define-read-only (fetch-patient-profile (patient-id uint))
    (map-get? patient-records { patient-id: patient-id })
)

;; Retrieves provider profile by ID
(define-read-only (fetch-provider-profile (provider-id uint))
    (map-get? provider-records { provider-id: provider-id })
)

;; Retrieves claim details by ID
(define-read-only (fetch-claim-details (claim-id uint))
    (map-get? claim-records { claim-id: claim-id })
)

;; Retrieves payment transaction by ID
(define-read-only (fetch-payment-details (payment-id uint))
    (map-get? payment-transactions { payment-id: payment-id })
)

;; Resolves patient ID from wallet address
(define-read-only (lookup-patient-by-wallet (wallet principal))
    (map-get? patient-wallet-lookup wallet)
)

;; Resolves provider ID from wallet address
(define-read-only (lookup-provider-by-wallet (wallet principal))
    (map-get? provider-wallet-lookup wallet)
)

;; Retrieves insurance company information
(define-read-only (fetch-insurer-details (insurer-id (string-ascii 50)))
    (map-get? insurance-companies { insurer-identifier: insurer-id })
)

;; Provides comprehensive platform statistics
(define-read-only (fetch-platform-metrics)
    {
        system-active: (var-get system-operational),
        enrolled-patients: (- (var-get patient-counter) u1),
        registered-providers: (- (var-get provider-counter) u1),
        submitted-claims: (- (var-get claim-counter) u1),
        processed-payments: (- (var-get payment-counter) u1),
        emergency-reserves: (var-get emergency-fund-balance)
    }
)

;; Calculates available coverage for patient
(define-read-only (calculate-available-coverage (patient-id uint))
    (match (map-get? patient-records { patient-id: patient-id })
        patient-info
        (some (- (get total-coverage-limit patient-info) (get coverage-utilized patient-info)))
        none
    )
)

;; Determines if claim has passed expiration date
(define-read-only (check-claim-expiration (claim-id uint))
    (match (map-get? claim-records { claim-id: claim-id })
        claim-info
        (some (> block-height (get expiration-block claim-info)))
        none
    )
)

;; Queries pending payments for specific address
(define-read-only (query-pending-payments (wallet principal))
    (let ((placeholder-result (list)))
        (ok "Payment query functionality requires external indexing service")
    )
)