# Testing Guide: Symb Integration Phase 1

This document provides step-by-step instructions to verify the completed tasks related to the initial Symb integration (Phase 1).

---

## 1. Explore Symb Integration
*This ticket focused on research and initial documentation/setup.*

### Goal
Confirm that the environment is ready for Symb integration.

### Verification Steps
1.  **Check Project Structure**: Ensure the `kanban/` directory and all subdirectories are present.
2.  **Check Docs**: Verify that `docs/symb-integration.md` exists and contains the initial integration goals.
3.  **Result**: If the environment is structured and documentation is present, this task is verified.

---

location: /Users/raedtulefat/Code/ruby_gems/crowdbylt/kanban/3-done/1-explore-symb-integration.md
---

## 2. Implement Symb Discovery
*This ticket focused on establishing the discovery mechanism and default bridge configuration.*

### Goal
Verify that the system can discover a host `symb` checkout and configure the default Symb bridge URL.

### Verification Steps
1.  **Check Generated Config**: Run the installer in a host project that contains `symb/symb.sh`.
2.  **Expected Config**: Confirm the generated initializer stores the discovered Symb path and defaults the pi-coding base URL to the local Symb bridge.
3.  **Bridge Health**: Start Symb setup and confirm CrowdBylt's integration health check passes.
4.  **Result**: Discovery is verified only when CrowdBylt can reach the running Symb bridge.

---

location: /Users/raedtulefat/Code/ruby_gems/crowdbylt/kanban/3-done/2-implement-symb-discovery.md
---

## 3. Add AI Agent Bot Icon to UI
*This ticket focused on the visual interface and interaction loop.*

### Goal
Verify the visual icon, thinking state, and real bridge-backed response bubble.

### Verification Steps
1.  **Visibility**: Look for the bot icon in the bottom-right corner of the UI.
2.  **Interaction (Thinking State)**:
    - Click the icon.
    - **Observe**: The icon should spin, and a bubble saying `Thinking...` should appear.
3.  **Response (Idle State)**:
    - Wait for the Symb bridge health response.
    - **Observe**: The text should change to `I'm here and ready. How can I help you next?`.
4.  **Toggle**: Click the icon again to ensure the bubble closes.

---

location: /Users/raedtulefat/Code/ruby_gems/crowdbylt/kanban/3-done/3-add-ai-agent-bot-icon.md
---
