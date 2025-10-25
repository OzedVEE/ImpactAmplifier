# ImpactAmplifier

A quadratic funding engine on Stacks that amplifies community support for impactful projects through democratic resource allocation and transparent vote-based funding.

## Overview

ImpactAmplifier implements a quadratic funding mechanism where individual votes for ventures are amplified by a shared reserve fund. The protocol ensures that projects with broader community consensus receive proportionally larger amplification rewards, promoting democratic funding over plutocratic influence.

## Key Features

- **Quadratic Amplification**: Ventures receive bonus funding based on the square root of voter participation
- **Time-bound Pools**: Funding pools operate within defined block windows for transparency
- **Amplification Reserve**: Sponsors contribute to a shared reserve that multiplifies individual votes
- **Direct Distribution**: Venture creators collect their funds directly after pool finalization
- **On-chain Transparency**: All votes and ventures are recorded immutably on the blockchain

## How It Works

### For Pool Facilitators

1. **Activate Pool**: Launch a new funding pool with a name, summary, and duration
2. **Build Reserve**: Accept contributions to the amplification reserve from sponsors
3. **Accept Ventures**: Projects propose their ventures during the active period
4. **Conclude Pool**: Finalize the pool after expiration and enable fund collection

### For Venture Creators

1. **Propose Venture**: Submit your project with a name and detailed summary
2. **Gather Votes**: Community members cast votes by contributing STX
3. **Collect Distribution**: After pool finalization, claim your votes plus amplification reward

### For Community Voters

1. **Review Ventures**: Explore projects seeking funding in active pools
2. **Cast Votes**: Support ventures by voting with STX
3. **Amplify Impact**: Your vote is amplified quadratically from the shared reserve

## Contract Functions

### Public Functions

- `activate-pool` - Launch a new funding pool
- `fund-reserve` - Contribute to the amplification reserve
- `propose-venture` - Submit a venture for funding
- `cast-vote` - Vote for a specific venture
- `conclude-pool` - Finalize the pool and enable distributions (facilitator only)
- `collect-distribution` - Claim awarded funds (creator only)

### Read-Only Functions

- `get-funding-pool` - Retrieve pool details
- `get-venture` - Get venture information
- `get-vote` - View individual votes
- `derive-amplification-reward` - Calculate quadratic reward for a venture

## Quadratic Funding Formula

The amplification reward for each venture is calculated as:

```
amplification_reward = sqrt(voter_count) × base_amount
```

This ensures that ventures with more unique voters (regardless of vote weight) receive larger amplification, preventing wealthy individuals from dominating funding decisions.

## Security Features

- Block-height time locks prevent premature actions
- Duplicate vote prevention per voter per venture
- Authorization checks for facilitators and creators
- Transparent on-chain record keeping
- Maximum service fee cap (10%)
- Immutable pool parameters post-activation

## Example Usage

```clarity
;; Activate a funding pool
(contract-call? .impact-amplifier activate-pool 
  "Summer 2025 Innovation Pool" 
  "Funding breakthrough projects in the Stacks ecosystem"
  u2016) ;; ~2 weeks in blocks

;; Fund the amplification reserve
(contract-call? .impact-amplifier fund-reserve u1 u10000000000) ;; 10,000 STX

;; Propose a venture
(contract-call? .impact-amplifier propose-venture
  u1
  "Decentralized Science Platform"
  "Building open research collaboration tools on Stacks")

;; Cast a vote for a venture
(contract-call? .impact-amplifier cast-vote u1 u1 u5000000) ;; 5 STX

;; After pool expiration, conclude the pool
(contract-call? .impact-amplifier conclude-pool u1)

;; Creator collects distribution
(contract-call? .impact-amplifier collect-distribution u1 u1)
```

## Architecture

### Data Structures

- **Funding Pools**: Top-level funding periods with amplification reserves
- **Ventures**: Individual projects seeking funding within pools
- **Vote Registry**: Records of voter support for ventures
- **Venture Sequence**: Counter tracking ventures per pool

### State Flow

```
Pool Activation → Venture Proposal → Voting Period → Pool Conclusion → Fund Collection
```

## Use Cases

- Innovation funding programs
- Research grant distribution
- Community development initiatives
- Open source project support
- Social impact ventures
- Ecosystem growth programs
- Educational project funding

## Best Practices

### For Facilitators

- Set appropriate pool durations
- Secure amplification reserve commitments early
- Communicate pool goals and criteria clearly
- Finalize pools promptly after expiration
- Monitor venture quality and diversity

### For Creators

- Write compelling venture descriptions
- Engage community before proposal
- Provide regular updates during voting
- Collect funds promptly after finalization
- Report on fund utilization

### For Voters

- Research multiple ventures thoroughly
- Support projects aligned with pool goals
- Understand quadratic amplification mechanics
- Participate in community discussions
- Vote based on impact potential

## Limitations

- Maximum 1,000 voters per venture
- Votes cannot be withdrawn once cast
- One vote per voter per venture
- Pools cannot be extended post-activation
- Square root calculation uses lookup table approximation
- Amplification reserve must be funded separately

## Advanced Features

### Quadratic Mechanics

The quadratic formula prevents vote concentration by valuing unique voter participation over large individual contributions. This creates:

- **Democratic distribution**: More voters = larger amplification
- **Sybil resistance**: Additional votes from same entity have diminishing returns
- **Fair allocation**: Broad support is rewarded over narrow backing

### Vote Weighting

While vote weight is recorded, amplification is based on voter count, ensuring that:

- Small voters have proportional impact
- Large voters cannot dominate outcomes
- Community consensus drives funding

## Future Enhancements

- Advanced quadratic formula (sum of √individual votes)
- Multi-pool coordination and analytics
- Reputation system for creators and voters
- Milestone-based distribution mechanisms
- Cross-pool venture tracking
- Identity verification integration
- Dynamic reserve allocation algorithms
- Automated pool settlement
- Venture category filtering

## Gas Optimization

The contract is optimized for:

- Efficient storage using composite keys
- Minimal state updates per transaction
- Lookup table for square root calculation
- Batch-friendly data structures

## Security Considerations

- All state transitions are atomic
- Time-based access controls enforced at block level
- Role-based permissions for sensitive operations
- No reentrancy vulnerabilities
- Integer overflow protection via Clarity guarantees
