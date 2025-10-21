# TalentBill

A decentralized freelancer invoicing platform built on the Stacks blockchain, featuring skill verification, time tracking integration, and automatic tax withholding.

## Overview

TalentBill is a smart contract solution that enables freelancers to manage their invoicing workflow on-chain with built-in features for skill verification, timesheet tracking, and automated tax withholding. The platform provides transparency, trust, and compliance for both freelancers and clients in the gig economy.

## Features

### Invoice Management
- Create invoices with detailed descriptions
- Link invoices to verified timesheets for accuracy
- Automatic calculation of tax withholding
- Track payment status and history
- Maintain separate invoice lists for freelancers and clients

### Skill Verification
- Freelancers can add skills to their profile
- Third-party verification system for skill validation
- Support for up to 50 verified skills per freelancer
- Timestamped verification records with verifier information

### Time Tracking Integration
- Create timesheet entries with hours worked and hourly rates
- Client verification of timesheets before invoice creation
- Automatic invoice amount calculation from timesheets
- Detailed work descriptions for transparency

### Tax Withholding System
- Automatic tax calculation and withholding on all invoices
- Customizable tax rates per freelancer
- Platform-wide default tax rate (15% default)
- Maximum tax rate cap of 50%
- Separate tax collection held in contract
- Secure tax withdrawal for authorized entities

## Technical Specifications

### Blockchain
- **Platform**: Stacks Blockchain
- **Language**: Clarity
- **Version**: 1.0.0

### Contract Architecture

#### Data Structures

**Invoices**
```clarity
{
  invoice-id: uint,
  freelancer: principal,
  client: principal,
  amount: uint,
  tax-withheld: uint,
  description: string-utf8 500,
  timesheet-id: optional uint,
  paid: bool,
  created-at: uint,
  paid-at: optional uint
}
```

**Timesheets**
```clarity
{
  timesheet-id: uint,
  freelancer: principal,
  client: principal,
  hours-worked: uint,
  hourly-rate: uint,
  description: string-utf8 500,
  verified: bool,
  created-at: uint
}
```

**Skills**
```clarity
{
  skill-id: uint,
  freelancer: principal,
  skill-name: string-utf8 100,
  verified: bool,
  verifier: optional principal,
  verified-at: optional uint,
  created-at: uint
}
```

#### Constants

- `DEFAULT-TAX-RATE`: 1500 basis points (15%)
- `MAX-TAX-RATE`: 5000 basis points (50%)
- `BASIS-POINTS`: 10000 (for percentage calculations)

#### Error Codes

- `ERR-NOT-AUTHORIZED (u100)`: Unauthorized action
- `ERR-INVOICE-NOT-FOUND (u101)`: Invoice does not exist
- `ERR-INVOICE-ALREADY-PAID (u102)`: Invoice already marked as paid
- `ERR-INVOICE-ALREADY-EXISTS (u103)`: Invoice ID already exists
- `ERR-INVALID-AMOUNT (u104)`: Invalid amount specified
- `ERR-SKILL-NOT-FOUND (u105)`: Skill does not exist
- `ERR-SKILL-ALREADY-VERIFIED (u106)`: Skill already verified
- `ERR-INSUFFICIENT-PAYMENT (u107)`: Payment amount insufficient
- `ERR-TIMESHEET-NOT-FOUND (u108)`: Timesheet does not exist
- `ERR-INVALID-TAX-RATE (u109)`: Tax rate exceeds maximum
- `ERR-ALREADY-VERIFIED (u110)`: Item already verified

## Installation

### Prerequisites

- Node.js (v16 or higher)
- npm or yarn
- Clarinet CLI (for local development and testing)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd TalentBill
```

2. Install dependencies:
```bash
cd TalentBill_contract
npm install
```

3. Run tests:
```bash
npm test
```

4. Run tests with coverage:
```bash
npm run test:report
```

5. Watch mode for development:
```bash
npm run test:watch
```

## Usage Examples

### For Freelancers

#### 1. Add a Skill
```clarity
(contract-call? .TalentBill add-skill u"Clarity Smart Contract Development")
;; Returns: (ok u1) - skill ID
```

#### 2. Create a Timesheet
```clarity
(contract-call? .TalentBill create-timesheet
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; client address
  u40                                            ;; hours worked
  u100000000                                     ;; hourly rate in micro-STX
  u"Smart contract development for Q1 project")
;; Returns: (ok u1) - timesheet ID
```

#### 3. Create an Invoice
```clarity
(contract-call? .TalentBill create-invoice
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; client address
  u4000000000                                    ;; total amount in micro-STX
  u"Invoice for smart contract development"
  (some u1))                                     ;; linked timesheet ID
