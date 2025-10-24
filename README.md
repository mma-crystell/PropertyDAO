# PropertyDAO

A decentralized governance protocol for homeowner associations built on the Stacks blockchain using Clarity smart contracts. PropertyDAO enables homeowners to democratically propose, vote on, and execute association rules and decisions in a transparent, immutable manner.

## Overview

PropertyDAO transforms traditional homeowner association governance by leveraging blockchain technology to create a transparent, auditable, and democratic decision-making process. Members can register, create proposals, vote on association rules, and automatically execute passed proposals based on predefined quorum requirements.

## Features

- **Member Registration**: Homeowners can register as active members of the association
- **Proposal Creation**: Active members can create proposals with customizable voting periods
- **Democratic Voting**: One member, one vote system with support for both "for" and "against" votes
- **Automatic Execution**: Proposals that meet quorum and pass voting thresholds are automatically executable
- **Quorum Requirements**: 50% quorum ensures legitimate participation before proposals can pass
- **Flexible Voting Periods**: Configurable voting periods between 1 and 30 days
- **Membership Management**: Members can deactivate their own membership
- **Transparent Tracking**: All proposals, votes, and membership data stored on-chain
- **Vote Verification**: Built-in checks to prevent double voting and ensure voting integrity

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks Blockchain
- **Language**: Clarity 3
- **Contract Version**: 1.0.0

### Governance Parameters

| Parameter | Value | Description |
|-----------|-------|-------------|
| Minimum Voting Period | 144 blocks | Approximately 1 day |
| Maximum Voting Period | 4320 blocks | Approximately 30 days |
| Quorum Percentage | 50% | Required participation for proposal execution |
| Vote Weight | Equal | One vote per active member |

### Data Structures

**Members Map**
```clarity
{
  joined-at: uint,
  active: bool
}
```

**Proposals Map**
```clarity
{
  proposer: principal,
  title: (string-ascii 100),
  description: (string-ascii 500),
  created-at: uint,
  voting-end: uint,
  votes-for: uint,
  votes-against: uint,
  executed: bool,
  passed: bool
}
```

