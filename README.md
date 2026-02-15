# MetropolitanDAO

Locality planning governance contract for district development determinations and infrastructure initiative prioritization via participatory voting and capital allocation.

## Overview

MetropolitanDAO is a decentralized governance system built on the Stacks blockchain using Clarity smart contracts. It enables community-driven decision-making for urban development projects, infrastructure initiatives, and budget allocation across districts through transparent, on-chain voting mechanisms.

## Features

- **Participatory Governance**: Token-weighted voting system for infrastructure and development proposals
- **Proposal Management**: Create, vote on, and execute governance proposals with configurable parameters
- **Treasury Management**: Secure on-chain treasury with transparent fund allocation and tracking
- **District Budgeting**: Track and manage capital allocations across different geographical districts
- **Quorum Requirements**: Built-in minimum participation thresholds (30%) to ensure legitimate decision-making
- **Time-bound Voting**: Automatic proposal expiration after 1440 blocks (approximately 10 days)
- **Member Registry**: Weighted voting power system for registered DAO members
- **Transparent Tracking**: Complete audit trail of all votes, proposals, and fund allocations

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity v3
- **Proposal Duration**: 1440 blocks (~10 days, assuming 10-minute blocks)
- **Minimum Quorum**: 30% of total voting power
- **Maximum Title Length**: 100 characters
- **Maximum Description Length**: 500 characters
- **Proposal Types**: infrastructure, development, budget

### Contract Architecture

The contract implements the following key data structures:

