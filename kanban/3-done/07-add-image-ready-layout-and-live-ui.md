# Add Image-Ready Layout And Live UI

## Goal
Make the public and admin UI feel polished, responsive, and ready for future real images and live updates.

## Context
- Real images are expected later, so layouts must include stable empty placeholders from the start.
- Use Rails-native live behavior instead of a separate SPA.
- Formal accessibility compliance is out of scope, but basic usability quality is required.

## Implementation Checklist
- [x] Add stable image placeholder components with fixed aspect ratios.
- [x] Ensure placeholders can be replaced by real images without redesigning layout.
- [x] Add Stimulus behavior for mobile menu and small UI interactions.
- [x] Use Turbo Drive for fast navigation.
- [x] Use Turbo Frames for small admin/dashboard regions where useful.
- [x] Use Turbo Streams only where they improve status/update behavior.
- [x] Add CSS scroll snap where it improves mobile browsing.
- [x] Add readable contrast, visible focus states for auth/admin flows, and comfortable mobile tap targets.

## Acceptance Criteria
- [x] Empty image placeholders do not cause layout shift or awkward empty sections.
- [x] Real images can be added later without changing page structure.
- [x] Mobile navigation works smoothly.
- [x] UI does not overlap or overflow across common viewport sizes.
- [x] Admin/auth flows remain keyboard-safe and readable.

## Verification
- [x] Manually inspect image-placeholder behavior on mobile and desktop.
- [x] Run system tests or browser checks for menu and key UI interactions.

## Progress Notes
- Created from: website-builder design document.
- Started: reviewed the public homepage, admin dashboard, auth-adjacent password flow, Stimulus controller, Tailwind entrypoint, and available browser tooling.
- Completed: extracted stable reusable visual placeholders with fixed aspect ratios for public media/calendar regions.
- Completed: tightened the mobile menu Stimulus state with `aria-expanded`, added a mobile snap row where horizontal browsing helps, and added global focus/tap affordances.
- Completed: wrapped the admin status panel in a Turbo Frame; Turbo Streams were not added because no current public/admin status update benefits from streamed updates yet.
- Verified: ran focused homepage rendering tests successfully.
- Verified: rebuilt Tailwind successfully.
- Verified: ran the full Rails test suite successfully.
- Verified: ran a Playwright browser script for the mobile menu open/close flow and inspected refreshed mobile and desktop screenshots for placeholder fit and overlap.
