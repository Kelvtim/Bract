# Bract - Blockchain Domain Name System

A decentralized Domain Name System (DNS) built on the Stacks blockchain that combines traditional domain registration with innovative DeFi features including liquidity provision, governance, and yield generation.

## Overview

Bract revolutionizes domain name registration by introducing a blockchain-native DNS that enables domain owners and liquidity providers to earn rewards while participating in decentralized governance. Unlike traditional DNS systems, Bract domains are truly owned by users, transferable as digital assets, and backed by a community-driven liquidity mechanism.

## Key Features

### Domain Management
- **Decentralized Registration**: Register domains directly on-chain with cryptographic ownership
- **Tiered Pricing**: Dynamic pricing based on domain length with four distinct tiers
- **Flexible Renewals**: Renew domains for custom periods with automatic expiry protection
- **Secure Transfers**: Transfer domain ownership with built-in approval mechanisms
- **Subdomain Support**: Create and manage unlimited subdomains under parent domains
- **Custom Resolvers**: Point domains to any address, contract, or resource

### DeFi Integration
- **Liquidity Provision**: Stake STX tokens to back domains and earn rewards
- **Yield Generation**: Earn passive income through the liquidity reward mechanism
- **Domain Backing**: Support multiple domains with single liquidity positions
- **Reward Claiming**: Claim accumulated rewards based on staking duration and amount

### Governance System
- **Proposal Creation**: Submit proposals for protocol changes and improvements
- **Weighted Voting**: Vote with power based on domains owned plus liquidity provided
- **Parameter Updates**: Community control over pricing, rewards, and system parameters
- **Democratic Decision Making**: Fully decentralized governance with transparent voting

## Architecture

### Smart Contract Design

Bract is built as a single, comprehensive Clarity smart contract with modular functionality:

- **Core Registry**: Manages domain registration, renewals, and transfers
- **Liquidity Module**: Handles STX staking and reward distribution
- **Governance Engine**: Processes proposals and voting mechanisms  
- **Subdomain System**: Enables hierarchical domain management
- **Security Layer**: Implements access controls and emergency procedures

### Data Structures

The contract utilizes efficient data maps for optimal performance:

- `domains`: Core domain registration data and metadata
- `liquidity-providers`: STX staking positions and reward tracking
- `governance-proposals`: Active and historical governance proposals
- `subdomains`: Subdomain ownership and resolution data
- `pricing-tiers`: Dynamic pricing configuration by domain length

## Usage Guide

### Registering a Domain

Register a new domain by calling the `register-domain` function with your desired domain name, registration period, resolver address, and optional metadata. The cost is automatically calculated based on domain length using the tiered pricing system.

### Renewing Domains

Extend domain ownership by calling `renew-domain` with the domain name and additional periods. Renewals can be performed by domain owners at any time, even after expiry during the grace period.

### Providing Liquidity

Stake STX tokens using `provide-liquidity` to back specific domains and start earning rewards. Liquidity providers receive proportional rewards based on their stake size and duration.

### Participating in Governance

Create proposals with `create-proposal` to suggest protocol changes. Vote on active proposals using `vote-on-proposal` with voting power determined by domains owned plus liquidity provided.

### Managing Subdomains

Domain owners can create subdomains using `create-subdomain`, enabling hierarchical organization and additional revenue streams through subdomain management.

## Pricing Structure

Bract implements a four-tier pricing system based on domain length:

- **Tier 1** (3-5 characters): Premium pricing for short, valuable domains
- **Tier 2** (6-10 characters): Standard pricing for medium-length domains  
- **Tier 3** (11-20 characters): Reduced pricing for longer domains
- **Tier 4** (21-63 characters): Minimal pricing for very long domains

Each tier has configurable base costs and multipliers, adjustable through governance proposals.

## Liquidity Rewards

The liquidity reward system incentivizes STX holders to provide backing for domains:

- **Reward Rate**: 5% annual return on staked STX (configurable via governance)
- **Calculation**: Rewards accrue based on stake amount and time duration
- **Distribution**: Providers claim rewards manually using `claim-liquidity-rewards`
- **Flexibility**: Stake and unstake positions as market conditions change

