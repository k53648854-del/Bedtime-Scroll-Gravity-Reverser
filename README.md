# Bedtime-Scroll-Gravity-Reverser

**Inverts the pull of infinite feeds after 10 PM**

## Overview

The Bedtime-Scroll-Gravity-Reverser is a blockchain-based smart contract system designed to combat late-night doomscrolling by creating on-chain enforcement mechanisms that add friction to endless social media consumption. This system leverages the Stacks blockchain and Clarity smart contracts to establish programmable digital wellness boundaries.

## Core Concept

After 10 PM, users experience increasing resistance to infinite scroll behaviors through two complementary enforcement mechanisms:

1. **Visual and psychological friction** via grayscale rendering and fatigue prompts
2. **Physical device placement requirements** before continued usage

## Smart Contracts

### doomscroll-drag-coefficient

This contract implements a drag coefficient system that progressively increases friction on scrolling behaviors after bedtime hours. The system applies grayscale shaders to content and introduces yawning prompts to signal fatigue.

**Key Features:**
- Time-based activation (10 PM threshold)
- Progressive friction scaling
- User engagement tracking
- Configurable grayscale intensity
- Yawn prompt scheduling

### pillow-first-policy-enforcer

This contract enforces a physical interaction requirement: users must place their device on a nightstand before they can unlock and continue scrolling. It establishes a "speed bump" in the doomscroll behavior chain.

**Key Features:**
- Device placement verification
- Unlock protocol enforcement
- Compliance tracking
- Nightstand geolocation validation
- Bypass attempt monitoring

## Technical Architecture

Built with:
- **Blockchain:** Stacks
- **Smart Contract Language:** Clarity
- **Development Framework:** Clarinet
- **Testing:** Clarinet test suite

## Contract Interactions

Both contracts operate independently without cross-contract calls, maintaining simple and predictable execution patterns. Each contract manages its own state and can be deployed and updated independently.

## Usage

### Prerequisites

- Clarinet CLI installed
- Stacks wallet
- Node.js environment

### Installation

```bash
git clone <repository-url>
cd Bedtime-Scroll-Gravity-Reverser
clarinet check
```

### Running Tests

```bash
clarinet test
```

### Deployment

```bash
clarinet deploy
```

## Configuration

Contract parameters can be configured in `Clarinet.toml`:
- Bedtime threshold (default: 10 PM)
- Friction coefficients
- Grayscale intensity
- Nightstand validation radius

## Contributing

Contributions are welcome! Please ensure all contracts pass `clarinet check` before submitting pull requests.

## License

MIT License

## Future Enhancements

- Mobile app integration
- Multi-platform support
- Customizable bedtime schedules
- Social accountability features
- Wellness analytics dashboard

---

*Fighting doomscroll, one block at a time.* 🌙
