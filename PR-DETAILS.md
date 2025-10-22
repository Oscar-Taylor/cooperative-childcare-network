## Description

This pull request introduces the core smart contracts for the Cooperative Childcare Network platform. The implementation includes two comprehensive contracts that enable parents to coordinate childcare responsibilities, share resources, and build supportive communities through blockchain-based systems.

## Changes

### New Contracts

**care-coordination.clar** (296 lines)
- Member registration and profile management
- Care session scheduling and completion tracking
- Skill sharing and parent education systems
- Child milestone recording and sharing
- Emergency care request and coordination
- Hours contributed/received tracking for fairness

**community-support.clar** (365 lines)
- Support group creation and membership
- Resource sharing with helpfulness tracking
- Dispute resolution with mediation system
- Recognition and appreciation for contributors
- Policy proposal and voting mechanisms
- Member recognition points system

## Features Implemented

### Care Coordination
- **Member Management**: Register parents with children count and availability status
- **Scheduling System**: Book care sessions with duration, date, and notes
- **Session Tracking**: Complete sessions and update hours contributed/received
- **Skill Sharing**: Create and enroll in parent education sessions
- **Milestone Tracking**: Record and optionally share child development milestones
- **Emergency Care**: Request backup childcare from available members

### Community Support
- **Support Groups**: Create topic-based parenting support groups (max 30 members)
- **Resource Library**: Share parenting resources with helpfulness voting
- **Conflict Resolution**: Initiate disputes, assign mediators, and record resolutions
- **Recognition System**: Award points to active contributors
- **Policy Advocacy**: Propose and vote on family-friendly policies
- **Member Reputation**: Track recognition points across all interactions

## Technical Details

### Data Structures
- 5 data variables per contract for entity counting
- 5-8 maps per contract for storing different entity types
- Principal-based authentication and authorization
- String-ascii types for text fields with appropriate length limits
- Lists with max-len constraints for membership and enrollment

### Security Features
- Owner-only functions where appropriate
- Member verification before sensitive operations
- Duplicate prevention for registrations and votes
- Status checking for state transitions
- Authorization checks for resource access

### Error Handling
- Comprehensive error codes (u100-u106)
- Clear error messages for different failure scenarios
- Proper unwrap handling with meaningful error returns

## Testing Recommendations

- Test member registration and profile updates
- Verify care session scheduling and completion flow
- Test skill creation and enrollment limits
- Verify emergency care availability checks
- Test support group joining with member limits
- Verify dispute resolution workflow
- Test recognition points accumulation
- Verify policy voting prevents double voting

## Contract Statistics

- **Total Lines**: 661
- **Public Functions**: 24
- **Read-Only Functions**: 12
- **Data Maps**: 13
- **Error Constants**: 7 unique codes

## Notes

- No cross-contract calls or trait dependencies
- All functions use simple, clean Clarity syntax
- Proper use of stacks-block-height for timestamps
- Lists have defined max lengths for safety
- Member verification integrated throughout
