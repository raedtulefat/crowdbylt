---
name: kanban-tickets-workflow
description: Use this skill when the user asks to create, split, sequence, groom, prioritize, rewrite, or maintain Kanban tickets in a repository. This includes turning a feature request, product plan, design document, or implementation spec into Markdown tickets, creating a Kanban folder structure when one does not exist, organizing tickets into planning/backlog/todo/in-progress/done columns, updating ticket checklists, and preserving an existing project-specific Kanban convention.
---

# Kanban Tickets Workflow

## Overview

Use this skill to create and maintain concise Markdown Kanban tickets that another agent or engineer can execute without inventing the next step. Prefer the repository's existing board layout and ticket style; when no Kanban board exists, create a default folder structure and populate it with numbered Markdown tickets.

## Workflow

1. Discover the board:
   - Look for local instructions first, including project agent instructions, README material, docs, and existing Kanban folders.
   - Preserve existing column names, numbering, spelling, and ticket format.
   - If no Kanban board exists, create one at the workspace root unless local instructions point elsewhere.
   - If no convention exists, use ordered columns equivalent to planning/backlog, todo, in-progress, and done.

2. Clarify the work:
   - Read the user's request, shared design document, nearby planning docs, or relevant code.
   - Separate implementation work from research, design, testing, and cleanup.
   - Do not create tickets for vague work until the ticket can state a concrete goal and acceptance criteria.

3. Create or update tickets:
   - Keep tickets small enough to complete in one focused implementation pass.
   - Make dependencies explicit through ordering, ticket titles, or short "blocked by" notes.
   - Avoid duplicating existing tickets; update or extend them after reading their content.
   - Never overwrite user-authored ticket details without preserving intent.

4. Sequence the board:
   - Put discovery/design tasks before implementation tasks when they affect technical decisions.
   - Put shared infrastructure and API/schema work before UI or integration work that depends on it.
   - Put verification, docs, migration, or cleanup work after the behavior they validate.
   - If a ticket is already in progress, do not reorder it unless the user asks or it is clearly blocked.

## Default Board Structure

When the workspace has no Kanban board or local convention, create this structure:

```text
kanban/
  0-planning/
  1-todo/
  2-in-progress/
  3-done/
```

Default placement rules:

- Put generated implementation tickets in `1-todo`.
- Put design clarification, architecture, research, or decomposition tickets in `0-planning`.
- Leave `2-in-progress` empty unless the user explicitly asks to start work immediately.
- Leave `3-done` empty unless the repo already proves the work is complete.
- Number generated tickets with a stable numeric prefix in dependency order, such as `1-add-core-model.md`, `2-build-settings-ui.md`, and `3-add-verification.md`.

If a repo already has a board, follow its folder names and numbering instead of creating a second board.

### Planning Lane Instruction Bootstrap

When creating the default Kanban board because no board exists, also create `kanban/0-planning/AGENTS.md` with the exact content below. This file gives future agents planning-ticket rules for the planning lane.

Do not create this file when following an existing board convention. Do not overwrite or modify an existing planning-lane instruction file.

```markdown
# AGENTS.md

These instructions apply to planning tickets in this directory.

Use this template when the user says something like:

> Let's add a ticket for this idea.

Your job is to turn the idea into a clear planning-phase ticket. Do not overbuild the ticket. Capture what is known, preserve what is uncertain, and make the next decision obvious.

Create new tickets in this planning directory unless the user explicitly asks for a different Kanban phase.

## Required Checklist Format

Planning tickets must be trackable. Any action, decision, acceptance condition, verification step, or follow-up must use unchecked checklist syntax:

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

Prefer names that start with a verb:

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
- [ ] Observable done condition.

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

## Design Document Conversion

When the user shares a design document and asks for Kanban tickets:

- Read the whole design first, then identify epics, dependencies, implementation surfaces, and validation needs.
- Create tickets that are independently executable but still dependency-ordered.
- Prefer one ticket per coherent implementation outcome, not one ticket per paragraph.
- Include setup, infrastructure, data model, UI, integration, persistence, error handling, and verification tickets when the design implies them.
- Add planning tickets only for unresolved decisions that block implementation.
- Add a final verification or acceptance-pass ticket when the document defines end-to-end success criteria.

## Ticket Format

Default to this compact Markdown structure when the repo has no stronger template:

```markdown
# Imperative Ticket Title

## Goal
One or two sentences describing the user-visible or engineering outcome.

## Context
- Relevant constraints, existing behavior, or dependency notes.

## Implementation Checklist
- [ ] Concrete implementation step.
- [ ] Concrete implementation step.

## Acceptance Criteria
- [ ] Observable behavior or state that proves completion.
- [ ] Required compatibility, migration, or no-regression condition.

## Verification
- [ ] Specific test, check, or manual validation to run.

## Progress Notes
- Created from: short source/request note.
```

## Quality Rules

- Use imperative titles: "Add...", "Fix...", "Refactor...", "Document...", "Verify...".
- Keep each checklist item action-oriented and verifiable.
- Prefer fewer, complete tickets over many thin cards that require hidden context.
- Include file or symbol names only when they materially reduce ambiguity.
- Mark assumptions explicitly when they are required for execution.
- If tests cannot be known yet, list the expected verification category instead of inventing a command.
- Do not move work to done as part of ticket creation unless the repo already proves it is complete.

## Common Requests

- "Create tickets for this plan": produce an ordered set of tickets in the appropriate planning or todo column.
- "Break this down": split large work into dependency-ordered tickets with clear acceptance criteria.
- "Groom the board": remove duplicates, clarify vague cards, surface blocked work, and preserve user intent.
- "Prioritize the next work": rank tickets by dependency, risk reduction, and user-visible value.
- "Update ticket status": read the ticket first, adjust checklists/progress notes, and move only according to the board convention.
