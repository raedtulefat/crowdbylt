# Build Template Customization TUI

## Goal
Build the Ruby terminal wizard that customizes a fresh template app by replacing approved placeholders.

## Context
- The TUI does not create the Rails app.
- It runs after template files exist and before the admin bootstrap migration has been applied.
- It asks setup questions, supports back/restart, shows a final summary, writes YAML config, and performs allowlisted replacements.
- If a YAML config exists, it can load or prefill setup values.

## Implementation Checklist
- [x] Add Ruby CLI entrypoint for the setup wizard.
- [x] Add `tty-prompt`, `tty-box`, and `tty-screen` dependencies.
- [x] Ask for app display name, brand name, tagline, admin email, domain, public email, phone, service area, optional address, and social URLs.
- [x] Support going back one question.
- [x] Support restarting the wizard.
- [x] Validate email, URL, domain, and required text fields where reasonable.
- [x] Show a final summary before applying changes.
- [x] Ask for confirmation before applying replacements.
- [x] Warn when placeholders appear missing or already replaced.
- [x] Allow the user to continue after the warning.
- [x] Replace placeholders only in an explicit allowlist of files.
- [x] Update the admin email inside the admin bootstrap migration.
- [x] Write a human-editable YAML config without passwords or secrets.
- [x] Offer to load/prefill from existing YAML config.

## Acceptance Criteria
- [x] TUI can complete setup from manual answers.
- [x] TUI can complete setup from an existing YAML config.
- [x] TUI writes no passwords or secrets to the config.
- [x] TUI does not replace text outside the allowlist.
- [x] TUI updates the admin email before migrations run.
- [x] TUI shows a clear final summary before changes are applied.

## Verification
- [x] Run CLI tests for validation, navigation, summary, config read/write, and replacement behavior.
- [x] Run a dry setup on a fresh template copy and inspect replacement results.

## Progress Notes
- Created from: website-builder design document.
- Started: inspected the TUI ticket, design document requirements, current placeholders, admin bootstrap migration, and staged baseline state.
- Completed: added TTY dependencies, a Ruby setup CLI, a tested wizard, validation, YAML config read/write, missing-placeholder warnings, and allowlisted replacement logic.
- Completed: changed address/social template defaults to explicit placeholders so the wizard can replace or blank them while the public UI still hides placeholder values.
- Verified: ran focused TUI tests covering validation, back, restart, config prefill, safe YAML writing, allowlisted replacement, and missing-placeholder reporting.
- Verified: checked CLI syntax successfully.
- Verified: ran a dry setup against a temporary template copy and confirmed the admin migration was updated, config was written, and no password/secret key was written.
- Verified: ran the full Rails test suite successfully.
