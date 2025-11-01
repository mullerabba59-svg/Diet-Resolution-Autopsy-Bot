## Overview

This PR introduces the core smart contract system for the Diet Resolution Autopsy Bot - a blockchain-based platform that forensically analyzes diet resolution failures with surgical precision and dark humor.

## What's Changed

### New Contracts

#### 1. Just-This-Once Justification Engine (`just-this-once-justification-engine.clar`)

A comprehensive excuse management system that generates believable reasons why dietary violations are acceptable.

**Key Features:**
- **Excuse Creation & Storage**: Users can create custom excuses with believability scores (0-100)
- **Category Management**: Excuses are organized by categories (celebration, procrastination, rationalization, self-care, social-pressure)
- **Usage Tracking**: Monitors how often excuses are used and their effectiveness
- **User Statistics**: Tracks individual rationalization patterns and favorite excuse types
- **Effectiveness Rating**: Users can rate how well excuses worked in practice
- **Excuse Management**: Creators can activate/deactivate excuses and update believability scores

**Data Structures:**
- Excuses with metadata (creator, text, category, believability score, usage count)
- User excuse history tracking per excuse
- User statistics including rationalization streaks
- Category-level analytics

**Public Functions:**
- `create-excuse`: Add new excuses to the system
- `use-excuse`: Record usage of an excuse
- `rate-excuse-effectiveness`: Rate how well an excuse worked
- `deactivate-excuse`/`reactivate-excuse`: Toggle excuse availability
- `update-believability-score`: Adjust excuse credibility

#### 2. Next-Monday Fresh-Start Scheduler (`next-monday-fresh-start-scheduler.clar`)

A sophisticated system for perpetually rescheduling diet start dates based on life events and circumstances.

**Key Features:**
- **Commitment Creation**: Schedule diet starts with specific types and reasons
- **Life Event Catalog**: Register events that justify postponement (birthdays, holidays, work stress)
- **Intelligent Postponement**: Automatically calculate new start dates based on event priority
- **Postponement History**: Complete audit trail of all rescheduling decisions
- **Next Monday Calculator**: Built-in function to always push to "next Monday"
- **User Statistics**: Track commitment patterns and postponement frequency
- **Event Analytics**: Monitor which life events are most commonly used for postponement

**Data Structures:**
- Commitments with original and current start dates
- Life events with postponement duration and priority levels
- User commitment history and streaks
- Detailed postponement history per commitment
- Event usage statistics

**Public Functions:**
- `create-commitment`: Start a new diet commitment
- `register-life-event`: Add events that can trigger postponements
- `postpone-commitment`: Reschedule based on a life event
- `reschedule-to-next-monday`: Quick reschedule to next Monday
- `cancel-commitment`/`reactivate-commitment`: Manage commitment status

## Technical Implementation

### Contract Specifications

**Language**: Clarity  
**Lines of Code**: 
- just-this-once-justification-engine: 266 lines
- next-monday-fresh-start-scheduler: 331 lines

**Design Principles**:
- No cross-contract calls (self-contained contracts)
- No trait usage (standalone implementation)
- Clean separation of concerns
- Comprehensive error handling
- Read-only functions for data queries
- Public functions for state mutations

### Error Handling

Both contracts implement robust error codes:
- Ownership/authorization errors
- Not found errors
- Invalid input validation
- State validation checks

### Data Validation

- Input length checks for string fields
- Score/rating bounds validation (0-100 range)
- Date validation for future commitments
- User authorization checks
- Active status validation

## Testing

Contracts have been validated with `clarinet check`:
- ✅ Syntax validation passed
- ✅ Type checking passed
- ⚠️ 7 warnings (unchecked input data - acceptable for demo)

Test files generated:
- `tests/just-this-once-justification-engine.test.ts`
- `tests/next-monday-fresh-start-scheduler.test.ts`

## Architecture Decisions

### Why Two Separate Contracts?

1. **Separation of Concerns**: Excuse generation and schedule management are distinct domains
2. **Independent Usage**: Users may want to use one without the other
3. **Maintainability**: Easier to update and extend individual components
4. **Gas Optimization**: Smaller contract sizes for individual operations

### Data Model Design

- **Maps over Lists**: Using maps for O(1) lookups and efficient updates
- **Composite Keys**: Multi-field keys for relationship tracking
- **Counter Variables**: Simple auto-increment for IDs
- **Statistics Tracking**: Global and per-user metrics

## Future Enhancements

- Integration between contracts (cross-contract calls)
- NFT rewards for consistency streaks
- Social features (share excuses, group commitments)
- Machine learning excuse effectiveness prediction
- Calendar integration for life events

## Usage Example

```clarity
;; Create a diet commitment
(contract-call? .next-monday-fresh-start-scheduler 
  create-commitment 
  u1000 
  "Keto Diet" 
  "Beach season approaching")

;; Register an excuse
(contract-call? .just-this-once-justification-engine 
  create-excuse 
  "It's my birthday week" 
  "celebration" 
  u90)

;; Use the excuse
(contract-call? .just-this-once-justification-engine 
  use-excuse 
  u1)

;; Postpone commitment
(contract-call? .next-monday-fresh-start-scheduler 
  postpone-commitment 
  u1 
  u1 
  "Birthday celebrations ongoing")
```

## Files Changed

- `contracts/just-this-once-justification-engine.clar` (new)
- `contracts/next-monday-fresh-start-scheduler.clar` (new)
- `tests/just-this-once-justification-engine.test.ts` (new)
- `tests/next-monday-fresh-start-scheduler.test.ts` (new)
- `Clarinet.toml` (updated with contract references)

## Checklist

- [x] Contracts pass `clarinet check`
- [x] All functions documented with comments
- [x] Error handling implemented
- [x] Read-only functions for queries
- [x] No cross-contract dependencies
- [x] Clean code structure (150+ lines each)
- [x] Proper Clarity syntax
- [x] Test files generated

## Notes

This is a demonstration project showcasing Clarity smart contract development patterns. The humorous theme serves to make the learning experience engaging while implementing real blockchain programming concepts.