- **Members Map**: Tracks registered members and their voting power
- **Proposals Map**: Stores all proposal details including votes, amounts, and execution status
- **Votes Map**: Records individual vote decisions with weights
- **District Allocations Map**: Maintains budget allocations per district
- **Treasury Balance**: Central fund pool for approved initiatives

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or higher
- [Node.js](https://nodejs.org/) v14.0.0 or higher (for testing)
- [Stacks Wallet](https://www.hiro.so/wallet) (for deployment and interaction)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd MetropolitanDAO
```

2. Navigate to the contract directory:
```bash
cd MetropolitanDAO_contract
```

3. Install dependencies:
```bash
clarinet integrate
```

4. Run tests:
```bash
clarinet test
```

5. Check contract syntax:
```bash
clarinet check
```

## Usage Examples

### Register as a DAO Member

Only the contract owner can register members with initial voting power:

```clarity
(contract-call? .MetropolitanDAO register-member u10)
```

### Create a Proposal

Members can create proposals for infrastructure, development, or budget initiatives:

```clarity
(contract-call? .MetropolitanDAO create-proposal
  "Downtown Park Renovation"
  "Proposal to renovate the downtown park with new playground equipment, walking paths, and green spaces. Estimated completion: 6 months."
  "infrastructure"
  u50000000) ;; amount in microSTX
```

### Vote on a Proposal

Cast your vote (true for yes, false for no):

```clarity
;; Vote in favor
(contract-call? .MetropolitanDAO vote-on-proposal u1 true)

;; Vote against
(contract-call? .MetropolitanDAO vote-on-proposal u1 false)
```

### Deposit to Treasury

Anyone can contribute funds to the DAO treasury:

```clarity
(contract-call? .MetropolitanDAO deposit-to-treasury u100000000)
```

### Execute a Proposal

After the voting period ends, anyone can trigger proposal execution:

```clarity
(contract-call? .MetropolitanDAO execute-proposal u1)
```

### Query Proposal Status

Check the current state of a proposal:

```clarity
(contract-call? .MetropolitanDAO get-proposal u1)
```

### Check Treasury Balance

View the current treasury funds:

```clarity
(contract-call? .MetropolitanDAO get-treasury-balance)
```

### View District Allocations

Check how much budget has been allocated to a specific district:

```clarity
(contract-call? .MetropolitanDAO get-district-allocation "downtown")
```

## Contract Functions Documentation

### Public Functions

#### `register-member`
**Parameters**: `voting-power (uint)`
**Access**: Contract owner only
**Description**: Registers the transaction sender as a DAO member with specified voting power.

#### `update-voting-power`
**Parameters**: `member (principal)`, `new-power (uint)`
**Access**: Contract owner only
**Description**: Updates the voting power for an existing member.

#### `create-proposal`
**Parameters**:
- `title (string-ascii 100)`
- `description (string-ascii 500)`
- `proposal-type (string-ascii 50)`
- `amount-requested (uint)`

**Access**: DAO members only
**Description**: Creates a new governance proposal. Requires membership and sufficient treasury funds.

#### `vote-on-proposal`
**Parameters**: `proposal-id (uint)`, `vote-for (bool)`
**Access**: DAO members only
**Description**: Cast a weighted vote on an active proposal. Each member can vote only once per proposal.

#### `execute-proposal`
**Parameters**: `proposal-id (uint)`
**Access**: Anyone
**Description**: Executes a proposal after voting period ends. Allocates funds if the proposal passed.

#### `deposit-to-treasury`
**Parameters**: `amount (uint)`
**Access**: Anyone
**Description**: Deposits STX tokens to the DAO treasury.

#### `allocate-to-district`
**Parameters**: `district (string-ascii 50)`, `amount (uint)`
**Access**: Contract owner only
**Description**: Allocates budget to a specific district after proposal execution.

### Read-Only Functions

#### `get-proposal`
Returns detailed information about a specific proposal including votes, status, and metadata.

#### `get-voting-power`
Returns the voting power of a specific member.

#### `get-vote`
Returns vote details for a specific voter on a specific proposal.

#### `get-treasury-balance`
Returns the current treasury balance in microSTX.

#### `get-district-allocation`
Returns the total allocated amount for a specific district.

#### `get-proposal-count`
Returns the total number of proposals created.

#### `is-proposal-active`
Checks if a proposal is currently accepting votes.

## Deployment Guide

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Review and configure mainnet settings in `settings/Mainnet.toml`

2. Ensure thorough testing has been completed on testnet

3. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

4. Verify the contract on the Stacks Explorer

### Post-Deployment Steps

1. Register initial DAO members using `register-member`
2. Fund the treasury with initial capital via `deposit-to-treasury`
3. Announce the contract address to your community
4. Set up governance processes and member onboarding procedures

## Security Notes

### Access Controls

- **Contract Owner Privileges**: The contract owner has exclusive access to member registration, voting power updates, and district allocations. Ensure the owner address is properly secured.
- **Member Verification**: Only registered members with voting power > 0 can create proposals and vote.
- **Single Vote Enforcement**: The contract prevents double-voting through the votes map.

### Economic Considerations

- **Treasury Protection**: Proposals cannot request more funds than currently available in the treasury.
- **Quorum Requirements**: The 30% quorum ensures decisions represent meaningful community participation.
- **Voting Period**: The 1440-block voting window provides adequate time for community deliberation while preventing indefinite proposals.

### Known Limitations

1. **Total Voting Power Calculation**: The `get-total-voting-power` function currently returns a placeholder value (u100). For production use, this should track the actual sum of all member voting powers.

2. **Proposal Finality**: Once a proposal is executed, it cannot be reversed. Ensure thorough review before executing proposals.

3. **Fund Withdrawal**: The contract does not implement direct fund withdrawal mechanisms. Approved budgets are managed through the allocation system.

4. **Member Removal**: There is no built-in mechanism to remove members or reduce voting power to zero through governance.

### Best Practices

- **Proposal Review**: Encourage community discussion off-chain before formal voting
- **Treasury Management**: Maintain adequate reserves for operational expenses
- **Regular Audits**: Periodically review district allocations and treasury balance
- **Member Vetting**: Implement thorough member verification before granting voting power
- **Documentation**: Maintain clear records of proposal outcomes and fund usage

### Audit Recommendations

Before mainnet deployment, consider obtaining a professional security audit focusing on:
- Access control mechanisms
- Treasury fund management
- Voting logic and double-vote prevention
- Quorum calculation accuracy
- Integer overflow/underflow protections (Clarity provides built-in protections)

## Contributing

Contributions are welcome. Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with a detailed description

## License

This project is licensed under the MIT License.

## Support

For questions, issues, or feature requests, please open an issue on the project repository.

## Version History

- **v1.0.0**: Initial release with core governance, voting, and treasury management features
