# Gymio - Decentralized Fitness Program Marketplace

A Clarity smart contract built on the Stacks blockchain that enables fitness trainers to create, share, and monetize workout programs while providing users with a decentralized marketplace for discovering and enrolling in fitness programs.

## Overview

Gymio creates a trustless, decentralized platform where:
- **Trainers** can publish workout programs and earn revenue
- **Members** can discover, save, and enroll in fitness programs
- **Platform** takes a small marketplace fee (default 2.75%)
- All transactions and program data are stored immutably on-chain

## Features

### For Trainers
- Create and manage trainer profiles with credentials
- Launch multiple workout programs with custom pricing
- Track program performance (enrollments, revenue, saves)
- Receive payments directly in STX
- Offer both free and paid programs
- Get verified by platform administrators

### For Members
- Browse and enroll in workout programs
- Save programs for later reference
- Track program completions
- Direct STX payments to trainers
- Access content for enrolled or free programs

### Platform Features
- Automated marketplace fee collection
- Trainer verification system
- Comprehensive program statistics
- Immutable enrollment records
- Anti-fraud protections (no duplicate enrollments)

## Smart Contract Architecture

### Data Structures

#### Workout Programs
```clarity
{
  trainer: principal,
  program-title: (string-ascii 100),
  program-description: (string-ascii 500),
  content-link: (string-ascii 100),
  weeks-duration: uint,
  fitness-category: (string-ascii 50),
  enrollment-fee: uint,
  free-access: bool,
  created-block: uint,
  total-enrollments: uint,
  total-income: uint
}
```

#### Trainer Accounts
```clarity
{
  trainer-alias: (string-ascii 50),
  trainer-credentials: (string-ascii 200),
  programs-created: uint,
  total-earnings: uint,
  verified-trainer: bool
}
```

#### Program Statistics
```clarity
{
  saves: uint,
  completions: uint,
  feedback: uint
}
```

## Public Functions

### Trainer Functions

#### `create-trainer-account`
Create a new trainer profile.

**Parameters:**
- `trainer-alias` (string-ascii 50): Display name for the trainer
- `trainer-credentials` (string-ascii 200): Certifications, experience, bio

**Returns:** `(ok true)` or error

**Errors:**
- `ERR_ALREADY_EXISTS (u102)`: Trainer account already exists

**Example:**
```clarity
(contract-call? .fitnesshub create-trainer-account "FitPro Mike" "Certified Personal Trainer, 10 years experience")
```

---

#### `update-trainer-account`
Update existing trainer profile information.

**Parameters:**
- `trainer-alias` (string-ascii 50): New display name
- `trainer-credentials` (string-ascii 200): Updated credentials

**Returns:** `(ok true)` or error

---

#### `launch-program`
Create and publish a new workout program.

**Parameters:**
- `program-title` (string-ascii 100): Program name
- `program-description` (string-ascii 500): Detailed description
- `content-link` (string-ascii 100): URL to program content
- `weeks-duration` (uint): Length of program in weeks
- `fitness-category` (string-ascii 50): Category (e.g., "Strength", "Cardio")
- `enrollment-fee` (uint): Price in micro-STX (1 STX = 1,000,000 micro-STX)
- `free-access` (bool): Whether program is free

**Returns:** `(ok program-id)` - The new program's ID

**Errors:**
- `ERR_INVALID_DURATION (u105)`: Duration must be > 0
- `ERR_INVALID_PAYMENT (u103)`: Invalid fee amount

**Example:**
```clarity
(contract-call? .fitnesshub launch-program 
  "12-Week Muscle Builder"
  "Complete strength training program for intermediate lifters"
  "ipfs://QmXyz123..."
  u12
  "Strength Training"
  u5000000  ;; 5 STX
  false
)
```

---

### Member Functions

#### `enroll-in-program`
Purchase and enroll in a paid workout program.

**Parameters:**
- `program-id` (uint): ID of the program to enroll in

**Returns:** `(ok true)` or error

**Errors:**
- `ERR_PROGRAM_NOT_FOUND (u101)`: Program doesn't exist
- `ERR_INVALID_PAYMENT (u103)`: Program is free (use direct access)
- `ERR_PERMISSION_DENIED (u100)`: Cannot enroll in own program
- `ERR_ALREADY_EXISTS (u102)`: Already enrolled

**Payment Distribution:**
- 97.25% to trainer (default)
- 2.75% to platform (default)

**Example:**
```clarity
(contract-call? .fitnesshub enroll-in-program u1)
```

---

#### `save-program`
Bookmark a program for later reference.

**Parameters:**
- `program-id` (uint): ID of the program to save

**Returns:** `(ok true)` or error

**Example:**
```clarity
(contract-call? .fitnesshub save-program u1)
```

---

#### `unsave-program`
Remove a program from saved collection.

**Parameters:**
- `program-id` (uint): ID of the program to unsave

**Returns:** `(ok true)` or error

---

#### `complete-program`
Mark a program as completed (updates statistics).

**Parameters:**
- `program-id` (uint): ID of the completed program

**Returns:** `(ok true)` or error

---

### Administrator Functions

#### `set-marketplace-cut`
Adjust the platform's marketplace fee percentage.

**Parameters:**
- `new-cut` (uint): Fee in basis points (275 = 2.75%, max 1000 = 10%)

**Returns:** `(ok true)` or error

**Restrictions:** Only callable by contract deployer

---

#### `verify-trainer`
Grant verified status to a trainer account.

