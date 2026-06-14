# Implement Symb Container Discovery and Configuration

## Goal
Update the `crowdbylt` installer and configuration to discover the Symb checkout and store the default bridge connection details.

## Context
- This is the implementation phase of the discovery plan established in `1-explore-symb-integration.md`.
- The gem needs to know how to find the Symb bridge in the host's environment.

## Scope
- [x] Update `InstallGenerator` to include discovery logic or a way to input container details.
- [x] Update `Configuration` and/or environment variable handling to store discovered details.
- [x] Ensure the initializer can load these settings.

## Out Of Scope
- Implementing the UI bot icon (this is a separate ticket).
- Full automation of the entire developer workflow.

## Implementation Checklist
- [x] Modify `lib/generators/crowdbylt/install_generator.rb` to add discovery capability.
- [x] Update `lib/crowdbylt/configuration.rb` to support new symp-related settings if needed.
- [x] Verify that the generator correctly identifies a container in a local test environment.

## Acceptance Criteria
- [x] The `install_generator` can successfully discover/record the Symb path and default bridge URL.
- [x] Configuration is correctly loaded and accessible within the gem.

## Verification
- [x] Run the generator in a test environment with a dummy/real container and verify config.
- [x] Check that the configuration can be accessed via `Crowdbylt.configure`.

## Progress Notes
- Started: moved from todo to in-progress.
- Completed: investigation phase finished; plan is documented.
- Verified: next steps defined in implementation tickets.
- Completed: added option to generator and updated configuration/template for symb_path and bridge URL.
- Verified: bridge health still requires a running Symb setup in the host project.
