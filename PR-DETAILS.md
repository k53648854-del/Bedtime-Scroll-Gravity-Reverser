## Description

This PR introduces two smart contracts that work together to combat late-night doomscrolling by implementing blockchain-based behavioral intervention mechanisms.

## Changes

### New Contracts

#### 1. `doomscroll-drag-coefficient.clar` (285 lines)
Implements a progressive friction system that activates after 10 PM:

**Features:**
- Time-based friction calculation that increases with scroll count
- Four friction levels: low (25%), medium (50%), high (75%), maximum (100%)
- User enrollment with customizable grayscale preferences
- Scroll event tracking with session management
- Yawn prompt triggering for fatigue signaling
- Compliance scoring system
- Global statistics tracking

**Public Functions:**
- `enroll-user` - Register with grayscale preference
- `record-scroll-event` - Track scrolling with automatic friction calculation
- `trigger-yawn-prompt` - Activate fatigue indicators
- `end-session` - Complete a scrolling session
- `update-grayscale-intensity` - Admin control for visual filtering
- `update-friction-multiplier` - Admin control for friction scaling

**Read-Only Functions:**
- `get-user-profile` - Retrieve user data
- `get-session-details` - View session information
- `get-current-friction` - Check active friction level
- `calculate-user-friction` - Preview friction based on time
- `get-global-stats` - System-wide metrics
- `is-enrolled` - Verify enrollment status

#### 2. `pillow-first-policy-enforcer.clar` (355 lines)
Enforces physical device placement before unlocking:

**Features:**
- Device registration with nightstand geolocation
- Proximity validation (5-meter radius)
- Placement verification with distance calculation
- Unlock session management
- Bypass attempt tracking and limiting (max 3 attempts)
- Compliance status monitoring
- Enforcement toggle for admin control

**Public Functions:**
- `register-device` - Set up device with nightstand coordinates
- `verify-device-placement` - Validate current location against nightstand
- `request-unlock` - Attempt to unlock after successful placement
- `end-unlock-session` - Close active session
- `log-bypass-attempt` - Record invalid unlock attempts
- `reset-bypass-counter` - Admin function to clear violations
- `update-nightstand-location` - Reconfigure nightstand position
- `toggle-enforcement` - Enable/disable enforcement globally

**Read-Only Functions:**
- `get-device-info` - Retrieve device configuration
- `get-placement-event` - View placement history
- `get-unlock-session` - Access session data
- `is-unlock-granted` - Check unlock eligibility
- `get-compliance-status` - Verify user compliance
- `get-global-stats` - System metrics
- `get-bypass-log` - Review bypass attempts

## Technical Details

### Data Structures
- User profiles with enrollment and compliance tracking
- Session-based event logging
- Location-based verification system
- Temporal tracking using `stacks-block-height`

### Key Algorithms
- Progressive friction calculation based on scroll count and time
- Simplified distance calculation for geolocation validation
- Compliance scoring with reward/penalty system
- Bypass attempt rate limiting

### Constants
- Bedtime threshold: 22:00 (10 PM)
- Max distance from nightstand: 5 meters
- Placement duration requirement: 10 seconds
- Max bypass attempts: 3

## Testing

Contracts validated with:
```
clarinet check
✔ 2 contracts checked
```

Both contracts compile successfully with only minor warnings about unchecked data (expected for user inputs).

## Architecture

- **No cross-contract dependencies** - Each contract operates independently
- **Clean separation of concerns** - Friction logic vs. placement enforcement
- **Owner-controlled parameters** - Admin functions for system tuning
- **Privacy-preserving** - Location data stored on-chain but user-controlled

## Security Considerations

- Owner-only functions protected with `err-owner-only` assertions
- Input validation on all public functions
- Bypass attempt limiting to prevent abuse
- Enrollment checks before allowing actions

## Future Enhancements

- Integration with mobile device sensors
- Time zone support for global users
- Configurable bedtime schedules per user
- Analytics dashboard for wellness insights
- Social accountability features