**Votes Map**
```clarity
{
  vote: bool,
  voted-at: uint
}
```

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v2.0.0 or higher
- [Node.js](https://nodejs.org/) v18.0.0 or higher
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/yourusername/PropertyDAO.git
cd PropertyDAO
```

2. Navigate to the contract directory:
```bash
cd PropertyDAO_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the contract:
```bash
clarinet check
```

5. Run tests:
```bash
npm test
```

## Usage Examples

### Register as a Member

```clarity
;; Register the transaction sender as a member
(contract-call? .PropertyDAO register-member)
```

### Create a Proposal

```clarity
;; Create a proposal with a 7-day voting period (~1008 blocks)
(contract-call? .PropertyDAO create-proposal
  "Implement Community Garden"
  "Proposal to allocate budget and space for a community garden in the common area"
  u1008)
```

### Vote on a Proposal

```clarity
;; Vote FOR a proposal
(contract-call? .PropertyDAO vote-on-proposal u1 true)

;; Vote AGAINST a proposal
(contract-call? .PropertyDAO vote-on-proposal u1 false)
```

### Execute a Passed Proposal

```clarity
;; Execute proposal after voting period ends and requirements are met
(contract-call? .PropertyDAO execute-proposal u1)
```

### Query Member Status

```clarity
;; Check if an address is an active member
(contract-call? .PropertyDAO is-member 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)

;; Get member details
(contract-call? .PropertyDAO get-member 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Check Proposal Status

```clarity
;; Get proposal details
(contract-call? .PropertyDAO get-proposal u1)

;; Check if voting is still open
(contract-call? .PropertyDAO is-voting-open u1)

;; Check comprehensive proposal status
(contract-call? .PropertyDAO check-proposal-status u1)
```

## Contract Functions

### Public Functions

#### `register-member`
Registers the caller as a member of the homeowner association.

**Parameters**: None

**Returns**: `(response bool uint)`

**Errors**:
- `err-already-member (u102)`: Address is already registered

---

#### `deactivate-membership`
Deactivates the caller's membership in the association.

**Parameters**: None

**Returns**: `(response bool uint)`

**Errors**:
- `err-not-member (u101)`: Caller is not a registered member

---

#### `create-proposal`
Creates a new proposal for association members to vote on.

**Parameters**:
- `title` (string-ascii 100): Proposal title
- `description` (string-ascii 500): Detailed proposal description
- `voting-period` (uint): Duration of voting in blocks (144-4320)

**Returns**: `(response uint uint)` - Returns the proposal ID

**Errors**:
- `err-not-member (u101)`: Caller is not an active member
- `err-invalid-voting-period (u108)`: Voting period outside allowed range

---

#### `vote-on-proposal`
Cast a vote on an active proposal.

**Parameters**:
- `proposal-id` (uint): ID of the proposal to vote on
- `vote-for` (bool): true for "yes", false for "no"

**Returns**: `(response bool uint)`

**Errors**:
- `err-not-member (u101)`: Caller is not an active member
- `err-proposal-not-found (u103)`: Proposal ID does not exist
- `err-already-voted (u104)`: Caller has already voted on this proposal
- `err-voting-closed (u105)`: Voting period has ended

---

#### `execute-proposal`
Executes a proposal that has passed voting requirements.

**Parameters**:
- `proposal-id` (uint): ID of the proposal to execute

**Returns**: `(response bool uint)`

**Errors**:
- `err-proposal-not-found (u103)`: Proposal ID does not exist
- `err-voting-closed (u105)`: Voting period has not ended yet
- `err-already-executed (u107)`: Proposal has already been executed
- `err-proposal-not-passed (u106)`: Proposal did not meet quorum or majority requirements

**Requirements**:
- Voting period must be complete
- Quorum of 50% must be met
- More "for" votes than "against" votes

---

### Read-Only Functions

#### `get-member`
Retrieves member information for a given principal.

**Parameters**:
- `member` (principal): Address to query

**Returns**: `(optional {joined-at: uint, active: bool})`

---

#### `is-member`
Checks if an address is an active member.

**Parameters**:
- `address` (principal): Address to check

**Returns**: `bool`

---

#### `get-proposal`
Retrieves full proposal details.

**Parameters**:
- `proposal-id` (uint): Proposal ID to query

**Returns**: `(optional {proposer, title, description, ...})`

---

#### `get-vote`
Retrieves vote details for a specific member and proposal.

**Parameters**:
- `proposal-id` (uint): Proposal ID
- `voter` (principal): Voter address

**Returns**: `(optional {vote: bool, voted-at: uint})`

---

#### `is-voting-open`
Checks if voting is still open for a proposal.

**Parameters**:
- `proposal-id` (uint): Proposal ID

**Returns**: `bool`

---

#### `get-proposal-count`
Returns the total number of proposals created.

**Parameters**: None

**Returns**: `(response uint uint)`

---

#### `get-member-count`
Returns the total number of active members.

**Parameters**: None

**Returns**: `(response uint uint)`

---

#### `check-proposal-status`
Provides comprehensive status information for a proposal.

**Parameters**:
- `proposal-id` (uint): Proposal ID

**Returns**:
```clarity
(response {
  quorum-met: bool,
  vote-passed: bool,
  would-pass: bool,
  votes-for: uint,
  votes-against: uint,
  total-votes: uint,
  voting-ended: bool
} uint)
```

## Deployment Guide

### Local Deployment (Clarinet)

1. Start the Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .PropertyDAO register-member)
```

### Testnet Deployment

1. Configure your testnet settings in `Clarinet.toml`

2. Generate a deployment plan:
```bash
clarinet deployment generate --testnet
```

3. Deploy to testnet:
```bash
clarinet deployment apply --testnet
```

### Mainnet Deployment

1. Ensure thorough testing on testnet

2. Generate mainnet deployment plan:
```bash
clarinet deployment generate --mainnet
```

3. Review and verify the deployment plan

4. Deploy to mainnet:
```bash
clarinet deployment apply --mainnet
```

## Testing

The project includes a comprehensive test suite using Vitest and Clarinet SDK.

### Run All Tests
```bash
npm test
```

### Run Tests with Coverage
```bash
npm run test:report
```

### Watch Mode
```bash
npm run test:watch
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation restricted to contract owner |
| u101 | err-not-member | Caller is not a registered or active member |
| u102 | err-already-member | Address is already registered as a member |
| u103 | err-proposal-not-found | Specified proposal does not exist |
| u104 | err-already-voted | Member has already voted on this proposal |
| u105 | err-voting-closed | Voting period has ended or not yet started |
| u106 | err-proposal-not-passed | Proposal did not meet execution requirements |
| u107 | err-already-executed | Proposal has already been executed |
| u108 | err-invalid-voting-period | Voting period outside allowed range (144-4320 blocks) |

## Security Considerations

### Access Control
- **Member Registration**: Open to all, but one address can only register once
- **Voting Rights**: Only active members can create proposals and vote
- **Proposal Execution**: Anyone can execute, but only if requirements are met
- **Membership Deactivation**: Members can only deactivate their own membership

### Vote Integrity
- **No Double Voting**: Contract enforces one vote per member per proposal
- **Immutable Votes**: Votes cannot be changed once cast
- **Time-Locked Execution**: Proposals cannot be executed before voting ends

### Quorum Requirements
- **50% Quorum**: Prevents small groups from making decisions for the entire association
- **Majority Vote**: More "for" votes than "against" votes required for passage
- **Active Member Count**: Only active members count toward quorum calculation

### Best Practices

1. **Proposal Creation**:
   - Provide clear, detailed descriptions
   - Allow sufficient voting time for member participation
   - Consider the complexity of the proposal when setting voting periods

2. **Voting**:
   - Review proposals thoroughly before voting
   - Participate within the voting window
   - Remember that votes are final and cannot be changed

3. **Execution**:
   - Verify proposal status before attempting execution
   - Ensure voting period has ended
   - Check that quorum and majority requirements are met

4. **Security**:
   - Verify contract address before interacting
   - Use hardware wallets for high-value governance decisions
   - Monitor proposal activity regularly

## Limitations

- **No Vote Changes**: Once cast, votes cannot be modified
- **No Proposal Cancellation**: Proposals cannot be canceled after creation
- **Fixed Quorum**: 50% quorum is hardcoded and cannot be adjusted
- **No Delegation**: Members must vote directly; no proxy voting
- **No Weighted Voting**: All active members have equal voting power
- **Text Limits**: Proposal titles limited to 100 characters, descriptions to 500 characters

## Future Enhancements

Potential improvements for future versions:

- Adjustable quorum thresholds via governance
- Proposal categories with different voting requirements
- Vote delegation and proxy voting
- Time-weighted voting based on membership duration
- Proposal amendments before voting ends
- Emergency execution mechanisms
- Multi-signature proposal creation
- Integration with property token systems

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

This project is licensed under the ISC License.

## Support

For issues, questions, or contributions:
- Open an issue on GitHub
- Review existing documentation
- Check the Clarity language documentation
- Consult the Stacks blockchain documentation

## Resources

- [Clarity Language Reference](https://docs.stacks.co/clarity)
- [Stacks Blockchain Documentation](https://docs.stacks.co/)
- [Clarinet Documentation](https://github.com/hirosystems/clarinet)
- [Stacks Community](https://stacks.org/community)

## Acknowledgments

Built with Clarity on the Stacks blockchain, leveraging Bitcoin's security for decentralized governance.
