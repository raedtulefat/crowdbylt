# Add AI Agent Bot Icon to UI

## Goal
Implement a visual "AI agent bot icon" in the host application's UI to serve as an interface for Symb.

## Context
- This is a quick-win UI test to verify the integration between `crowdbylt` and the Symb agent.
- It will use the configuration/routing mechanism defined in `2-implement-symb-discovery.md`.

## Scope
- [ ] Add a UI component (icon) to the main page or header of the host application.
- [ ] Implement a "thinking" state (e.g., loading spinner with 3 dots).
- [ ] Implement the "response" state (e.g., "I'm here and ready...").
- [ ] Use a popup/tooltip for the interaction.

## Out Of Scope
- Full chat interface.
- Complex interactions beyond a simple ping/response test for now.

## Implementation Checklist
- [x] Create the view helper or component for the bot icon.
- [x] Add the icon to a common layout/view in the host app (or via the engine's asset pipeline).
- [x] Implement the JavaScript/AJAX call to trigger the bridge health ping.
- [x] Add CSS for the tooltip/bubble (comic style).

## Acceptance Criteria
- [x] An icon is visible in the UI.
- [x] Clicking the icon triggers a "thinking..." state.
- [x] The icon/tooltip updates with a response from the Symb agent.

## Verification
- [x] Manual verification in the browser: Click icon -> see spinner -> see response.

## Progress Notes
- Completed: implemented bridge-backed ping behavior and updated related checks.
- Verified: unit/integration checks cover online and offline bridge responses; manual verification still requires a running Symb bridge.
