# Build Admin Shell

## Goal
Build a small private admin shell that gives the owner a stable place to access self-building work and account status.

## Context
- CrowdBylt is the main work surface, but the app needs a simple admin home.
- Only authenticated admins should access admin routes.
- The dashboard appears only after the seeded admin completes password change.

## Implementation Checklist
- [x] Add admin route namespace and dashboard route.
- [x] Add admin authorization guard.
- [x] Add dashboard content for Self-Build Board, account/password settings, and app status.
- [x] Add navigation that clearly separates public site links from admin tools.
- [x] Add basic app status/health display.
- [x] Keep the dashboard intentionally small and Rails-native.

## Acceptance Criteria
- [x] Anonymous visitors cannot access the admin dashboard.
- [x] Non-admin users cannot access the admin dashboard.
- [x] Seeded admin cannot access the dashboard until password change is complete.
- [x] Admin dashboard links to the self-build board and account/password settings.

## Verification
- [x] Run request/system tests for admin authorization and dashboard navigation.

## Progress Notes
- Created from: website-builder design document.
- Started: inspected the minimal admin gate and dashboard placeholder created for the password-change ticket.
- Completed: added a small private admin dashboard, account/status page, navigation links separating public and admin tools, and authorization coverage for anonymous, non-admin, locked seeded-admin, and unlocked admin access.
- Verified: ran focused admin shell tests and the full Rails suite successfully; full suite reported 18 runs, 68 assertions, 0 failures, 0 errors, and 0 skips.
