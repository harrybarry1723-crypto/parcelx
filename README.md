
## On-Chain Parcel Ownership & Transfer System

ParcelX is a blockchain-based parcel ownership and transfer system built on Stacks using Clarity smart contracts. It enables digital representation of physical packages as on-chain tokens, allowing secure ownership tracking, transfers, and delivery verification.

## Overview

ParcelX transforms traditional package management into a decentralized system where parcels are represented as digital tokens. Each parcel has a unique ID, metadata, and ownership that can be tracked and transferred on the blockchain.

## Core Features

### 1. Parcel Registration
- Create new parcels with unique identifiers
- Store parcel metadata (weight, dimensions, contents description)
- Set sender, recipient, and initial location
- Track creation timestamp

### 2. Ownership Management
- Transfer parcel ownership between addresses
- Verify current owner of any parcel
- Owner-only actions for security

### 3. Status Tracking
- Multiple status levels: registered, in-transit, delivered, cancelled
- Status update history
- Delivery confirmation mechanism

### 4. Location Tracking
- Update parcel location throughout journey
- Geographic coordinate storage (latitude/longitude)
- Location history tracking

### 5. Delivery Verification
- Recipient confirmation of delivery
- Signature/verification code support
- Delivery timestamp recording

### 6. Parcel Queries
- Get parcel details by ID
- Check ownership
- View current status and location
- Retrieve full parcel history

## Technical Specifications

- **Language**: Clarity
- **Platform**: Stacks Blockchain
- **Token Standard**: Custom parcel tokens (non-fungible)

## Smart Contract Functions

### Public Functions
- `register-parcel` - Create new parcel
- `transfer-ownership` - Transfer to new owner
- `update-status` - Change parcel status
- `update-location` - Update tracking location
- `confirm-delivery` - Recipient delivery confirmation
- `cancel-parcel` - Cancel parcel (owner only)

### Read-Only Functions
- `get-parcel-info` - Retrieve parcel details
- `get-parcel-owner` - Get current owner
- `get-parcel-status` - Get current status
- `get-parcel-location` - Get current location
- `is-parcel-delivered` - Check delivery status

## Usage

### Prerequisites
- Clarinet CLI installed
- Node.js and npm

### Setup
```bash
cd parcelx
clarinet check
```

### Testing
```bash
clarinet test
```

## Project Structure
```
parcelx/
├── contracts/
│   └── parcelx.clar
├── tests/
├── settings/
├── docs/
├── Clarinet.toml
├── package.json
└── README.md
```

## Security Features

- Owner-only restrictions on critical functions
- Status validation (prevent invalid state transitions)
- Immutable parcel history
- Recipient verification for delivery

## Use Cases

1. **E-commerce Delivery**: Track online purchases from warehouse to doorstep
2. **International Shipping**: Monitor cross-border package movement
3. **Supply Chain**: Verify authenticity and location of goods
4. **Legal Documents**: Secure transfer of important documents
5. **High-Value Items**: Enhanced security for expensive parcels

## Future Enhancements

- Multi-signature delivery confirmation
- Escrow integration for payment on delivery
- Insurance claims integration
- Temperature/condition monitoring for sensitive items
- Integration with physical IoT devices

## License

MIT License

## Contributing

Contributions welcome! Please ensure all contracts pass `clarinet check` before submitting.
