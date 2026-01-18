# DevScore

Developer reputation oracle for smart contract creators on the Stacks blockchain. DevScore tracks deployment history, security audits passed, and bug bounty responses with multi-layer verification.

## Overview

DevScore provides a decentralized reputation system for smart contract developers. It creates a transparent, verifiable record of a developer's contributions to the ecosystem, including their contract deployments, security audit results, and responsiveness to bug bounty reports.

## Features

### Developer Registration and Profile Management
- Self-registration for developers to join the reputation system
- Comprehensive profile tracking including deployment counts, audit history, and bounty responses
- Account activation/deactivation controls

### Deployment Tracking
- Record and track smart contract deployments
- Deployment verification by authorized verifiers
- Historical deployment records linked to developer profiles

### Security Audit Integration
- Record security audit results (passed/failed)
- Store audit report hashes on-chain for verification
- Automatic reputation score updates based on audit outcomes

### Bug Bounty Response Tracking
- Full lifecycle tracking: reported -> acknowledged -> fixed -> rewarded
- Response time measurement
- Severity tracking for bug reports
- Reward amount recording

### Reputation Scoring System
- Weighted scoring algorithm:
  - Contract Deployment: +10 points
  - Audit Passed: +50 points
  - Bounty Fixed: +30 points
  - Bounty Rewarded Bonus: +20 points
- Trust level tiers based on reputation score:
  - NEWCOMER: 0-49 points
  - VERIFIED: 50-149 points
  - TRUSTED: 150-299 points
  - EXPERT: 300-499 points
  - ELITE: 500+ points

### Verifier System
- Authorized verifiers (auditors, bounty platforms) managed by contract owner
- Verifier activity tracking
- Verifier activation/deactivation controls

## Technical Specifications

| Property | Value |
|----------|-------|
| Blockchain | Stacks |
| Language | Clarity 3 |
| Contract Name | DevScore |
| Version | 1.0.0 |
| Epoch | Latest |

### Data Structures

**Developer Profile:**
- Registration timestamp
- Total deployments count
- Audits passed/failed counts
- Bounties fixed/rewarded counts
- Reputation score
- Active status

**Verifier Profile:**
- Name (up to 64 characters)
- Verifier type (up to 32 characters)
- Registration timestamp
- Total verifications count
- Active status

**Deployment Record:**
- Developer principal
- Contract name (up to 128 characters)
- Deployment timestamp
- Verification status and verifier

**Audit Record:**
- Developer and deployment references
- Auditor principal
- Audit date and status
- Report hash (32 bytes)

