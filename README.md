
## Overview

This smart contract powers a decentralized tourism marketplace where guides can list their tour experiences, travelers can book and pay for tours, and both parties can leave verifiable reviews stored permanently on-chain.

## Core Features

### For Tour Guides
- **Package Creation**: Guides tokenize their tour offerings with pricing, duration, capacity, and descriptions
- **Availability Management**: Control when tours are available and manage bookings
- **Revenue Collection**: Receive payments directly when tours are completed
- **Reputation Building**: Accumulate verified reviews from actual customers

### For Travelers
- **Tour Discovery**: Browse available tour packages with transparent pricing
- **Secure Booking**: Reserve spots with escrow-protected payments
- **Review System**: Leave honest feedback after completing experiences
- **Refund Protection**: Automated refunds for cancelled tours

### Platform Features
- **Escrow System**: Funds held securely until tour completion
- **Verification**: Only actual participants can review tours
- **Rating Aggregation**: Automatic calculation of guide reputation scores
- **Commission Structure**: Platform fee on completed bookings

## Smart Contract Functions

### Guide Operations
- Register as a tour guide
- Create tour packages with details and pricing
- Update availability and capacity
- Withdraw earnings after tour completion
- Respond to reviews

### Traveler Operations
- Browse available tours
- Book tour packages
- Confirm tour completion
- Submit reviews and ratings
- Request refunds for valid cancellations

### Administrative
- Platform fee management
- Dispute resolution
- Emergency pause functionality

## Data Structures

**Tour Packages**: Unique listings with guide info, pricing, duration, max capacity, and current bookings

**Bookings**: Reservation records with traveler address, payment amount, status, and timestamps

**Reviews**: Immutable feedback with ratings, comments, and verification status

**Guide Profiles**: Reputation scores, total tours conducted, and average ratings

## Security Features

- Role-based access control
- Escrow payment protection
- Double-booking prevention
- Review authenticity verification
- Emergency pause mechanism

## Getting Started

```bash
# Check contract syntax
clarinet check

# Run tests
npm test

# Deploy to devnet
clarinet deploy --devnet
```

## Technical Stack

- **Language**: Clarity
- **Development**: Clarinet CLI
- **Blockchain**: Stacks

## License

MIT
