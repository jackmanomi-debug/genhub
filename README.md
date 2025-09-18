# GenHub - Community Generator DAO 🔌

A decentralized autonomous organization (DAO) for funding and managing rural power generators, empowering communities to achieve energy independence.

## Overview

GenHub is a blockchain-based platform that enables communities to collectively fund, deploy, and manage power generators in rural areas. Through smart contracts on the Stacks blockchain, we create a transparent and democratic system for energy infrastructure development.

## Key Features

### 🗂️ **Generator Registry**
- Track generator installations and specifications
- Monitor operational status and maintenance records
- Record community ownership and beneficiaries

### 💰 **DAO Governance**
- Community-driven funding decisions
- Democratic voting on generator proposals
- Transparent fund allocation and usage

### ⚡ **Generator Management**
- Registration of new generators
- Status updates and maintenance tracking
- Community benefits distribution

## Smart Contracts

### 1. Generator DAO (`generator-dao.clar`)
The main governance contract that handles:
- Proposal creation and voting
- Fund management and allocation
- Community membership and roles
- Decision execution

### 2. Generator Registry (`generator-registry.clar`)
The registry contract that manages:
- Generator registration and tracking
- Operational status monitoring
- Maintenance and service records
- Community benefits allocation

## Use Cases

- **Rural Communities**: Fund and deploy generators for off-grid areas
- **Energy Cooperatives**: Collaborative ownership of power infrastructure
- **Development Organizations**: Transparent funding for energy projects
- **Environmental Impact**: Track renewable energy generation and carbon offset

## Technology Stack

- **Blockchain**: Stacks (Bitcoin Layer 2)
- **Smart Contracts**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Vitest

## Getting Started

### Prerequisites
- Clarinet CLI
- Node.js and npm
- Git

### Installation
```bash
# Clone the repository
git clone <repository-url>
cd genhub

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
npm test
```

### Development
```bash
# Create new contract
clarinet contract new <contract-name>

# Check all contracts
clarinet check

# Run local development network
clarinet integrate
```

## Project Structure

```
genhub/
├── contracts/
│   ├── generator-dao.clar
│   └── generator-registry.clar
├── tests/
│   ├── generator-dao_test.ts
│   └── generator-registry_test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Contributing

We welcome contributions to GenHub! Please follow these guidelines:
1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run tests and checks
5. Submit a pull request

## License

This project is open source and available under the MIT License.

## Contact

For questions, suggestions, or collaboration opportunities, please open an issue or reach out to the development team.

---

*Empowering rural communities through decentralized energy infrastructure* ⚡🌍