**Bounty Record:**
- Developer and deployment references
- Reporter principal
- Severity level
- Status lifecycle
- Response time and reward amount

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd DevScore
```

2. Install dependencies and verify the contract:
```bash
cd DevScore_contract
clarinet check
```

3. Run tests:
```bash
clarinet test
```

## Usage Examples

### Register as a Developer
```clarity
(contract-call? .DevScore register-developer)
```

### Record a Contract Deployment
```clarity
(contract-call? .DevScore record-deployment "my-token-contract")
```

### Check Developer Reputation
```clarity
(contract-call? .DevScore get-reputation-score 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Get Developer Trust Level
```clarity
(contract-call? .DevScore get-trust-level 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Get Comprehensive Developer Stats
```clarity
(contract-call? .DevScore get-developer-stats 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Add a Verifier (Contract Owner Only)
```clarity
(contract-call? .DevScore add-verifier 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG "Security Firm" "auditor")
```

### Record a Security Audit (Verifier Only)
```clarity
(contract-call? .DevScore record-audit u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u1 0x0102030405060708091011121314151617181920212223242526272829303132)
```

### Bug Bounty Workflow

1. Report a bug:
```clarity
(contract-call? .DevScore record-bounty-report u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u3)
```

2. Developer acknowledges:
```clarity
(contract-call? .DevScore acknowledge-bounty u1)
```

3. Developer marks as fixed:
```clarity
(contract-call? .DevScore mark-bounty-fixed u1)
```

4. Verifier confirms and rewards:
```clarity
(contract-call? .DevScore verify-and-reward-bounty u1 u1000000)
```

## Contract Functions Documentation

### Public Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `register-developer` | None | Register the caller as a new developer |
| `add-verifier` | `verifier: principal, name: string-ascii, verifier-type: string-ascii` | Add an authorized verifier (owner only) |
| `remove-verifier` | `verifier: principal` | Deactivate a verifier (owner only) |
| `record-deployment` | `contract-name: string-ascii` | Record a new contract deployment |
| `verify-deployment` | `deployment-id: uint` | Verify a deployment (verifier only) |
| `record-audit` | `deployment-id: uint, developer: principal, status: uint, report-hash: buff` | Record an audit result (verifier only) |
| `record-bounty-report` | `deployment-id: uint, developer: principal, severity: uint` | Report a bug for bounty |
| `acknowledge-bounty` | `bounty-id: uint` | Acknowledge a bounty report (developer only) |
| `mark-bounty-fixed` | `bounty-id: uint` | Mark bounty as fixed (developer only) |
| `verify-and-reward-bounty` | `bounty-id: uint, reward-amount: uint` | Verify fix and record reward (verifier only) |
| `deactivate-developer` | `developer: principal` | Deactivate developer account |
| `reactivate-developer` | `developer: principal` | Reactivate developer account (owner only) |

### Read-Only Functions

| Function | Parameters | Returns |
|----------|------------|---------|
| `get-developer` | `developer: principal` | Developer profile or none |
| `get-reputation-score` | `developer: principal` | Reputation score (uint) |
| `get-verifier` | `verifier: principal` | Verifier profile or none |
| `get-deployment` | `deployment-id: uint` | Deployment details or none |
| `get-developer-deployment` | `developer: principal, index: uint` | Deployment at index or none |
| `get-audit` | `audit-id: uint` | Audit details or none |
| `get-bounty` | `bounty-id: uint` | Bounty details or none |
| `get-developer-count` | None | Total registered developers |
| `get-deployment-count` | None | Total recorded deployments |
| `get-audit-count` | None | Total recorded audits |
| `get-bounty-count` | None | Total bounty reports |
| `is-developer` | `address: principal` | Boolean check |
| `is-active-verifier` | `address: principal` | Boolean check |
| `get-trust-level` | `developer: principal` | Trust tier string |
| `get-developer-stats` | `developer: principal` | Comprehensive stats object |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-DEVELOPER-NOT-FOUND | Developer principal not registered |
| u102 | ERR-DEVELOPER-EXISTS | Developer already registered |
| u103 | ERR-INVALID-SCORE | Invalid score value |
| u104 | ERR-VERIFIER-NOT-FOUND | Verifier principal not found |
| u105 | ERR-VERIFIER-EXISTS | Verifier already registered |
| u106 | ERR-ALREADY-VERIFIED | Item already verified |
| u107 | ERR-INVALID-AUDIT-STATUS | Invalid audit status value |
| u108 | ERR-DEPLOYMENT-NOT-FOUND | Deployment ID not found |
| u109 | ERR-AUDIT-NOT-FOUND | Audit ID not found |
| u110 | ERR-BOUNTY-NOT-FOUND | Bounty ID not found |

### Status Constants

**Audit Status:**
- `AUDIT-STATUS-PENDING (u0)`: Audit pending
- `AUDIT-STATUS-PASSED (u1)`: Audit passed
- `AUDIT-STATUS-FAILED (u2)`: Audit failed

**Bounty Status:**
- `BOUNTY-STATUS-REPORTED (u0)`: Bug reported
- `BOUNTY-STATUS-ACKNOWLEDGED (u1)`: Developer acknowledged
- `BOUNTY-STATUS-FIXED (u2)`: Bug fixed
- `BOUNTY-STATUS-REWARDED (u3)`: Bounty rewarded

## Deployment Guide

### Local Development

1. Start Clarinet console:
```bash
cd DevScore_contract
clarinet console
```

2. Test contract interactions in the REPL environment.

### Testnet Deployment

1. Configure your deployment settings in `Clarinet.toml` if needed.

2. Generate deployment plan:
```bash
clarinet deployments generate --testnet
```

3. Apply the deployment:
```bash
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Ensure thorough testing on testnet first.

2. Generate mainnet deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Review the deployment plan carefully.

4. Apply the deployment:
```bash
clarinet deployments apply --mainnet
```

## Security Notes

### Access Control
- Contract owner has exclusive rights to manage verifiers
- Only registered developers can record deployments
- Only authorized active verifiers can perform verification actions
- Developers can only manage their own bounty responses

### Data Integrity
- Audit report hashes are stored on-chain for tamper-proof verification
- Deployment verification is immutable once completed
- Bounty status follows a strict lifecycle progression

### Trust Model
- The system relies on trusted verifiers appointed by the contract owner
- Reputation scores are calculated deterministically based on on-chain actions
- All reputation-affecting actions require proper authorization

### Recommendations
- Carefully vet verifiers before adding them to the system
- Monitor verifier activity through the `total-verifications` counter
- Consider implementing multi-sig for contract ownership in production
- Regularly audit the list of active verifiers
- Back up all deployment keys securely

## License

This project is open source. See the LICENSE file for details.