**Parameters:**
- `trainer` (principal): Address of trainer to verify

**Returns:** `(ok true)` or error

**Restrictions:** Only callable by contract deployer

---

## Read-Only Functions

### `get-program-details`
Retrieve complete program information.

**Parameters:**
- `program-id` (uint)

**Returns:** `(optional program-data)` or `none`

---

### `get-trainer-account`
Get trainer profile information.

**Parameters:**
- `trainer` (principal)

**Returns:** `(optional trainer-data)` or `none`

---

### `get-program-statistics`
Retrieve program engagement metrics.

**Parameters:**
- `program-id` (uint)

**Returns:** `(optional stats-data)` or `none`

---

### `is-enrolled`
Check if a member is enrolled in a program.

**Parameters:**
- `member` (principal)
- `program-id` (uint)

**Returns:** `true` or `false`

---

### `has-saved`
Check if a member has saved a program.

**Parameters:**
- `member` (principal)
- `program-id` (uint)

**Returns:** `true` or `false`

---

### `can-access-program`
Check if a member can access program content.

**Parameters:**
- `member` (principal)
- `program-id` (uint)

**Returns:** `true` if:
- Program is free, OR
- Member is the trainer, OR
- Member is enrolled

---

### `get-marketplace-cut`
Get current marketplace fee in basis points.

**Returns:** `uint` (e.g., 275 = 2.75%)

---

### `get-total-programs`
Get total number of programs created.

**Returns:** `uint`

---

### `get-next-program-id`
Get the next available program ID.

**Returns:** `uint`

---

## Error Codes

| Code | Name | Description |
|------|------|-------------|
| u100 | ERR_PERMISSION_DENIED | User lacks required permissions |
| u101 | ERR_PROGRAM_NOT_FOUND | Program or account doesn't exist |
| u102 | ERR_ALREADY_EXISTS | Duplicate entry (enrollment, save, or account) |
| u103 | ERR_INVALID_PAYMENT | Invalid payment amount or type |
| u104 | ERR_WALLET_INSUFFICIENT | Insufficient STX balance |
| u105 | ERR_INVALID_DURATION | Program duration must be > 0 |
| u106 | ERR_INVALID_TYPE | Invalid category or type |

## Usage Examples

### Complete Workflow Example

```clarity
;; 1. Trainer creates account
(contract-call? .fitnesshub create-trainer-account 
  "Sarah Fitness" 
  "NASM CPT, Yoga RYT-200")

;; 2. Trainer launches a program
(contract-call? .fitnesshub launch-program
  "Beginner Yoga Flow"
  "8-week program for yoga beginners focusing on flexibility and mindfulness"
  "ipfs://QmAbc456..."
  u8
  "Yoga"
  u3000000  ;; 3 STX
  false
)
;; Returns: (ok u1)

;; 3. Member saves program for later
(contract-call? .fitnesshub save-program u1)

;; 4. Member enrolls in program
(contract-call? .fitnesshub enroll-in-program u1)
;; Automatically transfers 2.9175 STX to trainer, 0.0825 STX to platform

;; 5. Check access
(contract-call? .fitnesshub can-access-program tx-sender u1)
;; Returns: true

;; 6. Member completes program
(contract-call? .fitnesshub complete-program u1)

;; 7. Check trainer earnings
(contract-call? .fitnesshub get-trainer-account 'ST1TRAINER...)
;; Returns trainer data including total-earnings
```

## Security Considerations

### Built-in Protections
- **No duplicate enrollments**: Prevents paying twice for same program
- **Trainer isolation**: Trainers cannot enroll in their own programs
- **Atomic payments**: STX transfers happen atomically with enrollment
- **Access control**: Only contract deployer can modify marketplace settings
- **Input validation**: Duration and payment amounts are validated

### Best Practices
- Always check `can-access-program` before displaying content
- Verify trainer credentials off-chain before verification
- Store actual program content off-chain (IPFS, decentralized storage)
- Use content-link as a pointer to off-chain resources

## Deployment

1. Deploy contract to Stacks blockchain (testnet or mainnet)
2. Contract deployer becomes `HUB_ADMINISTRATOR`
3. Initial marketplace cut is set to 275 basis points (2.75%)
4. Program IDs start at 1

## Integration Guide

### Frontend Integration
```javascript
// Using @stacks/transactions

// Enroll in program
const txOptions = {
  contractAddress: 'SP2...',
  contractName: 'fitnesshub',
  functionName: 'enroll-in-program',
  functionArgs: [uintCV(1)],
  network: new StacksTestnet(),
  postConditions: [
    makeStandardSTXPostCondition(
      userAddress,
      FungibleConditionCode.Equal,
      5000000n
    )
  ]
};

await openContractCall(txOptions);
```

### Reading Program Data
```javascript
const programData = await callReadOnlyFunction({
  contractAddress: 'SP2...',
  contractName: 'fitnesshub',
  functionName: 'get-program-details',
  functionArgs: [uintCV(1)],
  network: new StacksTestnet(),
  senderAddress: userAddress,
});
```

## Roadmap & Future Enhancements

- **Reviews/Ratings**: Add program review system
- **Refunds**: Implement refund mechanism for unsatisfied users
- **Tiered pricing**: Support for subscription models
- **NFT Certificates**: Issue completion certificates as NFTs
- **Revenue sharing**: Allow collaborative programs with split revenue
- **Program updates**: Enable trainers to update content over time