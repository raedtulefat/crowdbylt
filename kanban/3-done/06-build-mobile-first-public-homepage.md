# Build Mobile-First Public Homepage

## Goal
Build the complete public landing page for the local website-building business.

## Context
- The default brand is `Custom Domain`.
- The target audience is local service businesses.
- The site should focus on consultation, not pricing.
- The homepage must be mobile-first, polished, responsive, visual, and image-ready.

## Implementation Checklist
- [x] Build a sticky mobile-friendly header with brand, navigation, CTA, and mobile menu.
- [x] Build a hero section with headline, supporting copy, consultation CTA, secondary CTA, and large image placeholder.
- [x] Add a trust strip.
- [x] Add problem/solution content with image placeholder.
- [x] Add services overview content.
- [x] Add process steps: Discover, Design, Build, Launch, Improve.
- [x] Add self-building differentiator copy without exposing CrowdBylt or roadmap content.
- [x] Add local-business fit section with service-area placeholder.
- [x] Add FAQ content.
- [x] Add final consultation CTA and footer.
- [x] Use Tailwind and Rails partials/components in a maintainable structure.

## Acceptance Criteria
- [x] The homepage feels complete, modern, and professional on mobile.
- [x] The homepage remains responsive on tablet and desktop.
- [x] The first viewport clearly communicates the business and offer.
- [x] No pricing/packages appear in v1.
- [x] CrowdBylt/ticket details are not exposed publicly.

## Verification
- [x] Run homepage rendering tests.
- [x] Manually inspect mobile, tablet, and desktop viewport behavior.

## Progress Notes
- Created from: website-builder design document.
- Started: inspected the active homepage ticket, existing layout, public view tests, and responsive surface.
- Completed: implemented the public landing page with a sticky responsive header, mobile menu controller, image-ready visual panels, consultation CTAs, service/process/FAQ sections, local fit copy, and footer placeholders.
- Completed: added homepage rendering coverage for required public sections and protection against public pricing/internal build-tool language.
- Verified: ran focused homepage tests successfully.
- Verified: rebuilt Tailwind successfully.
- Verified: ran the full Rails test suite successfully.
- Verified: started the app locally, captured mobile, tablet, and desktop screenshots with Playwright, and inspected the first viewport/responsive layout for fit and overlap.
