# FluxSub - Decentralized Subscription Management Platform

![Stacks](https://img.shields.io/badge/Stacks-Blockchain-5546FF)
![Clarity](https://img.shields.io/badge/Language-Clarity-blue)
![License](https://img.shields.io/badge/License-MIT-green)

## Overview

FluxSub is a decentralized subscription management smart contract built on the Stacks blockchain using Clarity. It enables content creators, service providers, and businesses to offer subscription-based services with cryptocurrency payments, automated renewals, and transparent fee structures.

## Features

### Core Functionality

- **Provider Plans**: Create and manage subscription plans with flexible pricing
- **Multiple Durations**: Support for monthly (1 month) and yearly (12 months) subscriptions
- **Auto-Renewal**: Optional automatic subscription renewal
- **Payment Processing**: Automated STX token transfers with platform fee distribution
- **Subscription Tracking**: Real-time subscription status and expiration monitoring
- **Subscriber Management**: Track and limit maximum subscribers per plan
- **Cancellation**: Users can cancel subscriptions at any time

### Platform Features

- **Decentralized**: No central authority controls subscriptions
- **Transparent**: All transactions and fees are on-chain
- **Flexible Pricing**: Providers set their own prices
- **Platform Fees**: Configurable fee structure (default 2.5%)
- **Block-Based Duration**: Uses Stacks block height for precise timing

## Architecture

### Smart Contract Design

```
FluxSub Contract
├── Provider Plans Management
│   ├── Create Plans
│   ├── Update Plans
│   └── Plan Activation
├── Subscription Management
│   ├── Subscribe
│   ├── Renew
│   └── Cancel
├── Payment Processing
│   ├── Fee Calculation
│   ├── Provider Payment
│   └── Platform Fee
└── Query Functions
    ├── Subscription Status
    ├── Provider Info
    └── User Subscriptions
```

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Stacks CLI](https://docs.stacks.co/docs/blockchain/stacks-cli) - Command-line interface
- Node.js (v14 or higher)

### Setup

1. **Clone the repository**
```bash
git clone https://github.com/yourusername/fluxsub.git
cd fluxsub
```

2. **Initialize Clarinet project**
```bash
clarinet new fluxsub-project
cd fluxsub-project
```

3. **Add the contract**
```bash
# Copy the FluxSub contract to contracts folder
cp ../fluxsub.clar contracts/
```

4. **Install dependencies**
```bash
npm install
```

5. **Run tests**
```bash
clarinet test
```

## Usage

### For Providers

#### 1. Create a Subscription Plan

```clarity
(contract-call? .fluxsub create-provider-plan 
    u1000000  ;; monthly price (1 STX)
    u10000000 ;; yearly price (10 STX)
    "Premium Content Plan"
    u1000     ;; max 1000 subscribers
)
```

#### 2. Update Your Plan

```clarity
(contract-call? .fluxsub update-provider-plan
    u1500000  ;; new monthly price
    u15000000 ;; new yearly price
    "Premium Plus Plan"
    u2000     ;; increased limit
    true      ;; plan active
)
```

### For Subscribers

#### 1. Subscribe to a Provider

```clarity
;; Monthly subscription with auto-renew
(contract-call? .fluxsub subscribe
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; provider principal
    u1        ;; duration (1 = monthly, 12 = yearly)
    true      ;; auto-renew enabled
)
```

#### 2. Renew a Subscription

```clarity
(contract-call? .fluxsub renew-subscription
    u1  ;; subscription ID
)
```

#### 3. Cancel a Subscription

```clarity
(contract-call? .fluxsub cancel-subscription
    u1  ;; subscription ID
)
```

### Query Functions

#### Check Subscription Status

```clarity
(contract-call? .fluxsub is-subscription-active u1)
```

#### Get Provider Plan

```clarity
(contract-call? .fluxsub get-provider-plan 
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
)
```

#### Get User Subscription

```clarity
(contract-call? .fluxsub get-user-subscription
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; user
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; provider
)
```

## Contract Functions

### Public Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `create-provider-plan` | monthly-price, yearly-price, plan-name, max-subscribers | Create a new subscription plan |
| `update-provider-plan` | monthly-price, yearly-price, plan-name, max-subscribers, active | Update existing plan |
| `subscribe` | provider, duration, auto-renew | Subscribe to a provider's plan |
| `renew-subscription` | subscription-id | Manually renew a subscription |
| `cancel-subscription` | subscription-id | Cancel an active subscription |
| `set-platform-fee` | new-fee | Update platform fee (owner only) |

### Read-Only Functions

| Function | Parameters | Return Type | Description |
|----------|------------|-------------|-------------|
| `get-subscription` | subscription-id | (optional subscription) | Get subscription details |
| `get-provider-plan` | provider | (optional plan) | Get provider's plan info |
| `get-subscriber-count` | provider | uint | Get number of subscribers |
| `get-platform-fee` | - | (response uint) | Get current platform fee |
| `get-user-subscription` | user, provider | (optional uint) | Get user's subscription ID |
| `is-subscription-active` | subscription-id | bool | Check if subscription is active |

## Data Structures

### Subscription

```clarity
{
    provider: principal,
    subscriber: principal,
    amount: uint,
    start-block: uint,
    end-block: uint,
    duration: uint,
    auto-renew: bool,
    active: bool
}
```

### Provider Plan

```clarity
{
    monthly-price: uint,
    yearly-price: uint,
    plan-name: (string-ascii 50),
    max-subscribers: uint,
    active: bool
}
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-owner-only` | Action requires contract owner |
| u101 | `err-not-found` | Resource not found |
| u102 | `err-already-exists` | Resource already exists |
| u103 | `err-unauthorized` | User not authorized |
| u104 | `err-expired` | Subscription has expired |
| u105 | `err-insufficient-funds` | Insufficient STX balance |
| u106 | `err-invalid-duration` | Invalid subscription duration |
| u107 | `err-inactive` | Plan or subscription inactive |

## Examples

### Complete Provider Setup

```clarity
;; 1. Create provider plan
(contract-call? .fluxsub create-provider-plan
    u5000000   ;; 5 STX per month
    u50000000  ;; 50 STX per year (save ~17%)
    "VIP Newsletter"
    u500
)

;; 2. Check subscriber count
(contract-call? .fluxsub get-subscriber-count tx-sender)

;; Returns: u0 (no subscribers yet)
```

### Complete Subscriber Flow

```clarity
;; 1. Check provider's plan
(contract-call? .fluxsub get-provider-plan
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
)

;; 2. Subscribe for 1 year with auto-renew
(contract-call? .fluxsub subscribe
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
    u12      ;; yearly
    true     ;; auto-renew
)

;; Returns: (ok u1) - subscription ID

;; 3. Check if subscription is active
(contract-call? .fluxsub is-subscription-active u1)

;; Returns: true

;; 4. Cancel before expiration
(contract-call? .fluxsub cancel-subscription u1)
```

### Platform Fee Management

```clarity
;; Owner updates platform fee to 5%
(contract-call? .fluxsub set-platform-fee u500)

;; Check current fee
(contract-call? .fluxsub get-platform-fee)

;; Returns: (ok u500) - 5% in basis points
```

## Security Considerations

### Access Control

- **Provider Plans**: Only plan creators can update their plans
- **Subscriptions**: Only subscribers can renew or cancel their subscriptions
- **Platform Fee**: Only contract owner can update fees

### Payment Safety

- Payments are processed atomically
- Failed transfers revert entire transaction
- Platform fee is automatically deducted and distributed

### Best Practices

1. **Test on Testnet**: Always test thoroughly before mainnet deployment
2. **Set Reasonable Limits**: Configure appropriate max subscribers
3. **Monitor Block Height**: Subscriptions use block height for timing
4. **Handle Renewals**: Implement off-chain monitoring for auto-renewals
5. **Verify Balance**: Ensure sufficient STX before subscribing

### Known Limitations

- Auto-renewal requires manual triggering (off-chain automation needed)
- No partial refunds on cancellation
- Block time approximation (~10 minutes) may vary
- No grace period for expired subscriptions

## Testing

### Unit Tests

Create a test file `tests/fluxsub_test.ts`:

```typescript
import { Clarinet, Tx, Chain, Account, types } from 'https://deno.land/x/clarinet@v1.0.0/index.ts';
import { assertEquals } from 'https://deno.land/std@0.90.0/testing/asserts.ts';

Clarinet.test({
    name: "Provider can create a plan",
    async fn(chain: Chain, accounts: Map<string, Account>) {
        const provider = accounts.get('wallet_1')!;
        
        let block = chain.mineBlock([
            Tx.contractCall(
                'fluxsub',
                'create-provider-plan',
                [
                    types.uint(1000000),
                    types.uint(10000000),
                    types.ascii("Test Plan"),
                    types.uint(100)
                ],
                provider.address
            )
        ]);
        
        block.receipts[0].result.expectOk();
    }
});
```

Run tests:
```bash
clarinet test
```

## Deployment

### Testnet Deployment

1. **Configure Clarinet.toml**
```toml
[project]
name = "fluxsub"
requirements = []

[contracts.fluxsub]
path = "contracts/fluxsub.clar"
```

2. **Deploy to Testnet**
```bash
clarinet deploy --testnet
```

### Mainnet Deployment

1. **Prepare wallet with STX**
2. **Deploy contract**
```bash
stx deploy_contract fluxsub contracts/fluxsub.clar --testnet=false
```

3. **Verify deployment**
```bash
stx call_read_only_contract_func <contract-address> fluxsub get-platform-fee
```

## Gas Optimization Tips

- Batch subscription operations when possible
- Use read-only functions for queries (no gas cost)
- Consider yearly subscriptions for better value
- Minimize unnecessary map lookups

## Roadmap

### Phase 1 (Current)
- ✅ Basic subscription management
- ✅ Provider plans
- ✅ Payment processing

### Phase 2 (Planned)
- 🔲 Multi-tier subscription levels
- 🔲 Trial periods
- 🔲 Discount codes
- 🔲 Referral system

### Phase 3 (Future)
- 🔲 NFT-based subscriptions
- 🔲 Cross-chain compatibility
- 🔲 Analytics dashboard
- 🔲 Automated renewal system

## Contributing

We welcome contributions! Please follow these steps:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

### Development Guidelines

- Follow Clarity best practices
- Add comprehensive tests for new features
- Update documentation
- Ensure no compiler warnings or errors

## FAQ

**Q: What happens if I cancel my subscription?**  
A: Your subscription becomes inactive immediately, but no refund is provided for the remaining period.

**Q: How does auto-renewal work?**  
A: Auto-renewal requires manual triggering. You'll need to call `renew-subscription` or implement off-chain automation.

**Q: Can I change my plan duration?**  
A: You must cancel your current subscription and create a new one with the desired duration.

**Q: What's the platform fee?**  
A: The default platform fee is 2.5% (250 basis points), configurable by the contract owner.

**Q: How is subscription duration calculated?**  
A: Duration is based on Stacks block height. Approximately 144 blocks per month (~10 min per block).

## Support

- **Documentation**: [docs.fluxsub.io](https://docs.fluxsub.io)
- **Discord**: [discord.gg/fluxsub](https://discord.gg/fluxsub)
- **Email**: support@fluxsub.io
- **Issues**: [GitHub Issues](https://github.com/yourusername/fluxsub/issues)