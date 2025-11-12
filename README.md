# Tech Debt Interest Calculator

A blockchain-based smart contract system that quantifies and prioritizes technical debt in software projects. This project demonstrates how today's shortcuts become tomorrow's fire drills by modeling the compound interest effect of accumulated technical debt.

## Overview

The Tech Debt Interest Calculator provides a transparent, immutable ledger for tracking technical debt across development teams. By treating technical debt like financial debt with measurable "interest" that compounds over time, teams can make data-driven decisions about when to refactor versus when to ship.

## Core Concepts

### Technical Debt as Compound Interest

Just like financial debt, technical debt accumulates "interest" over time:
- **Principal**: The initial shortcut or hack that saves time now
- **Interest Rate**: The ongoing maintenance burden, bug probability, and performance drag
- **Compound Effect**: How debt in one area creates cascading problems elsewhere

### Smart Contract Architecture

This system consists of two primary contracts that work together:

1. **Compound Pain Simulator**: Models how technical debt grows exponentially
2. **Paydown ROI Ranker**: Helps prioritize which debt to pay down first

## Contracts

### compound-pain-simulator

Models the future impact of technical debt by calculating:
- **Bug Volume Projection**: Estimates how many bugs will emerge from debt over time
- **Performance Degradation**: Tracks how debt slows down the system
- **Maintenance Cost Multiplier**: Calculates the growing cost of working around debt
- **Team Velocity Impact**: Measures how debt slows down development speed

**Key Features:**
- Time-series projection of debt impact
- Configurable compound rates based on debt type
- Historical tracking of debt growth patterns
- Alert thresholds for critical debt levels

### paydown-ROI-ranker

Prioritizes technical debt remediation by analyzing:
- **Refactor ROI**: Cost of fixing vs. cost of living with the debt
- **Blast Radius**: How many systems are affected by this debt
- **Risk Score**: Probability and severity of debt-related failures
- **Strategic Value**: Alignment with business objectives

**Key Features:**
- Multi-factor priority scoring algorithm
- Team capacity-aware scheduling
- Dependency graph analysis
- Before/after impact projections

## Use Cases

### For Engineering Teams
- **Sprint Planning**: Allocate time for debt paydown based on ROI
- **Code Review**: Flag new debt before it compounds
- **Incident Postmortems**: Track debt that contributed to outages
- **Architecture Decisions**: Quantify tradeoffs between speed and quality

### For Engineering Leadership
- **Resource Allocation**: Justify refactoring investments to stakeholders
- **Team Health Metrics**: Monitor debt accumulation trends
- **Risk Management**: Identify high-risk technical debt clusters
- **Cross-Team Coordination**: Share debt visibility across organization

### For Product Teams
- **Feature Velocity**: Understand how debt slows down new development
- **Quality Roadmaps**: Plan debt reduction initiatives
- **Technical Debt Budgets**: Set sustainable debt limits per quarter
- **Trade-off Communication**: Data-driven conversations about speed vs. quality

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Node.js](https://nodejs.org/) - For running tests
- [Git](https://git-scm.com/) - Version control

### Setup

```bash
# Clone the repository
git clone https://github.com/murtalaaliyu88457-lgtm/Tech-Debt-Interest-Calculator.git
cd Tech-Debt-Interest-Calculator

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
npm test
```

## Usage

### Deploy Contracts

```bash
clarinet deploy
```

### Interact with Contracts

```clarity
;; Record new technical debt
(contract-call? .compound-pain-simulator record-debt 
  "legacy-api-endpoint" 
  u100 ;; initial cost (hours)
  u15  ;; interest rate (% per month)
)

;; Check debt projection
(contract-call? .compound-pain-simulator project-pain 
  "legacy-api-endpoint" 
  u6 ;; months into future
)

;; Rank paydown priorities
(contract-call? .paydown-ROI-ranker calculate-roi
  "legacy-api-endpoint"
  u200 ;; refactor cost (hours)
)
```

## Architecture

```
┌─────────────────────────────────────────┐
│   Tech Debt Interest Calculator         │
├─────────────────────────────────────────┤
│                                         │
│  ┌──────────────────────────────────┐  │
│  │  compound-pain-simulator         │  │
│  ├──────────────────────────────────┤  │
│  │ • Track debt accumulation        │  │
│  │ • Model compound interest        │  │
│  │ • Project future pain            │  │
│  │ • Generate alerts                │  │
│  └──────────────────────────────────┘  │
│               ▲                         │
│               │                         │
│               ▼                         │
│  ┌──────────────────────────────────┐  │
│  │  paydown-ROI-ranker              │  │
│  ├──────────────────────────────────┤  │
│  │ • Calculate refactor ROI         │  │
│  │ • Analyze blast radius           │  │
│  │ • Score priorities               │  │
│  │ • Recommend actions              │  │
│  └──────────────────────────────────┘  │
│                                         │
└─────────────────────────────────────────┘
```

## Data Model

### Debt Entry
- `debt-id`: Unique identifier
- `description`: What was cut short
- `principal`: Initial time saved (hours)
- `rate`: Interest rate (basis points)
- `created-at`: Block height when debt was incurred
- `category`: Type of debt (performance, maintainability, security, etc.)

### Pain Projection
- `debt-id`: Reference to debt entry
- `time-horizon`: Blocks into the future
- `bug-estimate`: Projected bug count
- `velocity-impact`: % slowdown in development
- `total-cost`: Accumulated maintenance hours

### Paydown Priority
- `debt-id`: Reference to debt entry
- `roi-score`: Return on investment (0-100)
- `blast-radius`: Number of affected components
- `risk-score`: Probability × severity
- `recommendation`: pay-now, pay-soon, defer, accept

## Testing

```bash
# Run all tests
npm test

# Run specific contract tests
clarinet test tests/compound-pain-simulator_test.ts
clarinet test tests/paydown-ROI-ranker_test.ts

# Check contract syntax
clarinet check
```

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Write tests for your changes
4. Ensure `clarinet check` passes
5. Commit your changes (`git commit -m 'Add amazing feature'`)
6. Push to the branch (`git push origin feature/amazing-feature`)
7. Open a Pull Request

## Technical Stack

- **Blockchain**: Stacks blockchain
- **Smart Contract Language**: Clarity
- **Development Tool**: Clarinet
- **Testing Framework**: Vitest
- **Version Control**: Git

## Security Considerations

- All debt metrics are publicly visible on-chain
- No sensitive code details should be stored in debt descriptions
- Contract functions include owner-only restrictions for critical operations
- Regular audits recommended for production deployments

## Roadmap

- [ ] Integration with GitHub Actions for automated debt tracking
- [ ] Visualization dashboard for debt metrics
- [ ] Machine learning model for improved interest rate predictions
- [ ] Integration with popular project management tools
- [ ] Cross-chain debt tracking for multi-chain projects
- [ ] Team-based access controls and permissions
- [ ] Historical debt pattern analysis and recommendations

## License

MIT License - see LICENSE file for details

## Support

For questions, issues, or feature requests:
- Open an issue on GitHub
- Contact: 243301726+murtalaaliyu88457-lgtm@users.noreply.github.com

## Acknowledgments

Built with Clarinet and the Stacks blockchain ecosystem. Inspired by the real-world pain of accumulated technical debt across engineering teams.

---

**Remember**: Today's shortcut is tomorrow's all-hands fire drill. Track it, measure it, and pay it down strategically.
