# Create Rails Template Foundation

## Goal
Create or confirm the base Rails template app foundation that all later website-builder work depends on.

## Context
- The design requires an already-created Rails template app, not a TUI-generated app.
- Use Rails 8.0.5 unless a newer stable Rails 8.x release is current when implementation starts.
- Use PostgreSQL, Devise, Hotwire, Stimulus, Importmap, Tailwind CSS v4 through `tailwindcss-rails`, Puma, and Rails tests.
- The workspace currently contains planning documents only, so this is the first implementation dependency.

## Implementation Checklist
- [x] Create or confirm a Rails 8.x app structure in the project.
- [x] Configure PostgreSQL for development, test, and production.
- [x] Install and configure Devise.
- [x] Install and configure Turbo, Stimulus, Importmap, and Tailwind CSS v4 through the Rails Tailwind gem.
- [x] Keep the JavaScript stack Rails-native unless a concrete requirement forces a heavier frontend build tool.
- [x] Add a basic health check route and confirm the default Rails app boots.
- [x] Add placeholder brand constants/content using the agreed placeholder contract.

## Acceptance Criteria
- [x] The app boots locally.
- [x] Database configuration targets PostgreSQL.
- [x] Tailwind styles compile through the Rails Tailwind integration.
- [x] Turbo and Stimulus are available to Rails views.
- [x] The app contains template placeholders for later TUI replacement.

## Verification
- [x] Run the Rails test suite.
- [x] Run database setup in development and test.
- [x] Start the Rails server and confirm the health check responds.

## Progress Notes
- Created from: website-builder design document.
- Started: created the Rails foundation using Rails 8.0.5 after confirming Rails 8.1.3 requires a newer Ruby parser/runtime than the local Ruby 3.3 setup supports.
- Completed: configured PostgreSQL, Devise, Importmap, Turbo, Stimulus, Tailwind CSS v4 through the Rails Tailwind gem, a boot-only health endpoint, and placeholder brand content for later TUI replacement.
- Verified: Tailwind compiled successfully, Rails loaded on 8.0.5, routes exposed the root and health endpoints, and the local server returned `ok` from the health endpoint.
- Blocked: database setup and the Rails test suite cannot complete because local PostgreSQL prompts for a password for the current OS user and no database credentials are available in the workspace environment.
- Next action: provide working local PostgreSQL credentials or update the local PostgreSQL role authentication, then rerun database setup and the Rails test suite before moving this ticket to done.
- Retried: attempted database setup and the Rails test suite with the placeholder password value from the chat, but PostgreSQL rejected it with `password authentication failed`; the actual working password is still needed in this execution environment.
- Retried: attempted database setup and the Rails test suite without an explicit password after user-side verification, but PostgreSQL still rejected the connection with `no password supplied` in this execution environment.
- Verified: user ran database setup and the Rails test suite successfully; test output reported 4 runs, 13 assertions, 0 failures, 0 errors, and 0 skips.
