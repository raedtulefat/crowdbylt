# Add User Model And Admin Bootstrap

## Goal
Add the Devise-backed user model and migration-created seeded admin account.

## Context
- Users authenticate with email/password.
- Email confirmation, outbound email, public registration, and user-management UI are out of scope.
- The first admin must be created by a migration, not by seeds.
- The default admin email placeholder is `admin@domain.com`; the TUI replaces it before migrations run.
- The temporary password is fixed as `password`.

## Implementation Checklist
- [x] Add a Devise user model with email/password authentication.
- [x] Add an `admin` boolean.
- [x] Add seeded-admin and password-change-required tracking fields or equivalent.
- [x] Add a migration that creates the seeded admin only if missing.
- [x] Set the seeded admin as admin with password-change required.
- [x] Make rollback avoid deleting the admin account.
- [x] Disable public registration routes or block public sign-up behavior.

## Acceptance Criteria
- [x] Running migrations creates exactly one seeded admin when none exists.
- [x] Re-running setup does not create duplicate seeded admins.
- [x] Rolling back does not destroy an existing admin account.
- [x] Public registration is not exposed.
- [x] The seeded admin can authenticate with the temporary password before password change.

## Verification
- [x] Run model and migration tests for admin creation.
- [x] Run an authentication request/system test for seeded admin login.

## Progress Notes
- Created from: website-builder design document.
- Started: inspected the existing Devise setup, app routes, and template placeholder contract.
- Completed: added the Devise-backed user model, admin tracking booleans, one-way seeded admin bootstrap migration, registration route lockout, and focused auth/admin tests.
- Verified: ran database preparation, focused model/authentication tests, and the full Rails test suite successfully; full suite reported 9 runs, 27 assertions, 0 failures, 0 errors, and 0 skips.
