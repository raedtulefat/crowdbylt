# Integrate Private CrowdBylt Board

## Goal
Install and mount CrowdBylt as a private admin-only self-building board.

## Context
- Use the working local CrowdBylt engine from the Rogue backend reference as the development source.
- Mount CrowdBylt at `/admin/build`.
- CrowdBylt is private in v1: no public board, no visitor-submitted tickets, and no public roadmap.
- Pi-command integration is handled inside CrowdBylt, not by the website-builder TUI.

## Implementation Checklist
- [x] Add the local CrowdBylt gem path to the Gemfile with the correct relative path.
- [x] Run the CrowdBylt installer.
- [x] Configure project name, project URL, mount path, current user hook, and admin predicate.
- [x] Mount the engine under `/admin/build`.
- [x] Protect the mount behind admin authentication and password-change completion.
- [x] Confirm CrowdBylt migrations run in the host app.
- [x] Avoid copying unrelated game-specific code from the reference app.

## Acceptance Criteria
- [x] Admins can reach the CrowdBylt board after completing password change.
- [x] Anonymous users cannot reach the CrowdBylt board.
- [x] Non-admin users cannot reach the CrowdBylt board.
- [x] CrowdBylt uses host user/admin hooks instead of hardcoded app-specific behavior.
- [x] Pi-command settings remain CrowdBylt-owned.

## Verification
- [x] Run request/system tests for CrowdBylt access control.
- [x] Manually create or view an internal self-building ticket in the admin board.

## Progress Notes
- Created from: website-builder design document.
- Started: inspected the local CrowdBylt engine, installer, configuration hooks, and the reference backend integration.
- Blocked: adding the local CrowdBylt path dependency fails bundle resolution because the engine gemspec requires Rails `>= 7.1.5.1, < 8.0`, while this app is Rails 8.0.5 per the design-approved stack.
- Reverted: removed the attempted local CrowdBylt dependency from the host Gemfile so the Rails app remains runnable while the compatibility blocker is resolved.
- Next action: update or confirm the CrowdBylt engine's Rails compatibility for Rails 8 before installing and mounting it in this app; do not downgrade this app or edit the external engine as part of this ticket without an explicit decision.
- Resolved: updated the local CrowdBylt engine compatibility to allow Rails 8.0.x, reran the engine test suite successfully, then installed and mounted the engine in this app.
- Completed: configured CrowdBylt with Website Builder project metadata, Warden-backed host user lookup, admin/password-change-aware authorization, private routing under the admin build path, and copied CrowdBylt migrations.
- Verified: ran database preparation, CrowdBylt access tests, and the full Rails suite successfully; full suite reported 22 runs, 83 assertions, 0 failures, 0 errors, and 0 skips.
- Verified: manually created an internal CrowdBylt card and requested its detail page as an unlocked admin; the page returned successfully and rendered the card title.
