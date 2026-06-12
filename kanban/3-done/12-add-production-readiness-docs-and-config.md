# Add Production Readiness Docs And Config

## Goal
Document and configure the lightweight production requirements for the template app.

## Context
- Provider-specific deployment is deferred.
- Production basics still affect secrets, environment variables, database setup, assets, backups, HTTPS, and health checks.

## Implementation Checklist
- [x] Document required environment variables.
- [x] Document PostgreSQL production database expectations.
- [x] Document HTTPS requirement.
- [x] Document secret key handling through Rails credentials/environment.
- [x] Confirm asset precompile works.
- [x] Document database backup expectation.
- [x] Confirm health check route exists and is suitable for uptime checks.
- [x] Document that provider-specific deployment steps are out of scope.
- [x] Document CrowdBylt local-path development dependency and future packaging deferral.

## Acceptance Criteria
- [x] A developer can identify all required production configuration values.
- [x] The app has a health endpoint.
- [x] Assets can be precompiled.
- [x] Secrets are not stored in the TUI config.
- [x] Deployment-provider details are not hardcoded into the app.

## Verification
- [x] Run asset precompile.
- [x] Run the test suite with production-like required configuration documented or stubbed.

## Progress Notes
- Created from: website-builder design document.
- Started: reviewed production database, deployment, secrets, Docker asset precompile, and health check configuration.
- Completed: documented production runtime requirements, PostgreSQL expectations, HTTPS, secret handling, backups, health checks, provider-neutral deployment scope, and the deferred CrowdBylt packaging work.
- Completed: exposed the production database password in deployment secrets and made host, port, and username configurable through environment variables.
- Verified: ran `RAILS_ENV=production SECRET_KEY_BASE_DUMMY=1 bin/rails assets:precompile` successfully.
- Verified: ran `bin/rails test` successfully with 44 runs, 292 assertions, 0 failures, 0 errors, and 0 skips.
