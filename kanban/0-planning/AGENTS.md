# AGENTS.md

These instructions apply to planning tickets in this directory.

Use this template when the user says something like:

> Let's add a ticket for this idea.

Your job is to turn the idea into a clear planning-phase ticket. Do not overbuild the ticket. Capture what is known, preserve what is uncertain, and make the next decision obvious.

Create new tickets in this planning directory unless the user explicitly asks for a different Kanban phase.

## Required Checklist Format

Planning tickets must be trackable. Any action, decision, acceptance criteria, verification step, or follow-up must use unchecked checklist syntax:

~~~md
- [ ] Example item.
~~~

Use unchecked checklist items in these sections whenever the section appears:

- Open Questions
- Implementation Checklist
- Acceptance Criteria
- Verification
- Progress Notes when the note represents a follow-up action

Do not write these sections as plain bullets unless the items are purely explanatory context. If a ticket is compact, it still needs unchecked checklist items for acceptance and verification.

## When To Add An ATTENTION Callout

If the idea is complex, vague, high-risk, or still needs product, design, or technical discussion, put this callout at the very top of the ticket:

~~~md
> [!ATTENTION]
> This ticket is a quick record of the idea, not an implementation-ready task.
> It needs to be fleshed out before work starts. Several concepts still need to be brainstormed, decided on, and written down.
~~~

Use the callout when any of these are true:

- The user gave only a rough idea.
- The implementation path is unclear.
- Multiple product decisions are still open.
- The work may need to be split into several tickets.
- The feature affects multiple systems or user workflows.
- Acceptance criteria would require guessing.
- The idea needs research, examples, design exploration, or architecture discussion first.

Do not use the callout for a small, clear task where scope, behavior, and verification are already obvious.

## Ticket Naming

Use a short action-oriented title:

~~~md
# Add Example Feature
~~~

Prefer names that start with verb:

- Add
- Build
- Create
- Design
- Explore
- Refine
- Document
- Investigate

If the idea is not implementation-ready, use a planning verb:

- Explore
- Define
- Design
- Investigate
- Plan

## Ticket Template

~~~md
# Ticket Title

> [!ATTENTION]
> This ticket is a quick record of the idea, not an implementation-ready task.
> It needs to be fleshed out before work starts. Several concepts still need to be brainstormed, decided on, and written down.

## Goal
Describe the outcome the user wants in one or two plain-English sentences.

## Idea Summary
Capture the idea as currently understood. Keep this faithful to what thes user asked for.

## Context
- Why this idea matters.
- What existing product, workflow, or code area it relates to.
- Any constraints, prior decisions, or dependencies already known.

## Scope
- What this ticket should cover.
- What a future agent should think about or define.

## Out Of Scope
- What should not be decided or built as part of this ticket.
- Any related ideas that should become separate tickets.

## Open Questions
- [ ] Question that must be answered before implementation.
- [ ] Product, design, data, or technical decision still needed.
- [ ] Dependency or risk that needs clarification.

## Proposed Implementation Notes
- Possible direction, if known.
- Relevant constraints or likely code areas.
- Avoid pretending uncertain decisions are final.

## Acceptance Criteria
- [ ] The idea has been clarified enough to become one or more implementation tickets.
- [ ] Major product and technical decisions are recorded.
- [ ] Open questions are answered or intentionally deferred.

## Verification
- [ ] Review the ticket with the user.
- [ ] Confirm whether this remains one ticket or should be split.
- [ ] Move implementation-ready work into todo only after scope is clear.

## Progress Notes
- Created from: user idea.
- Status: planning record.
~~~

## Clear Small-Task Template

Use this shorter version when the개 idea is already clear and does not need the ATTENTION callout:

~~~md
# Ticket Title

## Goal
Describe the desired outcome.

## Context
- Relevant background.
- Existing constraints.

## Scope
- What should be changed.

## Out Of Scope
- What should not be changed.

## Implementation Checklist
- [ ] Concrete build step.
- [ ] Concrete build step.

## Acceptance Criteria
- [ ] Observable done condition.
- [ ] Observable itemister condition.

## Verification
- [ ] Command, manual check, or review step.

## Progress Notes
- Created from: user idea.
~~~

## Agent Rules

- Create the ticket in the planning area unless the user explicitly says it is ready for todo.
- Do not silently turn a vague idea into a detailed implementation plan.
- Preserve uncertainty instead of guessing.
- Ask follow-up questions only if the ticket cannot be usefully recorded without them.
- If the idea clearly contains multiple independent workstreams, create one planning ticket that says it likely needs splitting, unless the user asked for multiple tickets.
- Keep wording plain and useful for the next agent.
- Do not mark checklist items complete when creating a new planning ticket.
```
