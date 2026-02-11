
## Overview

This smart contract system enables communities to propose, draft, amend, and ratify constitutional articles through democratic voting mechanisms. Members can participate in the governance process by creating proposals, casting votes, and shaping the rules that govern their organization.

## Core Features

### Member Management
- **Registration System**: Open membership registration with reputation tracking
- **Reputation Mechanics**: Members earn reputation points through participation
- **Active Status Control**: Administrative ability to manage member access
- **Participation History**: Complete tracking of member voting activity

### Article Lifecycle
1. **Draft Phase**: Members propose constitutional articles with titles, content, and categories
2. **Voting Phase**: Proposers initiate voting periods with configurable duration
3. **Ratification**: Articles pass with super-majority approval and quorum requirements
4. **Amendment Process**: Ratified articles can be modified through formal amendment proposals

### Voting System
- **Reputation-Weighted Voting**: Voting power scales with member reputation
- **Three Vote Options**: Support, oppose, or abstain on each proposal
- **Delegation Support**: Members can delegate voting authority to trusted representatives
- **Anti-Double-Vote Protection**: Each member votes once per article
- **Quorum Requirements**: 51% participation threshold for valid votes
- **Super-Majority Threshold**: 67% approval required for ratification

### Amendment Framework
- **Tracked Modifications**: All amendments reference original content
- **Rationale Requirements**: Proposers must justify their changes
- **Amendment History**: Complete audit trail for each article's evolution

## Technical Specifications

### Constants
- Voting Duration: 1440 blocks (~10 days)
- Quorum Percentage: 51%
- Super-Majority Requirement: 67%
- Minimum Reputation: 10 points (configurable)

### Data Structures

**Members**
- Join timestamp
- Reputation score
- Proposal count
- Vote count
- Active status

**Articles**
- Title and content
- Proposer address
- Category classification
- Lifecycle timestamps
- Vote tallies
- Amendment tracking

**Vote Records**
- Vote type (for/against/abstain)
- Voting power
- Timestamp

**Amendments**
- Article reference
- Original and proposed content
- Rationale
- Status tracking

### Public Functions

#### Member Operations
- `register-member()` - Join the DAO
- `calculate-voting-power(member)` - Check member's voting strength

#### Article Management
- `propose-article(title, content, category)` - Create new constitutional article
- `start-voting(article-id)` - Initiate voting period
- `cast-vote(article-id, vote-type)` - Submit vote on active proposal
- `finalize-voting(article-id)` - Close voting and determine outcome

#### Amendment Process
- `propose-amendment(article-id, proposed-content, rationale)` - Suggest modifications
- `delegate-vote(article-id, delegate)` - Assign voting authority

#### Administrative Functions
- `update-member-status(member, is-active)` - Manage member access
- `lock-constitution()` - Freeze new proposals
- `unlock-constitution()` - Allow new proposals
- `adjust-minimum-reputation(new-minimum)` - Modify participation threshold

### Read-Only Functions
- `get-article(article-id)` - Retrieve article details
- `get-member-info(member)` - View member statistics
- `get-vote-record(article-id, voter)` - Check specific vote
- `get-amendment(amendment-id)` - Access amendment proposal
- `check-quorum-met(article-id)` - Verify participation threshold
- `get-vote-result(article-id)` - Calculate approval percentage

## Usage Examples

### Joining the DAO
```clarity
(contract-call? .constitution-framework register-member)
```

### Proposing an Article
```clarity
(contract-call? .constitution-framework propose-article 
  "Voting Rights and Procedures" 
  u"All active members possess equal voting rights on governance proposals..."
  "Governance")
```

### Casting a Vote
```clarity
;; Vote types: u1 (for), u2 (against), u3 (abstain)
(contract-call? .constitution-framework cast-vote u1 u1)
```

### Delegating Authority
```clarity
(contract-call? .constitution-framework delegate-vote u1 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

## Security Considerations

- Contract owner maintains administrative privileges
- Members can only vote during active voting periods
- Voting power based on earned reputation prevents vote buying
- Constitution lock prevents spam during critical periods
- All state changes emit events for transparency

## Development

### Prerequisites
- Clarinet CLI
- Stacks blockchain understanding
- Clarity language familiarity

### Testing
```bash
clarinet check
npm install
npm test
```

### Deployment
Configure deployment settings in `Clarinet.toml` and use appropriate network settings files.

## Governance Philosophy

This system embodies principles of:
- **Transparency**: All proposals and votes are on-chain
- **Meritocracy**: Reputation rewards active, quality participation
- **Flexibility**: Amendment process allows evolution without rigidity
- **Democracy**: Super-majority requirements protect minority interests
- **Accountability**: Complete audit trail for all governance actions

## License

MIT License - See LICENSE file for details

## Contributing

Community contributions welcome. Please submit issues or pull requests following standard open-source practices.