## Governance Mechanisms

Bract features comprehensive on-chain governance enabling community control:

### Voting Power
Voting power combines domain ownership and liquidity provision, ensuring both users and stakeholders have proportional influence in decision-making.

### Proposal Types
The system supports various proposal types including pricing updates, reward rate changes, feature additions, and emergency procedures.

### Voting Process
Proposals have defined voting periods during which eligible participants can cast votes. Proposals require majority approval for execution.

## Security Features

### Access Controls
All sensitive functions include proper authorization checks ensuring only authorized parties can perform critical operations.

### Emergency Procedures  
The contract includes emergency pause functionality and admin controls for handling critical security situations.

### Input Validation
Comprehensive input validation prevents invalid data entry and protects against common attack vectors.

### State Protection
State changes are atomic and include rollback mechanisms to prevent partial updates during failures.

## Technical Specifications

### Blockchain: Stacks
### Language: Clarity
### Token Standard: STX (native)
### Block Time: ~10 minutes
### Maximum Domain Length: 63 characters
### Minimum Domain Length: 3 characters
### Maximum Registration Period: ~1 year (525,600 blocks)
### Renewal Grace Period: ~1 month (14,400 blocks)

## Contract Functions

### Public Functions

**Domain Management**
- `register-domain`: Register new domains with custom parameters
- `renew-domain`: Extend domain registration periods  
- `transfer-domain`: Transfer domain ownership between accounts
- `update-resolver`: Modify domain resolution addresses

**Liquidity Operations**
- `provide-liquidity`: Stake STX to back domains and earn rewards
- `claim-liquidity-rewards`: Withdraw accumulated staking rewards

**Governance Actions**
- `create-proposal`: Submit new governance proposals
- `vote-on-proposal`: Cast votes on active proposals

**Subdomain Management**
- `create-subdomain`: Create subdomains under owned parent domains

### Read-Only Functions

**Information Retrieval**
- `get-domain-info`: Retrieve complete domain registration data
- `resolve-domain`: Get current resolver address for domains
- `get-voting-power`: Calculate voting power for addresses
- `get-contract-stats`: View overall contract statistics
- `get-liquidity-provider-info`: Check liquidity positions and rewards
- `get-proposal-info`: View governance proposal details

## Development and Deployment

### Contract Deployment
Deploy the Bract contract to Stacks mainnet or testnet using standard Clarity deployment tools. The contract initializes with default pricing tiers and configuration parameters.

### Integration Guide
Integrate Bract into applications using the Stacks.js library or direct contract calls. The read-only functions enable easy domain resolution and data retrieval.

### Testing Strategy  
Test all contract functions using the Clarinet development environment with comprehensive unit tests covering normal operations, edge cases, and failure scenarios.

## Economic Model

### Revenue Streams
- Domain registration fees flow to the contract treasury
- Renewal payments maintain domain ownership and fund operations
- Liquidity rewards create yield opportunities for STX holders

### Value Accrual
- Shorter domains command premium pricing due to scarcity
- Liquidity backing increases domain stability and trust
- Governance participation aligns stakeholder incentives

### Sustainability
- Fee revenue funds ongoing development and operations
- Liquidity rewards attract capital and increase system security  
- Community governance ensures long-term protocol evolution

## Community and Governance

Bract is designed as a community-owned protocol where stakeholders collectively make decisions about the future direction. Domain owners and liquidity providers share governance rights proportional to their economic stake in the system.

The governance system enables proposals for new features, parameter adjustments, integration partnerships, and treasury management. This ensures Bract evolves according to community needs while maintaining decentralization principles.

## Use Cases

### Individual Users
- Register memorable domain names for personal websites and applications
- Earn passive income by providing liquidity to back popular domains
- Participate in governance to shape the future of decentralized naming

### Developers and Projects  
- Use Bract domains for dApp frontend hosting and user-friendly addresses
- Create branded subdomains for different services and features
- Build applications that integrate with decentralized domain resolution

### Organizations
- Establish decentralized brand presence with blockchain-native domains
- Create internal naming systems using subdomain hierarchies
- Generate revenue through domain portfolio management and liquidity provision
