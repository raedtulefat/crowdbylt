# Run End To End V1 Acceptance Pass

## Goal
Verify the completed v1 template against the design document acceptance criteria.

## Context
- This ticket depends on the foundation, auth/admin, CrowdBylt, public UI, TUI, SEO, and test coverage work.
- It should stay last in the v1 sequence.

## Implementation Checklist
- [x] Boot the app locally.
- [x] Run database setup and migrations.
- [x] Log in as the seeded admin with the temporary password.
- [x] Confirm forced password change blocks admin tools.
- [x] Change the seeded admin password.
- [x] Confirm admin dashboard unlocks.
- [x] Confirm CrowdBylt is private and available to admin.
- [x] Confirm public users cannot access CrowdBylt.
- [x] Review homepage on mobile first.
- [x] Review homepage on desktop.
- [x] Confirm image placeholders are stable.
- [x] Confirm booking/contact actions are non-functional placeholders.
- [x] Run the TUI against a fresh template state.
- [x] Confirm YAML config is reusable and contains no password.
- [x] Run the full test suite.

## Acceptance Criteria
- [x] Every v1 acceptance criterion in the design document is satisfied or explicitly documented as blocked.
- [x] No deferred feature is accidentally implemented as incomplete production behavior.
- [x] Manual QA covers mobile, desktop, auth/admin, CrowdBylt, TUI, and placeholder behavior.

## Verification
- [x] Record the commands and manual checks performed in progress notes.

## Progress Notes
- Created from: website-builder design document.
- Started: reviewed the v1 design acceptance criteria and current automated coverage for homepage, legal, SEO, auth, admin, CrowdBylt, security, and TUI behavior.
- Verified: ran `bin/rails db:prepare` successfully.
- Verified: booted the app locally and confirmed `/`, `/up`, `/users/sign_in`, `/privacy`, `/terms`, `/robots.txt`, and `/sitemap.xml` respond successfully while `/admin` and `/admin/build` redirect anonymous users to sign in.
- Verified: ran focused acceptance tests for homepage/legal/SEO, seeded admin login and password change, admin unlock, CrowdBylt access control, security authorization, and TUI behavior with 40 runs, 282 assertions, 0 failures, 0 errors, and 0 skips.
- Verified: ran a fresh-template setup smoke against copied placeholder files, confirmed 3 allowlisted files were replaced, 24 YAML config keys were written, and 0 password-like keys were present.
- Verified: captured and reviewed mobile and desktop homepage screenshots with Playwright; layout was stable, image placeholders held their dimensions, and booking/contact remained placeholder-only.
- Completed: fixed one raw public setup placeholder found during screenshot review by using a human-readable public fallback while preserving the replacement placeholder for the TUI.
- Verified: reran homepage and TUI tests after the fallback fix with 14 runs, 107 assertions, 0 failures, 0 errors, and 0 skips.
- Verified: ran the full test suite with 44 runs, 292 assertions, 0 failures, 0 errors, and 0 skips.