;; Returns: (ok u1) - invoice ID
```

#### 4. Check Your Invoices
```clarity
(contract-call? .TalentBill get-freelancer-invoices tx-sender)
;; Returns: (some { invoice-ids: (list u1 u2 u3) })
```

### For Clients

#### 1. Verify a Timesheet
```clarity
(contract-call? .TalentBill verify-timesheet u1)
;; Returns: (ok true)
```

#### 2. Pay an Invoice
```clarity
(contract-call? .TalentBill pay-invoice u1)
;; Automatically transfers net amount to freelancer and tax to contract
;; Returns: (ok true)
```

#### 3. View Invoice Details
```clarity
(contract-call? .TalentBill get-invoice u1)
;; Returns full invoice details including amounts and status
```

### For Verifiers

#### Verify a Freelancer's Skill
```clarity
(contract-call? .TalentBill verify-skill u1)
;; Returns: (ok true)
```

### For Contract Owner

#### 1. Set Custom Tax Rate for Freelancer
```clarity
(contract-call? .TalentBill set-freelancer-tax-rate
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
  u1000)  ;; 10% tax rate
;; Returns: (ok true)
```

#### 2. Update Platform Tax Rate
```clarity
(contract-call? .TalentBill set-platform-tax-rate u2000)  ;; 20%
;; Returns: (ok true)
```

#### 3. Withdraw Collected Taxes
```clarity
(contract-call? .TalentBill withdraw-taxes
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; recipient
  u1000000000)                                  ;; amount in micro-STX
;; Returns: (ok true)
```

## Contract Functions Documentation

### Public Functions

#### Skill Management

**add-skill**
```clarity
(define-public (add-skill (skill-name (string-utf8 100))))
```
Allows freelancers to add a skill to their profile for verification.
- Parameters: skill name (max 100 characters)
- Returns: skill ID
- Access: Any user

**verify-skill**
```clarity
(define-public (verify-skill (skill-id uint)))
```
Verifies a freelancer's skill and records the verifier.
- Parameters: skill ID
- Returns: success boolean
- Access: Any user (becomes the verifier)

#### Timesheet Management

**create-timesheet**
```clarity
(define-public (create-timesheet
  (client principal)
  (hours-worked uint)
  (hourly-rate uint)
  (description (string-utf8 500))))
```
Creates a timesheet entry for work performed.
- Parameters: client address, hours worked, hourly rate, description
- Returns: timesheet ID
- Access: Any user (becomes the freelancer)

**verify-timesheet**
```clarity
(define-public (verify-timesheet (timesheet-id uint)))
```
Verifies a timesheet entry.
- Parameters: timesheet ID
- Returns: success boolean
- Access: Client specified in the timesheet

#### Invoice Management

**create-invoice**
```clarity
(define-public (create-invoice
  (client principal)
  (amount uint)
  (description (string-utf8 500))
  (timesheet-id (optional uint))))
```
Creates an invoice with automatic tax calculation.
- Parameters: client address, amount, description, optional timesheet ID
- Returns: invoice ID
- Access: Any user (becomes the freelancer)
- Note: If timesheet ID provided, it must be verified

**pay-invoice**
```clarity
(define-public (pay-invoice (invoice-id uint)))
```
Pays an invoice with automatic tax withholding.
- Parameters: invoice ID
- Returns: success boolean
- Access: Client specified in the invoice
- Note: Transfers net amount to freelancer and tax to contract

#### Tax Management

**set-freelancer-tax-rate**
```clarity
(define-public (set-freelancer-tax-rate
  (freelancer principal)
  (tax-rate uint)))
