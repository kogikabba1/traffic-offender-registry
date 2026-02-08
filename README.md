A blockchain-based system for recording and managing traffic violations with complete transparency to eliminate corruption and bribery in traffic fine administration.

## Overview

This smart contract establishes an immutable, publicly verifiable ledger for traffic offenses. Law enforcement officials record violations directly on-chain, creating a permanent record that cannot be altered or hidden. Citizens can verify their records, and all stakeholders can audit the system to ensure accountability.

## Core Features

### Violation Management
- Record traffic offenses with complete details (offense type, location, timestamp, fine amount)
- Immutable violation records prevent tampering or deletion
- Unique violation IDs for tracking and reference

### Offender Profiles
- Maintain comprehensive driver records with violation history
- Track total violations and outstanding fines per driver
- Support for license suspension based on violation thresholds

### Payment Processing
- On-chain fine payment recording
- Automatic balance updates and violation status changes
- Payment history tracking for full transparency

### Authority Controls
- Multi-level authorization system (officers, supervisors, administrators)
- Role-based permissions for violation recording and management
- Authority verification before any modification

### Public Verification
- Anyone can query violation records by ID or driver license
- Driver-specific queries for personal record access
- Statistical queries for transparency and oversight

## Data Structures

**Violations**: Stores offense details including type, amount, location, timestamp, payment status
**Offenders**: Maintains driver profiles with total violations, fines, payments, and license status
**Authorities**: Manages authorized personnel with role assignments

## Key Functions

- `register-violation`: Record new traffic offense
- `record-payment`: Process fine payments
- `suspend-license`: Administrative action for repeat offenders
- `add-authority`: Grant system access to officials
- `get-violation-details`: Public violation lookup
- `get-offender-record`: Driver profile retrieval

## Benefits

- **Transparency**: Every violation is publicly verifiable
- **Accountability**: Immutable records prevent record manipulation
- **Anti-Corruption**: Eliminates opportunities for bribery or favoritism
- **Efficiency**: Automated fine calculation and tracking
- **Trust**: Citizens can independently verify their records

## Technical Details

- Built with Clarity smart contract language
- Deployed on Stacks blockchain
- Zero reliance on centralized databases
- Cryptographically secured data integrity

## Getting Started

```bash
clarinet check
clarinet test
```

## License

MIT
