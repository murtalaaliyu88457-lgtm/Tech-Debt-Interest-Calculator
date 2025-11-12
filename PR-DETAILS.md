## Overview

This PR introduces two core smart contracts that transform how engineering teams quantify and prioritize technical debt. By treating debt like financial compound interest, teams can make data-driven decisions about when to refactor versus when to ship.

## Changes

### New Contracts

#### 1. compound-pain-simulator.clar (278 lines)

Models the exponential growth of technical debt over time using compound interest principles.

**Key Features:**
- **Debt Recording**: Track technical debt with principal amount, interest rate, and category
- **Compound Projection**: Calculate future pain cost using linear approximation for efficiency
- **Bug Estimation**: Project bug volume based on debt cost and category severity
- **Velocity Impact**: Measure development slowdown as percentage
- **Category Tracking**: Organize debt by type (Performance, Maintainability, Security, Scalability, Documentation)

**Public Functions:**
- `record-debt`: Create new debt entry with description, principal, rate, and category
- `project-pain`: Generate projection showing bug estimates, velocity impact, and total cost over time
- `mark-debt-resolved`: Mark debt as inactive when refactored
- `update-debt-rate`: Adjust interest rate (owner-only)

**Data Model:**
- Maps debt entries with creator, creation block, and active status
- Stores projections per debt-id and time horizon
- Aggregates stats by category for high-level insights

#### 2. paydown-ROI-ranker.clar (355 lines)

Prioritizes refactoring efforts using multi-factor ROI analysis and blast radius assessment.

**Key Features:**
- **ROI Calculation**: Compare refactor cost vs. ongoing pain cost to determine payback period
- **Risk Adjustment**: Apply risk factors to base ROI for realistic expectations
- **Blast Radius Scoring**: Evaluate impact across systems and teams
- **Weighted Prioritization**: Combine ROI (40%), blast radius (30%), risk (20%), and strategic value (10%)
- **Smart Recommendations**: Auto-classify as PAY-NOW, PAY-SOON, DEFER, or ACCEPT

**Public Functions:**
- `submit-refactor`: Register refactoring proposal with cost estimates and blast radius
- `calculate-refactor-roi`: Analyze ROI and generate priority score with recommendation
- `mark-refactor-complete`: Track completion and accumulate total ROI gained
- `update-team-capacity`: Manage team resource allocation (owner-only)

**Priority Levels:**
- **CRITICAL**: Score ≥ 8000 - Immediate action required
- **HIGH**: Score ≥ 6000 - Schedule within current sprint
- **MEDIUM**: Score ≥ 4000 - Plan for next quarter
- **LOW**: Score ≥ 2000 - Backlog candidate
- **DEFER**: Score < 2000 - Consider accepting as-is

### Technical Implementation

**Design Decisions:**
- **No Recursion**: Compound calculations use linear approximation to avoid Clarity recursion limitations
- **Overflow Protection**: All calculations capped at maximum values to prevent overflow
- **LF Line Endings**: Contracts formatted with Unix line endings for Clarity compiler compatibility
- **Basis Points**: Use 10,000 basis points for precise percentage calculations
- **Block Height**: Track timestamps using `stacks-block-height` for immutable audit trail

**Validation:**
- ✅ All contracts pass `clarinet check` with zero errors
- ⚠️ 12 warnings about unchecked data (expected for user inputs)
- 🔧 Proper error codes for authorization, validation, and not-found cases

## Testing Recommendations

### Unit Tests

```clarity
;; Test debt recording and projection
(contract-call? .compound-pain-simulator record-debt "Legacy API" u100 u500 u1)
(contract-call? .compound-pain-simulator project-pain u1 u12)

;; Test ROI analysis
(contract-call? .paydown-ROI-ranker submit-refactor "Legacy API Refactor" u200 u50 u15 u3)
(contract-call? .paydown-ROI-ranker calculate-refactor-roi u1 u25 u80)
```

### Integration Scenarios

