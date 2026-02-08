A blockchain-based system for publishing and protecting inventions with immutable timestamps. This smart contract provides inventors with cryptographic proof of invention dates, enabling transparent and verifiable intellectual property claims without relying on traditional patent offices.

## Overview

Patent Ledger allows inventors to register their innovations on-chain, establishing an immutable timestamp that serves as proof of prior art. Each registration includes detailed invention metadata, inventor attribution, and supporting documentation hashes. The system supports amendments, licensing declarations, and dispute resolution through community arbitration.

## Core Features

### Invention Registration
- Submit inventions with comprehensive metadata including title, abstract, and technical specifications
- Automatic blockchain timestamp proving invention date
- Cryptographic hashing of supporting documents (diagrams, prototypes, source code)
- Multiple inventor attribution and contribution tracking
- Category classification for easy discovery

### Ownership Management
- Transfer invention rights between parties
- Track complete ownership history
- Support for partial ownership transfers
- Licensing declarations (open-source, commercial, restrictive)
- Royalty terms and commercial usage conditions

### Amendment System
- Update invention descriptions while preserving original submissions
- Version history tracking with timestamps
- Amendment justifications and rationales
- Immutable record of all modifications

### Prior Art Verification
- Search existing registrations to validate novelty
- Reference linking between related inventions
- Challenge mechanism for disputed claims
- Community arbitration system for conflicts

### Privacy Controls
- Optional private mode for pre-disclosure protection
- Revelation mechanism with proof of prior registration
- Configurable visibility settings
- Sealed document hashes for trade secrets

## Technical Architecture

The contract uses sophisticated data structures to manage:
- Invention records with nested metadata
- Ownership chains and transfer histories  
- Amendment trails with version control
- License terms and commercial conditions
- Arbitration cases and resolutions

All data is stored on-chain ensuring permanent availability and censorship resistance.

## Use Cases

1. **Independent Inventors**: Establish proof of invention without expensive patent filings
2. **Open Source Projects**: Document innovations while maintaining permissive licensing
3. **Research Institutions**: Create public records of discoveries and methodologies
4. **Startups**: Protect intellectual property during early development stages
5. **Prior Art Defense**: Build defensive publication portfolios

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts
- Stacks wallet for transactions

### Installation

```bash
git clone <repository-url>
cd patent-ledger
clarinet check
```

### Running Tests

```bash
clarinet test
```

## Contract Functions

### Public Functions
- `register-invention`: Submit a new invention with full metadata
- `transfer-ownership`: Transfer rights to another principal
- `update-invention`: Amend existing registration details
- `set-license-terms`: Define usage permissions and conditions
- `challenge-invention`: Dispute a registration's validity
- `resolve-dispute`: Complete arbitration on challenges
- `reveal-private-invention`: Make a sealed registration public

### Read-Only Functions
- `get-invention`: Retrieve full invention details
- `get-inventor-inventions`: List all registrations by inventor
- `get-ownership-history`: View complete transfer chain
- `verify-prior-art`: Check if similar inventions exist
- `get-license-info`: Access licensing terms
- `get-dispute-status`: Review challenge details

## Security Considerations

- All timestamps use blockchain height for immutability
- Document hashes prevent data tampering
- Ownership transfers require explicit authorization
- Dispute resolution involves multiple arbitrators
- Private inventions use cryptographic commitments

## License

This smart contract is released as open source to benefit the global innovation community.
