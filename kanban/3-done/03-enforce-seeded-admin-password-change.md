# Enforce Seeded Admin Password Change

## Goal
Force only the seeded admin to change the temporary password before accessing admin tools.

## Context
- The seeded admin starts with password `password`.
- The forced password change applies only to the seeded admin account in v1.
- Admin tools must remain locked until the password-change requirement is cleared.

## Implementation Checklist
- [x] Add a password-change route and controller action.
- [x] Add a password-change form that requires a new password.
- [x] Redirect the seeded admin to the password-change flow after login.
- [x] Block admin dashboard and CrowdBylt access while password change is required.
- [x] Clear the password-change requirement after a successful update.
- [x] Ensure logout remains available from the password-change screen.
- [x] Add user-facing error states for invalid password updates.

## Acceptance Criteria
- [x] Seeded admin cannot access admin tools before changing the password.
- [x] Seeded admin can change the password successfully.
- [x] Admin tools unlock after password change.
- [x] Non-seeded future users are not forced through this rule unless explicitly marked later.

## Verification
- [x] Run request/system tests for login, forced redirect, successful password change, and admin unlock.

## Progress Notes
- Created from: website-builder design document.
- Started: inspected the authentication state after the seeded admin bootstrap ticket and identified the minimal admin surface needed to test the lock.
- Completed: added a forced password-change flow, admin access gate, admin/build placeholders behind the gate, successful update behavior that keeps the admin signed in, logout availability, and invalid-update errors.
- Verified: ran focused forced-password-change tests and the full Rails suite successfully; full suite reported 14 runs, 50 assertions, 0 failures, 0 errors, and 0 skips.