```
Sets a custom tax rate for a specific freelancer.
- Parameters: freelancer address, tax rate in basis points
- Returns: success boolean
- Access: Contract owner only

**set-platform-tax-rate**
```clarity
(define-public (set-platform-tax-rate (tax-rate uint)))
```
Updates the platform-wide default tax rate.
- Parameters: tax rate in basis points
- Returns: success boolean
- Access: Contract owner only

**withdraw-taxes**
```clarity
(define-public (withdraw-taxes (recipient principal) (amount uint)))
```
Withdraws collected taxes from the contract.
- Parameters: recipient address, amount
- Returns: success boolean
- Access: Contract owner only

### Read-Only Functions

**get-invoice**
```clarity
(define-read-only (get-invoice (invoice-id uint)))
```
Returns complete invoice details.

**get-timesheet**
```clarity
(define-read-only (get-timesheet (timesheet-id uint)))
```
Returns complete timesheet details.

**get-skill**
```clarity
(define-read-only (get-skill (skill-id uint)))
```
Returns complete skill details.

**get-freelancer-skills**
```clarity
(define-read-only (get-freelancer-skills (freelancer principal)))
```
Returns list of skill IDs for a freelancer.

**get-freelancer-invoices**
```clarity
(define-read-only (get-freelancer-invoices (freelancer principal)))
```
Returns list of invoice IDs for a freelancer.

**get-client-invoices**
```clarity
(define-read-only (get-client-invoices (client principal)))
```
Returns list of invoice IDs for a client.

**get-tax-rate**
```clarity
(define-read-only (get-tax-rate (freelancer principal)))
```
Returns applicable tax rate for a freelancer (custom or platform default).

**get-platform-tax-rate**
```clarity
(define-read-only (get-platform-tax-rate))
```
Returns current platform-wide tax rate.

**get-total-taxes-collected**
```clarity
(define-read-only (get-total-taxes-collected))
```
Returns total amount of taxes collected by the contract.

**calculate-invoice-amount**
```clarity
(define-read-only (calculate-invoice-amount (timesheet-id uint)))
```
Calculates invoice amounts from a timesheet including tax withholding.

**get-invoice-nonce**
```clarity
(define-read-only (get-invoice-nonce))
```
Returns current invoice counter.

**get-timesheet-nonce**
```clarity
(define-read-only (get-timesheet-nonce))
```
Returns current timesheet counter.

**get-skill-nonce**
```clarity
(define-read-only (get-skill-nonce))
```
Returns current skill counter.

## Deployment Guide

### Local Deployment (Testnet)

1. Install Clarinet:
```bash
curl -L https://github.com/hirosystems/clarinet/releases/download/latest/clarinet-linux-x64.tar.gz | tar xz
```

2. Check contract syntax:
```bash
clarinet check
```

3. Deploy to testnet:
```bash
clarinet deployments apply -p testnet
```

### Mainnet Deployment

1. Configure deployment settings in `Clarinet.toml`

2. Verify contract thoroughly:
```bash
npm run test:report
```

3. Deploy to mainnet:
```bash
clarinet deployments apply -p mainnet
```

4. Verify deployment on Stacks Explorer

### Post-Deployment Configuration

1. Set appropriate platform tax rate:
```clarity
(contract-call? .TalentBill set-platform-tax-rate u1500)
```

2. Configure freelancer-specific tax rates as needed

3. Establish governance procedures for tax withdrawal

## Security Notes

### Access Control
- Contract owner is set at deployment and cannot be changed
- Only contract owner can modify tax rates and withdraw taxes
- Freelancers can only create invoices for themselves
- Clients must verify their own timesheets
- Clients must pay their own invoices

### Financial Security
- All payments are atomic (succeed or fail completely)
- Tax amounts are automatically calculated and cannot be manipulated
- Tax funds are held securely in the contract until withdrawn by owner
- Maximum tax rate cap prevents excessive withholding

### Data Validation
- All amounts must be greater than zero
- Tax rates are validated against maximum allowed rate
- Invoices can only be paid once
- Timesheets must be verified before creating linked invoices
- Skills can only be verified once

### Best Practices

1. **Timesheet Verification**: Always verify timesheets before creating invoices linked to them

2. **Invoice Review**: Clients should review invoice details carefully before payment

3. **Tax Compliance**: Contract owner should establish proper procedures for tax withdrawal and remittance to authorities

4. **Skill Verification**: Use trusted verifiers for skill verification to maintain platform credibility

5. **Amount Handling**: All amounts are in micro-STX (1 STX = 1,000,000 micro-STX)

6. **Rate Limits**: Freelancers can have up to 50 skills and 100 invoices; plan accordingly

### Known Limitations

- Maximum 50 skills per freelancer
- Maximum 100 invoices per freelancer/client relationship
- Skill descriptions limited to 100 characters
- Invoice/timesheet descriptions limited to 500 characters
- Tax rates can only be set by contract owner
- No dispute resolution mechanism (consider implementing in future versions)

### Audit Recommendations

Before mainnet deployment:
- Conduct professional security audit
- Test all edge cases thoroughly
- Verify tax calculation accuracy
- Test payment flows with various amounts
- Review access control mechanisms
- Validate error handling

## License

ISC

## Contributing

Contributions are welcome! Please ensure all tests pass before submitting pull requests.

## Support

For issues and questions, please open an issue in the repository.

## Acknowledgments

Built with the Stacks blockchain and Clarity smart contract language.
