# Add Booking Contact Social And Legal Placeholders

## Goal
Add the non-functional consultation, contact, social, privacy, and terms surfaces required for a professional v1 site.

## Context
- Booking is a visual placeholder only.
- Contact uses visible CTAs/placeholders only; no form or data collection.
- Social URLs come from placeholders/config and empty values should hide links.
- Privacy and terms pages are placeholders requiring owner review.

## Implementation Checklist
- [x] Add consultation CTA elements with analytics-ready data attributes.
- [x] Add a polished appointment/calendar placeholder section that does not submit data.
- [x] Add public business email and phone placeholders.
- [x] Add optional address/service-area display.
- [x] Add social link placeholders for LinkedIn, Instagram, Facebook, X/Twitter, YouTube, TikTok, GitHub, and Google Business Profile.
- [x] Hide social links with empty values.
- [x] Add placeholder privacy page.
- [x] Add placeholder terms page.
- [x] Link legal pages and contact/social placeholders from the footer.

## Acceptance Criteria
- [x] Booking/contact actions do not create records, submit forms, or pretend to schedule anything.
- [x] Footer renders public contact information when configured.
- [x] Empty social links are hidden.
- [x] Filled social links are visible.
- [x] Legal placeholder pages are reachable and clearly require owner review before production.

## Verification
- [x] Run request tests for privacy and terms pages.
- [x] Run UI checks for empty and filled social link states.
- [x] Manually click booking/contact CTAs and confirm no submission occurs.

## Progress Notes
- Created from: website-builder design document.
- Started: reviewed template brand placeholders, public footer, current homepage CTA surfaces, and routing.
- Completed: added placeholder config for address and social URLs, helper logic to hide empty/custom social values, legal placeholder pages, and footer links.
- Completed: added analytics-ready CTA attributes to consultation entry points and kept booking/contact actions as anchor or mail links only.
- Verified: ran focused homepage and legal controller tests successfully.
- Verified: ran a Playwright browser script against the local app and confirmed booking/contact CTA clicks produced no non-GET requests.
- Verified: rebuilt Tailwind successfully.
- Verified: ran the full Rails test suite successfully.
