# MediChain: Decentralized Healthcare Claims Management System

## Overview

MediChain is a blockchain-based platform built on the Stacks blockchain that provides transparent and automated healthcare insurance claim processing. The system connects patients, healthcare providers, and insurance companies in a trustless environment, eliminating intermediaries and reducing processing time for healthcare claims.

## Core Features

### Multi-Party Ecosystem
- **Patient Management**: Registration with insurance policy details and coverage tracking
- **Healthcare Provider Network**: Verified medical professionals and organizations
- **Insurance Company Integration**: Multiple insurers with configurable coverage types
- **Emergency Fund**: Reserve pool for critical healthcare payment situations

### Claim Processing Workflow
1. Provider submits claim on behalf of patient
2. Automated validation of coverage limits and provider credentials
3. Administrative review and adjudication
4. Automated payment initiation upon approval
5. Settlement from insurer to provider

## Technical Specifications

### Blockchain Parameters
- **Block Time**: 144 blocks per day (10-minute block time)
- **Maximum Description Length**: 100 characters
- **Maximum ID Length**: 50 characters
- **Maximum Coverage Types**: 10 per insurer
- **Maximum Rejection Reason**: 200 characters

### Error Codes
- **u100**: Owner-only operation
- **u101**: Entity not found
- **u102**: Entity already exists
- **u103**: Insufficient funds
- **u104**: Invalid amount (zero or negative)
- **u105**: Unauthorized access
- **u106**: System paused
- **u107**: Claim expired
- **u108**: Already processed
- **u109**: Coverage limit exceeded
- **u110**: Provider not verified
- **u111**: Invalid input
- **u112**: Payment failed
- **u113**: Emergency fund depleted

## Contract Functions

### Administrative Functions

#### grant-admin-access
Adds a new administrator to the system.
```clarity
(grant-admin-access (admin-candidate principal))
```
- **Access**: Contract owner only
- **Returns**: Boolean success indicator

#### revoke-admin-access
Removes administrator privileges from an address.
```clarity
(revoke-admin-access (admin-address principal))
```
- **Access**: Contract owner only
- **Returns**: Boolean success indicator

#### toggle-system-operation
Enables or disables system-wide operations for maintenance.
```clarity
(toggle-system-operation)
```
- **Access**: Contract owner only
- **Returns**: Boolean success indicator

#### contribute-emergency-funds
Deposits funds into the emergency payment reserve.
```clarity
(contribute-emergency-funds)
```
- **Access**: Administrators only
- **Returns**: Updated emergency fund balance

### Patient Functions

#### enroll-patient
Registers a new patient with insurance coverage details.
```clarity
(enroll-patient (patient-name (string-ascii 100)) 
                (policy-number (string-ascii 50)) 
                (coverage-amount uint))
```
- **Access**: Any wallet (self-registration)
- **Returns**: Assigned patient ID
- **Validations**: Unique wallet, valid inputs, positive coverage amount

#### adjust-patient-coverage
Modifies an existing patient's coverage limit.
```clarity
(adjust-patient-coverage (patient-id uint) (updated-limit uint))
```
- **Access**: Administrators only
- **Returns**: Boolean success indicator

### Provider Functions

#### register-healthcare-provider
Registers a new healthcare provider in the network.
```clarity
(register-healthcare-provider (provider-name (string-ascii 100))
                               (license-number (string-ascii 50))
                               (specialty-field (string-ascii 50)))
```
- **Access**: Any wallet (self-registration)
- **Returns**: Assigned provider ID
- **Validations**: Unique wallet, valid credentials

#### certify-provider
Approves provider credentials for claim processing eligibility.
```clarity
(certify-provider (provider-id uint))
```
- **Access**: Administrators only
- **Returns**: Boolean success indicator

### Insurance Company Functions

#### onboard-insurance-company
Adds an insurance company to the platform.
```clarity
(onboard-insurance-company (insurer-id (string-ascii 50))
                           (company-name (string-ascii 100))
                           (coverage-types (list 10 (string-ascii 50))))
```
- **Access**: Administrators only
- **Returns**: Boolean success indicator
- **Validations**: Unique insurer ID, at least one coverage type

### Claims Processing Functions

#### file-insurance-claim
Creates a new insurance claim for review.
```clarity
(file-insurance-claim (patient-id uint)
                      (provider-id uint)
                      (insurer-id (string-ascii 50))
                      (treatment-description (string-ascii 100))
                      (billed-amount uint))
```
- **Access**: Verified providers only
- **Returns**: Assigned claim ID
- **Validations**: 
  - Provider must be verified
  - Provider must match transaction sender
  - Patient must have sufficient coverage
  - Claim expires after 144 blocks (1 day)

#### adjudicate-claim
Reviews and approves or rejects a submitted claim.
```clarity
(adjudicate-claim (claim-id uint)
                  (approval-decision bool)
                  (reimbursement-value (optional uint))
                  (denial-reason (optional (string-ascii 200))))
```
- **Access**: Administrators only
- **Returns**: Boolean success indicator
- **Effects**: Creates payment transaction if approved

### Payment Functions

