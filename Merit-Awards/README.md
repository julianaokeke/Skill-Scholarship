# Skill-Based Scholarship System Smart Contract

## Overview

The Skill-Based Scholarship System is a smart contract built for the Stacks blockchain that manages scholarship programs based on verified skills and achievements. The system allows administrators to create scholarship programs, verify user skills, and distribute awards in a transparent and decentralized manner.

## Features

- **Scholarship Program Management**: Create and manage multiple scholarship programs with customizable criteria
- **Skill Verification System**: Define skills and authorize verifiers to maintain quality standards
- **Application Process**: Users can apply for scholarships by submitting verified skills and evidence
- **Award Distribution**: Automated award distribution with tracking and payment verification
- **Access Control**: Multi-level authorization system for different user roles

## Contract Architecture

### Data Structures

#### Scholarships
- Unique scholarship ID with title and description
- Award amount and maximum recipients
- Application deadline and eligibility requirements
- Required skills list with minimum skill levels
- Active/inactive status tracking

#### Skills
- Skill definitions with verification criteria
- Active status and creator tracking
- Verification requirements documentation

#### User Skills
- Verified skill records with proficiency levels
- Verification timestamps and authorized verifier information
- Evidence hash for audit trail

#### Applications and Awards
- Application tracking with status management
- Award records with payment status
- Transaction reference storage

### Access Control

1. **Contract Owner**: Full administrative privileges
2. **Scholarship Creators**: Can create and manage their scholarship programs
3. **Authorized Verifiers**: Can verify specific skills for users
4. **Regular Users**: Can apply for scholarships and get skills verified

## Core Functions

### Administrative Functions

#### `create-scholarship`
Creates a new scholarship program with specified criteria.

**Parameters:**
- `title`: Scholarship program title (max 100 characters)
- `description`: Detailed description (max 500 characters)
- `award-amount`: Scholarship award amount
- `max-recipients`: Maximum number of recipients
- `deadline`: Application deadline (block height)
- `required-skills`: List of required skill IDs
- `minimum-skill-level`: Minimum proficiency level required

**Returns:** Scholarship ID on success

#### `create-skill`
Defines a new skill that can be verified and used in scholarship requirements.

**Parameters:**
- `name`: Skill name (max 50 characters)
- `description`: Skill description (max 200 characters)
- `verification-criteria`: Criteria for skill verification (max 300 characters)

**Returns:** Skill ID on success

#### `authorize-verifier`
Authorizes a principal to verify a specific skill (Owner only).

**Parameters:**
- `verifier`: Principal to authorize
- `skill-id`: Skill ID the verifier can verify

### User Functions

#### `apply-for-scholarship`
Submit an application for a scholarship program.

**Parameters:**
- `scholarship-id`: Target scholarship ID
- `skills-submitted`: List of skill IDs being submitted
- `evidence-hashes`: List of evidence hashes for verification

**Prerequisites:**
- Scholarship must be active and within deadline
- User must not have already applied
- User must meet minimum skill requirements

#### `verify-user-skill`
Verify a user's skill proficiency (Authorized verifiers only).

**Parameters:**
- `user`: Principal whose skill is being verified
- `skill-id`: Skill being verified
- `level`: Proficiency level (1-10 scale)
- `evidence-hash`: Hash of supporting evidence

### Award Management

#### `award-scholarship`
Award scholarship to a qualified applicant (Creator/Owner only).

**Parameters:**
- `user`: Recipient principal
- `scholarship-id`: Scholarship being awarded

**Prerequisites:**
- Valid application exists
- Scholarship has available spots
- User meets all requirements

#### `mark-payment-completed`
Mark scholarship payment as completed with transaction reference.

**Parameters:**
- `user`: Payment recipient
- `scholarship-id`: Related scholarship
- `payment-tx`: Transaction hash reference

## Read-Only Functions

### Data Retrieval

- `get-scholarship(scholarship-id)`: Retrieve scholarship details
- `get-skill(skill-id)`: Retrieve skill definition
- `get-user-skill(user, skill-id)`: Get user's verified skill information
- `get-application(user, scholarship-id)`: Retrieve application details
- `get-award(user, scholarship-id)`: Get award information

### Validation and Status

- `check-scholarship-eligibility(user, scholarship-id)`: Check if user meets requirements
- `is-authorized-verifier(verifier, skill-id)`: Check verifier authorization status
- `get-next-scholarship-id()`: Get next available scholarship ID
- `get-next-skill-id()`: Get next available skill ID

## Error Codes

| Code | Description |
|------|-------------|
| 100 | Unauthorized access |
| 101 | Scholarship not found |
| 102 | Skill not found |
| 103 | Insufficient funds |
| 104 | Already applied |
| 105 | Application not found |
| 106 | Invalid parameters |
| 107 | Scholarship inactive |
| 108 | Already awarded |
| 109 | Skill not verified |
| 110 | Deadline passed |
| 111 | Minimum requirements not met |
| 112 | Verifier not authorized |

## Usage Examples

### Creating a Scholarship Program

```clarity
(contract-call? .scholarship-system create-scholarship
    "Computer Science Excellence Award"
    "Annual scholarship for outstanding computer science students"
    u10000  ;; Award amount
    u5      ;; Max recipients
    u1000   ;; Deadline (block height)
    (list u1 u2 u3)  ;; Required skills
    u7      ;; Minimum skill level
)
```

### Verifying a User Skill

```clarity
(contract-call? .scholarship-system verify-user-skill
    'ST1HTBVD3JG9C05J7HBJTHGR0GGW7KXW28M5JS8QE
    u1      ;; Skill ID
    u8      ;; Proficiency level
    "abc123...def"  ;; Evidence hash
)
```

### Applying for Scholarship

```clarity
(contract-call? .scholarship-system apply-for-scholarship
    u1      ;; Scholarship ID
    (list u1 u2)  ;; Skills being submitted
    (list "hash1" "hash2")  ;; Evidence hashes
)
```

## Security Considerations

1. **Access Control**: Multi-layered permission system prevents unauthorized actions
2. **Verification System**: Only authorized verifiers can validate skills
3. **Evidence Tracking**: All verifications include evidence hashes for audit trails
4. **Double-spending Prevention**: Awards can only be granted once per user per scholarship
5. **Deadline Enforcement**: Applications automatically rejected after deadline

## Deployment Requirements

- Stacks blockchain environment
- Clarity smart contract runtime
- Sufficient STX for contract deployment