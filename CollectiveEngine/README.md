# CollectiveEngine

A decentralized quadratic funding protocol on Stacks blockchain that empowers communities to democratically allocate resources to grassroots proposals.

## Overview

CollectiveEngine transforms how communities make funding decisions by implementing quadratic funding—a mathematically optimal system that amplifies diverse support over concentrated resources. This ensures that collective wisdom drives resource allocation rather than the preferences of wealthy participants.

## Core Features

### Allocation Cycles
- **Time-Bounded**: Clear start and end dates for decision-making
- **Steward-Managed**: Trusted facilitators oversee cycle operations
- **Boost Treasury**: Community-funded pool amplifies popular proposals
- **Democratic Process**: One allocation per supporter per proposal

### Proposal System
- **Open Submission**: Anyone can propose during active cycles
- **Community Support**: Gather allocations from supporters
- **Transparent Tracking**: All allocations publicly visible on-chain
- **Fair Distribution**: Quadratic boost rewards broad support

### Resource Allocation
- **Flexible Amounts**: Support proposals with any amount
- **One Vote Rule**: Single allocation per supporter per proposal
- **Instant Recording**: Immutable on-chain transaction history
- **Secure Custody**: Contract holds funds until cycle finalization

## Architecture

### Smart Contract Design

```
Allocation Cycles (Top Level)
    ↓
Proposals (Community Submissions)
    ↓
Allocations (Supporter Backing)
    ↓
Distribution (Quadratic Rewards)
```

### State Machine

```
Cycle: Initiated → Active → Finalized
Proposal: Submitted → Collecting → Distributed
Allocation: Committed → Locked → Released
```

## Function Reference

### Read-Only Functions

```clarity
(get-allocation-cycle (cycle-id uint))
;; Returns complete cycle information including treasury and stats

(get-proposal (cycle-id uint) (proposal-id uint))
;; Retrieves proposal details and allocation metrics

(get-allocation-ledger (cycle-id uint) (proposal-id uint) (supporter principal))
;; Checks allocation record for specific supporter

(get-cycle-tracker)
;; Returns total number of cycles created

(get-proposal-count (cycle-id uint))
;; Counts proposals submitted in a cycle

(compute-boost-reward (cycle-id uint) (proposal-id uint))
;; Calculates quadratic boost for a proposal
```

### Public Functions

```clarity
(initiate-cycle (name) (overview) (duration))
;; Creates new allocation cycle with specified parameters

(fund-treasury (cycle-id) (amount))
;; Adds STX to cycle's boost treasury

(submit-proposal (cycle-id) (name) (overview))
;; Proposes new idea for community consideration

(allocate-resources (cycle-id) (proposal-id) (amount))
;; Allocates STX to support a proposal

(finalize-cycle (cycle-id))
;; Closes cycle and enables distribution claims

(claim-distribution (cycle-id) (proposal-id))
;; Proposer collects allocations plus boost reward

(update-network-fee (new-fee))
;; Admin adjusts protocol fee (max 10%)
```

## Error Codes

| Code | Name | Meaning |
|------|------|---------|
| u100 | err-authority-required | Governance authority only |
| u101 | err-record-missing | Cycle or proposal not found |
| u102 | err-record-conflict | Resource already exists |
| u103 | err-value-rejected | Invalid amount specified |
| u104 | err-cycle-paused | Cycle not active |
| u105 | err-cycle-complete | Cycle deadline passed |
| u106 | err-allocation-exists | Already allocated to proposal |
| u107 | err-authorization-failed | Unauthorized operation |

## Security Model

### Anti-Manipulation Measures
- **Single Allocation Rule**: One supporter can allocate once per proposal
- **Sybil Resistance**: Creating multiple identities doesn't amplify boost
- **Time Locks**: Cycles operate within strict block height boundaries
- **Immutable Records**: All transactions permanently recorded on-chain

### Fund Protection
- **Contract Escrow**: All allocations held securely until finalization
- **Steward Authorization**: Only cycle steward can trigger finalization
- **Proposer Claims**: Only proposal creator can claim distributions
- **Fee Ceiling**: Network fee capped at 10% maximum

### Transparency
- Complete visibility into all allocations and calculations
- Deterministic boost reward computation
- Public verification of all transactions
- No hidden parameters or privileged data

## Use Cases

### Community Governance
- **Municipal Budgeting**: Democratic allocation of public funds
- **DAO Treasury Management**: Community-driven spending decisions
- **Grant Programs**: Fair distribution to community projects
- **Infrastructure Funding**: Prioritize improvements by consensus

### Social Impact
- **Nonprofit Grants**: Support charitable initiatives
- **Environmental Projects**: Fund sustainability efforts
- **Education Programs**: Allocate resources to learning initiatives
- **Health Initiatives**: Community-backed health improvements

### Creative Commons
- **Open Source Funding**: Support public software development
- **Content Creation**: Back writers, artists, and creators
- **Research Funding**: Democratic science and research backing
- **Documentation Projects**: Support knowledge creation

### Economic Development
- **Small Business Grants**: Help local entrepreneurs
- **Cooperative Formation**: Fund worker-owned ventures
- **Skills Training**: Support workforce development
- **Innovation Hubs**: Back community maker spaces

## Performance

### Gas Efficiency
- **Square Root Lookup**: O(1) calculation for common values
- **Optimized Storage**: Efficient map structures
- **Minimal Operations**: Strategic state updates
- **Early Exits**: Fast failure on invalid conditions

### Scalability
- Supports 1,000+ supporters per proposal
- Unlimited proposals per cycle
- Unlimited cycles per protocol
- Efficient queries at any scale

### Transaction Costs
| Operation | Approximate Gas |
|-----------|----------------|
| Initiate Cycle | 15,000 |
| Fund Treasury | 12,000 |
| Submit Proposal | 18,000 |
| Allocate Resources | 25,000 |
| Finalize Cycle | 10,000 |
| Claim Distribution | 20,000 |

## Governance

### Current Model
- Governance authority controls protocol parameters
- Cycle stewards manage their respective cycles
- Proposers control their proposals
- Community participates through allocations

### Future Evolution
- Transition to DAO governance
- Community voting on parameters
- Decentralized steward election
- Token-based governance rights