#### settle-payment
Settles payment from insurer to provider.
```clarity
(settle-payment (payment-id uint))
```
- **Access**: Insurance company wallet only
- **Returns**: Boolean success indicator
- **Effects**: Transfers STX tokens from insurer to provider

#### process-emergency-settlement
Processes payment from the emergency reserve fund.
```clarity
(process-emergency-settlement (payment-id uint))
```
- **Access**: Administrators only
- **Returns**: Boolean success indicator
- **Effects**: Transfers STX from emergency fund to provider

### Read-Only Functions

#### fetch-patient-profile
Retrieves complete patient information by ID.
```clarity
(fetch-patient-profile (patient-id uint))
```

#### fetch-provider-profile
Retrieves complete provider information by ID.
```clarity
(fetch-provider-profile (provider-id uint))
```

#### fetch-claim-details
Retrieves complete claim information by ID.
```clarity
(fetch-claim-details (claim-id uint))
```

#### fetch-payment-details
Retrieves payment transaction information by ID.
```clarity
(fetch-payment-details (payment-id uint))
```

#### lookup-patient-by-wallet
Resolves patient ID from wallet address.
```clarity
(lookup-patient-by-wallet (wallet principal))
```

#### lookup-provider-by-wallet
Resolves provider ID from wallet address.
```clarity
(lookup-provider-by-wallet (wallet principal))
```

#### fetch-insurer-details
Retrieves insurance company information.
```clarity
(fetch-insurer-details (insurer-id (string-ascii 50)))
```

#### fetch-platform-metrics
Provides comprehensive platform statistics.
```clarity
(fetch-platform-metrics)
```
Returns:
- System operational status
- Total enrolled patients
- Total registered providers
- Total submitted claims
- Total processed payments
- Emergency fund balance

#### calculate-available-coverage
Calculates remaining coverage available for a patient.
```clarity
(calculate-available-coverage (patient-id uint))
```

#### check-claim-expiration
Determines if a claim has passed its expiration date.
```clarity
(check-claim-expiration (claim-id uint))
```

## Data Structures

### Patient Record
```clarity
{
    wallet-address: principal,
    full-name: string-ascii 100,
    policy-identifier: string-ascii 50,
    total-coverage-limit: uint,
    coverage-utilized: uint,
    account-active: bool,
    registration-block: uint
}
```

### Provider Record
```clarity
{
    wallet-address: principal,
    organization-name: string-ascii 100,
    medical-license: string-ascii 50,
    medical-specialty: string-ascii 50,
    verification-status: bool,
    account-active: bool,
    registration-block: uint
}
```

### Insurance Company Record
```clarity
{
    company-name: string-ascii 100,
    wallet-address: principal,
    supported-coverage: list 10 string-ascii 50,
    company-active: bool
}
```

### Claim Record
```clarity
{
    patient-id: uint,
    provider-id: uint,
    insurer-identifier: string-ascii 50,
    service-details: string-ascii 100,
    requested-amount: uint,
    processing-status: string-ascii 20,
    submission-block: uint,
    completion-block: optional uint,
    expiration-block: uint,
    reimbursement-amount: optional uint,
    denial-explanation: optional string-ascii 200
}
```

### Payment Transaction Record
```clarity
{
    associated-claim: uint,
    payer-address: principal,
    payee-address: principal,
    transfer-amount: uint,
    transaction-category: string-ascii 20,
    settlement-status: string-ascii 20,
    initiation-block: uint,
    completion-block: optional uint
}
```

## Workflow Example

### Complete Claim Processing Flow

1. **Patient Enrollment**
   ```clarity
   (enroll-patient "John Doe" "POL-12345" u100000)
   ;; Returns: u1 (patient-id)
   ```

2. **Provider Registration**
   ```clarity
   (register-healthcare-provider "City Hospital" "LIC-67890" "General Medicine")
   ;; Returns: u1 (provider-id)
   ```

3. **Provider Verification** (Admin)
   ```clarity
   (certify-provider u1)
   ```

4. **Insurance Company Onboarding** (Admin)
   ```clarity
   (onboard-insurance-company "INS-001" "HealthGuard Insurance" 
                              (list "general" "surgical" "emergency"))
   ```

5. **Claim Submission** (Provider)
   ```clarity
   (file-insurance-claim u1 u1 "INS-001" "Annual checkup and blood tests" u5000)
   ;; Returns: u1 (claim-id)
   ```

6. **Claim Adjudication** (Admin)
   ```clarity
   (adjudicate-claim u1 true (some u4500) none)
   ;; Automatically creates payment transaction
   ```

7. **Payment Settlement** (Insurer)
   ```clarity
   (settle-payment u1)
   ;; Transfers STX from insurer to provider
   ```

## Security Considerations

### Access Control
- Owner-only functions for critical administrative operations
- Multi-tier admin system for operational flexibility
- Provider verification requirement prevents unauthorized claims
- Wallet-based authentication for all transactions

### Validation
- Comprehensive input validation on all public functions
- Coverage limit checks prevent over-utilization
- Expiration mechanism prevents stale claim processing
- Double-processing prevention on claims and payments

### Emergency Mechanisms
- System pause functionality for security incidents
- Emergency fund for critical payment situations
- Administrative override capabilities for edge cases