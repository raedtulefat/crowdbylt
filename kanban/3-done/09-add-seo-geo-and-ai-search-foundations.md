# Add SEO GEO And AI Search Foundations

## Goal
Implement standard SEO and AI-search visibility foundations for the homepage and legal pages.

## Context
- V1 generates only the homepage.
- Dedicated service/location pages are deferred.
- GEO/AEO should be treated as strong technical SEO, entity clarity, answer-friendly content, and honest structured data.

## Implementation Checklist
- [x] Add per-page title and meta description support.
- [x] Add canonical URL support.
- [x] Add Open Graph tags.
- [x] Add sitemap placeholder.
- [x] Add robots placeholder.
- [x] Ensure homepage uses clean semantic headings.
- [x] Add entity signals for brand, service area, business category, services, contact channels, and social profiles.
- [x] Add Organization/WebSite structured data where appropriate.
- [x] Add LocalBusiness structured data only when business details support it.
- [x] Add FAQ schema only when it matches visible content and current search guidance.
- [x] Avoid fake AI-only markup, keyword stuffing, or unproven required AI-search files.

## Acceptance Criteria
- [x] Public pages include useful metadata.
- [x] Homepage content is crawlable server-rendered HTML.
- [x] Structured data is valid and reflects visible content.
- [x] Service area and business offer are clear in page copy.
- [x] No dedicated service/location pages are introduced in v1.

## Verification
- [x] Run request/view tests for metadata presence.
- [x] Validate structured data manually or with an appropriate validator.
- [x] Check generated page source for crawlable content.

## Progress Notes
- Created from: website-builder design document.
- Started: reviewed current public pages, brand placeholders, footer/contact/social output, and routes.
- Completed: added reusable metadata helpers for page titles, descriptions, canonical URLs, and Open Graph tags.
- Completed: added public sitemap and robots placeholders, homepage Organization/WebSite/FAQ JSON-LD, and legal-page metadata.
- Completed: kept LocalBusiness schema out of the default homepage because the required business details are not configured yet.
- Verified: ran focused homepage, legal, and SEO controller tests successfully.
- Verified: parsed the homepage JSON-LD in tests to confirm structured data matches visible content.
- Verified: rebuilt Tailwind successfully.
- Verified: ran the full Rails test suite successfully.