1. **Sprint Planning**: Query high-priority refactors within team capacity
2. **Incident Response**: Track which debt contributed to outages
3. **Quarterly Reviews**: Analyze debt accumulation trends by category
4. **Architecture Decisions**: Compare ROI across multiple refactor options

## Impact

### For Engineering Teams
- **Transparency**: Shared visibility into technical debt across organization
- **Objectivity**: Data-driven refactoring decisions, not emotional debates
- **Accountability**: Immutable record of debt creation and resolution

### For Engineering Leadership
- **Resource Justification**: Concrete ROI metrics for stakeholder presentations
- **Risk Management**: Identify critical debt before it causes outages
- **Trend Analysis**: Monitor debt velocity and team health over time

### For Product Teams
- **Realistic Planning**: Understand how debt slows down feature development
- **Trade-off Clarity**: Quantified impact of "ship now, fix later" decisions
- **Quality Roadmaps**: Strategic debt reduction aligned with business goals

## Example Usage

### Record Technical Debt

```clarity
;; Record a performance debt item
(contract-call? .compound-pain-simulator record-debt 
  "Slow database queries in analytics module"
  u80        ;; 80 hours of initial shortcuts
  u1200      ;; 12% monthly compound rate
  u1         ;; CATEGORY-PERFORMANCE
)
;; Returns: (ok u1) - debt-id
```

### Project Future Impact

```clarity
;; Project pain 6 months ahead
(contract-call? .compound-pain-simulator project-pain u1 u6)
;; Returns:
;; {
;;   debt-id: u1,
;;   months-ahead: u6,
;;   bug-estimate: u15,
;;   velocity-impact: u23,
;;   total-cost: u157
;; }
```

### Analyze Refactoring ROI

```clarity
;; Submit refactor proposal
(contract-call? .paydown-ROI-ranker submit-refactor
  "Analytics Query Optimization"
  u160       ;; 160 hours to refactor
  u50        ;; Currently costs 50 hours/month
  u25        ;; Affects 25 components
  u4         ;; Impacts 4 teams
)

;; Calculate priority
(contract-call? .paydown-ROI-ranker calculate-refactor-roi
  u1         ;; refactor-id
  u35        ;; 35% risk score
  u85        ;; 85% strategic value
)
;; Returns recommendation: REC-PAY-NOW (critical priority)
```

## Configuration

### Clarinet.toml

Both contracts are properly registered in the project configuration with correct paths and Clarity version settings.

### Contract Constants

**Adjustable Parameters:**
- `MAX-RATE`: Maximum interest rate (default: 10000 = 100%)
- `MAX-PRINCIPAL`: Maximum debt principal (default: 1,000,000 hours)
- `MAX-REFACTOR-COST`: Maximum refactor cost (default: 100,000 hours)
- `MAX-BLAST-RADIUS`: Maximum affected components (default: 1,000)

## Security Considerations

- **Authorization**: Contract owner restrictions on rate updates and capacity management
- **Input Validation**: All parameters checked against maximum values
- **Data Visibility**: All debt metrics publicly visible on-chain (by design)
- **Creator Tracking**: Debt can only be marked resolved by original creator

## Future Enhancements

- Cross-contract queries between pain simulator and ROI ranker
- Historical trend analysis and machine learning predictions
- Integration with CI/CD pipelines for automated debt tracking
- Team-based access controls and multi-sig governance
- Visualization dashboard with charts and alerts

## Checklist

- [x] Contracts implement all required functionality
- [x] Both contracts exceed 150 lines of clean Clarity code
- [x] No cross-contract calls or trait usage (per requirements)
- [x] All contracts pass `clarinet check`
- [x] Proper error handling with descriptive error codes
- [x] Read-only functions for querying state
- [x] Owner-only administrative functions
- [x] Category-based organization for maintainability
- [x] Comprehensive inline documentation
- [x] Committed separately with unique messages

## Deployment Notes

Deploy contracts in sequence:
1. `compound-pain-simulator.clar` first (standalone)
2. `paydown-ROI-ranker.clar` second (standalone)

No deployment dependencies between contracts.

---

**Built for teams who understand**: Today's shortcut is tomorrow's all-hands fire drill. 🔥
