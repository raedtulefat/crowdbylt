# Add Security And Authorization Test Coverage

## Goal
Cover the security-sensitive v1 behavior with focused automated tests.

## Context
- The app includes authentication, seeded admin setup, forced password change, private admin routes, and a private CrowdBylt board.
- These flows should be tested before visual polish is considered complete.

## Implementation Checklist
- [x] Test public homepage rendering.
- [x] Test privacy and terms page rendering.
- [x] Test seeded admin creation through migration/setup.
- [x] Test seeded admin login with the temporary password.
- [x] Test forced password-change redirect.
- [x] Test admin dashboard is blocked until password change completes.
- [x] Test admin dashboard requires admin access.
- [x] Test CrowdBylt mount requires admin access.
- [x] Test non-admin users cannot access admin tools.
- [x] Test booking CTA/placeholder does not submit or create records.

## Acceptance Criteria
- [x] Critical auth/admin/CrowdBylt protections are covered by automated tests.
- [x] Tests fail if admin tools become publicly reachable.
- [x] Tests fail if the seeded admin can bypass password change.
- [x] Tests fail if booking placeholder starts collecting data unexpectedly.

## Verification
- [x] Run the full Rails test suite.

## Progress Notes
- Created from: website-builder design document.
- Started: reviewed existing public, auth, admin, seeded-admin, and CrowdBylt tests against the ticket checklist.
- Completed: added an authorization matrix covering anonymous, non-admin, seeded-locked admin, and unlocked admin behavior across app admin routes.
- Completed: added a booking/consultation placeholder security assertion that checks the public surface exposes no form or submit button and creates no records.
- Completed: fixed the admin account route target so the tested account page resolves through the conventional plural controller/view path.
- Verified: ran the focused security authorization test successfully.
- Verified: ran the auth/admin/CrowdBylt/security-related test set successfully.
- Verified: ran the full Rails test suite successfully.
