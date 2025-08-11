# OptiFlow: Institutional-Grade Decentralized Options Marketplace

![OptiFlow Logo](https://via.placeholder.com/200x100/1a1a1a/ffffff?text=OptiFlow)

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Clarity Version](https://img.shields.io/badge/Clarity-v3-blue.svg)](https://github.com/stacks-network/stacks-blockchain)
[![Tests](https://img.shields.io/badge/Tests-Vitest-green.svg)](https://vitest.dev/)
[![Stacks](https://img.shields.io/badge/Built%20on-Stacks-purple.svg)](https://www.stacks.co/)

## Overview

**Next-generation decentralized derivatives platform powered by Bitcoin's security model**

OptiFlow is a sophisticated decentralized derivatives platform that empowers traders with advanced options strategies, leveraging Bitcoin's unparalleled security model through the Stacks Layer-2 blockchain. Built for institutional-grade requirements, OptiFlow delivers unparalleled capital efficiency, seamless settlement mechanics, and comprehensive portfolio management tools for the modern DeFi ecosystem.

### Key Features

- 🔐 **Institutional Security**: Built on Bitcoin's security model via Stacks L2
- ⚡ **Capital Efficient**: Optimized collateralization and settlement mechanisms
- 🎯 **Advanced Options**: Support for sophisticated derivatives strategies
- 📊 **Real-time Oracles**: Integrated price feeds for accurate settlements
- 🤖 **Automated Market Making**: Efficient liquidity provisioning
- 🔍 **Transparent**: Fully auditable on-chain operations
- 🛡️ **Risk Management**: Comprehensive collateral and validation systems

## Table of Contents

- [Architecture](#architecture)
- [Smart Contract Features](#smart-contract-features)
- [Getting Started](#getting-started)
- [Development Setup](#development-setup)
- [Testing](#testing)
- [API Reference](#api-reference)
- [Security](#security)
- [Contributing](#contributing)
- [License](#license)

## Architecture

OptiFlow consists of a comprehensive smart contract ecosystem built in Clarity:

```text
OptiFlow Protocol
├── Core Trading Engine
│   ├── Option Writing (Creation)
│   ├── Option Purchasing
│   └── Option Exercise
├── Risk Management
│   ├── Collateral Validation
│   ├── Price Oracle Integration
│   └── Settlement Mechanics
├── Portfolio Management
│   ├── Position Tracking
│   ├── User Portfolios
│   └── Collateral Management
└── Governance & Administration
    ├── Token Whitelisting
    ├── Oracle Management
    └── Fee Configuration
```

### Core Components

#### Options Registry

- Unique option contract storage and management
- Comprehensive metadata tracking (strike, expiry, collateral, etc.)
- State management (ACTIVE, EXERCISED)

#### User Portfolio System

- Real-time position tracking for written and held options
- Collateral utilization monitoring
- Portfolio risk assessment

#### Oracle Integration

- Multi-source price feed aggregation
- Timestamp validation and freshness checks
- Authorized oracle source management

#### Security Framework

- Token whitelisting for approved assets
- Multi-layered validation systems
- Critical asset protection mechanisms

## Smart Contract Features

### Public Functions

#### Trading Operations

- `write-option`: Create new option contracts with collateral backing
- `buy-option`: Purchase existing options from writers
- `exercise-option`: Exercise profitable option positions

#### Administrative Functions

- `set-protocol-fee-rate`: Configure protocol fee structure
- `update-price-feed`: Manage oracle price feeds
- `set-approved-token`: Control token whitelist
- `set-allowed-symbol`: Manage trading symbols

### Read-Only Functions

- `get-option`: Retrieve option contract details
- `get-user-position`: Query user portfolio information
- `get-protocol-fee-rate`: Check current fee rates

### Error Handling

Comprehensive error code system with descriptive constants:

```clarity
;; Core Trading Errors
ERR-NOT-AUTHORIZED (u1000)
ERR-INSUFFICIENT-BALANCE (u1001)
ERR-INVALID-EXPIRY (u1002)
ERR-OPTION-NOT-FOUND (u1004)
ERR-OPTION-EXPIRED (u1005)

;; Security & Validation Errors
ERR-INVALID-TOKEN (u1009)
ERR-INSUFFICIENT-COLLATERAL (u1006)
ERR-ALREADY-EXERCISED (u1007)
```

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v2.0+
- [Node.js](https://nodejs.org/) v18+
- [Git](https://git-scm.com/)

### Quick Start

1. **Clone the repository**

```bash
git clone https://github.com/ofonmbuk-akpan/opti-flow.git
cd opti-flow
```

2. **Install dependencies**

```bash
npm install
```

3. **Run tests**

```bash
npm test
```

4. **Check contracts**

```bash
clarinet check
```

## Development Setup

### Project Structure

```text
opti-flow/
├── contracts/
│   └── opti-flow.clar          # Main contract
├── tests/
│   └── opti-flow.test.ts       # Test suite
├── settings/
│   ├── Devnet.toml            # Development settings
│   ├── Testnet.toml           # Testnet configuration
│   └── Mainnet.toml           # Production settings
├── Clarinet.toml              # Project configuration
├── package.json               # Dependencies
└── vitest.config.js           # Test configuration
```

### Environment Configuration

#### Devnet Setup

```toml
[network]
name = "devnet"
deployment_fee_rate = 10
```

#### Testnet Deployment

```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Local Development

1. **Start Clarinet console**

```bash
clarinet console
```

2. **Deploy contracts locally**

```bash
clarinet deployments generate --devnet
clarinet deployments apply --devnet
```

3. **Run development server with hot reload**

```bash
npm run test:watch
```

## Testing

OptiFlow uses Vitest with Clarinet SDK for comprehensive testing:

### Running Tests

```bash
# Run all tests
npm test

# Run tests with coverage
npm run test:report

# Watch mode for development
npm run test:watch

# Check contract syntax
clarinet check
```

### Test Categories

- **Unit Tests**: Individual function validation
- **Integration Tests**: Multi-contract interactions
- **Security Tests**: Access control and validation
- **Economic Tests**: Option pricing and settlement logic

### Example Test Structure

```typescript
describe("OptiFlow Core Functions", () => {
  it("should create option contracts correctly", () => {
    const result = simnet.callPublicFn(
      "opti-flow",
      "write-option",
      [token, collateral, strike, premium, expiry, type],
      wallet1
    );
    expect(result.result).toBeOk();
  });
});
```

## API Reference

### Core Trading Functions

#### `write-option`

Creates a new option contract with specified parameters.

**Parameters:**

- `token`: SIP-010 compliant token contract
- `collateral-amount`: Amount of collateral to lock
- `strike-price`: Exercise price for the option
- `premium`: Cost to purchase the option
- `expiry`: Block height when option expires
- `option-type`: "CALL" or "PUT"

**Returns:** `(response uint uint)` - Option ID or error

#### `buy-option`

Purchases an existing option contract.

**Parameters:**

- `token`: Token contract for premium payment
- `option-id`: Unique identifier of the option

**Returns:** `(response bool uint)` - Success status or error

#### `exercise-option`

Exercises an owned option for profit.

**Parameters:**

- `token`: Token contract for settlement
- `option-id`: Option to exercise

**Returns:** `(response bool uint)` - Success status or error

### Administrative Functions

#### `set-approved-token`

Manages the token whitelist for trading.

**Parameters:**

- `token`: Token contract to approve/disapprove
- `approved`: Boolean approval status

**Access:** Contract owner only

## Security

### Security Measures

- **Multi-layered Validation**: Comprehensive input validation on all functions
- **Access Control**: Owner-only administrative functions
- **Collateral Protection**: Automated collateral requirement checks
- **Oracle Security**: Timestamp validation and source verification
- **Critical Asset Protection**: Special handling for core protocol tokens

### Audit Considerations

- All public functions include proper authorization checks
- Mathematical operations use safe arithmetic
- Oracle data includes freshness validation
- Collateral calculations prevent under-collateralization

### Best Practices

1. **Always validate inputs** before state changes
2. **Use `asserts!`** for critical condition checking
3. **Implement proper error handling** with descriptive error codes
4. **Test edge cases** thoroughly in test suites

## Contributing

We welcome contributions to OptiFlow! Please follow these guidelines:

### Development Process

1. **Fork** the repository
2. **Create** a feature branch (`git checkout -b feature/amazing-feature`)
3. **Commit** your changes (`git commit -m 'Add amazing feature'`)
4. **Test** your changes (`npm test`)
5. **Push** to the branch (`git push origin feature/amazing-feature`)
6. **Open** a Pull Request

### Code Standards

- Follow Clarity best practices and conventions
- Include comprehensive tests for new features
- Update documentation for API changes
- Use descriptive commit messages

### Testing Requirements

All contributions must include:

- Unit tests for new functions
- Integration tests for cross-function interactions
- Documentation updates for new features

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.
