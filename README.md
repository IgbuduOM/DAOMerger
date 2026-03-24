# DAOMerger Smart Contract

## Overview

**DAOMerger** is a decentralized smart contract built on the Stacks blockchain using the Clarity language. It enables the creation, management, and controlled consolidation of DAO (Decentralized Autonomous Organization) entities.

The protocol provides a structured framework for:

* Registering DAO entities
* Assigning governance power
* Proposing mergers
* Locking economic commitments (pledges)
* Managing governance transitions
* Handling merger lifecycle events

---

## Key Features

### 1. DAO Entity Registry

Each DAO is registered with:

* A governing principal (owner)
* Metadata (name, charter, governance hash)
* Governance parameters (threshold, consolidation window)
* Merger eligibility status

---

### 2. Governance Allocation

DAO governors can assign governance power (in basis points) to delegates.

* Maximum allocation per delegate: **10,000 BPS (100%)**
* Only the governing principal can assign allocations

---

### 3. Merger Proposal System

Any user can initiate a merger proposal for an eligible DAO by:

* Locking a pledge (STX)
* Selecting a merger classification
* Triggering a time-bound ratification window

---

### 4. Economic Commitment (Pledge Model)

* Proposals require staking STX equal to the DAO’s `merger-threshold`
* Funds are transferred to the DAO governor
* Can be reclaimed after expiration if unused

---

### 5. Lifecycle Controls

The contract includes:

* Proposal cancellation (before ratification)
* Pledge reclaiming (after expiration)
* Governance transfer
* Charter amendment
* Eligibility toggling

---

## Data Structures

### `dao-registry`

Stores DAO metadata.

| Field                     | Type      | Description                    |
| ------------------------- | --------- | ------------------------------ |
| governing-principal       | principal | DAO owner                      |
| entity-name               | string    | DAO name                       |
| entity-charter            | string    | DAO description                |
| governance-hash           | buff      | Off-chain governance reference |
| formed-at-block           | uint      | Creation block                 |
| merger-threshold          | uint      | Required pledge                |
| consolidation-window-days | uint      | Duration for merger            |
| merger-eligible           | bool      | Eligibility flag               |

---

### `governance-allocations`

Tracks governance distribution.

| Field          | Type      |
| -------------- | --------- |
| entity-id      | uint      |
| delegate       | principal |
| governance-bps | uint      |

---

### `merger-proposals`

Tracks active merger proposals.

| Field              | Type      |
| ------------------ | --------- |
| entity-id          | uint      |
| initiator          | principal |
| ratification-block | uint      |
| merger-class       | string    |
| pledge-amount      | uint      |

---

## Read-Only Functions

### `read-entity`

Returns DAO details.

### `read-merger-proposal`

Returns a specific merger proposal.

### `read-governance-allocation`

Returns governance allocation for a delegate.

### `merger-window-open`

Checks if a proposal is still active.

### `registered-entities`

Returns total number of DAOs.

### `entity-id-valid`

Validates entity ID range.

---

## Public Functions

### 1. `register-dao-entity`

Registers a new DAO.

**Parameters:**

* name
* charter
* governance hash
* merger threshold
* consolidation window

**Returns:**

* entity ID

---

### 2. `assign-governance-allocation`

Assign governance power to a delegate.

**Restrictions:**

* Only DAO governor
* Max 10,000 BPS

---

### 3. `initiate-merger-proposal`

Creates a merger proposal.

**Behavior:**

* Locks STX pledge
* Starts ratification timer
* Stores proposal

---

### 4. `cancel-merger-proposal`

Cancels a proposal before ratification deadline.

---

### 5. `reclaim-pledge`

Reclaims pledged STX after proposal expires.

---

### 6. `set-merger-eligibility`

Toggles whether a DAO can participate in mergers.

---

### 7. `execute-governance-distribution`

Placeholder for post-merger governance distribution logic.

---

### 8. `amend-entity-charter`

Updates DAO metadata and governance parameters.

---

### 9. `cede-governing-rights`

Transfers DAO ownership to another principal.

---

## Error Codes

| Code | Meaning                  |
| ---- | ------------------------ |
| u1   | Governor only            |
| u2   | Entity exists            |
| u3   | Entity not found         |
| u4   | Invalid parameters       |
| u5   | Merger not allowed       |
| u6   | STX transfer failed      |
| u7   | Governance cap exceeded  |
| u8   | Threshold cannot be zero |
| u9   | Window cannot be zero    |
| u10  | Invalid entity ID        |
| u11  | Invalid delegate         |

---

## Security Considerations

### 1. Pledge Custody

Funds are transferred to the governor:

* Requires trust in DAO leadership
* Consider escrow or contract custody in future versions

---

### 2. Governance Distribution Integrity

* No enforcement of total BPS = 100%
* May lead to over-allocation

---

### 3. Proposal Overwrites

* Same initiator can overwrite existing proposals
* Could lead to unintended state changes

---

### 4. No Voting Mechanism

* Merger approval is not yet decentralized
* Currently lacks token-weighted voting

---

## Limitations

* No DAO-to-DAO merge execution logic
* No on-chain voting or consensus system
* No treasury management
* No proposal quorum validation

---

## Suggested Improvements

* Add voting system (token-weighted or quadratic)
* Enforce governance allocation totals
* Introduce escrow contract for pledge security
* Support multi-party DAO mergers
