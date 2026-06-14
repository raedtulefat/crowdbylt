---
name: kanban-go
description: Use this skill when the user asks to execute Kanban work, pick up the next ticket, complete an in-progress ticket, implement a ticket, verify it, update its checklist, move completed Kanban work to done, or keep processing actionable tickets one after another. This skill means "go do the Kanban task"; it is not specific to the Go programming language.
---

# Kanban Go

## Overview

Use this skill to take Kanban work from selected or next actionable tickets through implementation, verification, progress updates, and completion. Prefer existing project conventions for board columns, ticket templates, testing, commits, and status movement.

**Note: The presence of this skill in the agent's context constitutes an invocation. Unless a specific ticket is named, the agent should immediately proceed to Step 1 (Select the ticket) without waiting for further confirmation.**

Default behavior:
- If the user names a specific ticket, complete only that ticket unless they explicitly ask to continue.
- If the user invokes the skill without naming a ticket, immediately begin the execution workflow by inspecting the board and processing actionable tickets.
- After each ticket is completed, provide a concise summary of the work done and its status before proceeding to the next.
- Treat each ticket as its own scoped implementation pass: select, read, implement, verify, update, complete, then move to the next ticket.

## Execution Workflow

1. Select the ticket:
   - If the user names a ticket, use that ticket.
   - If the user invokes the skill without naming a ticket, inspect the board and choose in this order: in-progress unblocked work, highest-priority todo work, then planning/backlog work that is ready.
   - Do not start blocked or ambiguous work without first resolving the blocker from repo context or asking a focused question.

2. Read before changing:
   - Read the ticket, nearby related tickets, local agent instructions, relevant docs, and the code touched by the ticket.
   - Identify the goal, acceptance criteria, implementation checklist, verification expectations, and any board-specific status rules.
   - Preserve user-authored ticket text and existing progress notes.

3. Mark progress:
   - Move or mark the ticket in progress only when the board convention clearly supports that transition.
   - If the repo has no status convention, update only the ticket checklist/progress notes.
   - Do not move unrelated tickets unless dependency cleanup is necessary and obvious.

4. Implement:
   - Keep changes scoped to the ticket's goal and acceptance criteria.
   - Prefer existing code patterns, local helpers, and project architecture.
   - Update the ticket checklist as concrete work is completed.
   - If new scope appears, create or recommend follow-up tickets instead of expanding the current ticket silently.

5. Verify:
   - Run the smallest relevant checks that prove the ticket is complete.
   - Prefer ticket-specified verification; otherwise infer from the codebase's normal test/check commands.
   - Record verification results in the ticket, including skipped checks and why they were skipped.

6. Complete:
   - Move or mark the ticket done only after implementation, acceptance criteria, and relevant verification are complete.
   - If verification fails, leave the ticket in progress with a clear progress note and next action.
   - If the user requested a commit, stage and commit only the files changed for this ticket, using the repo's commit conventions.
   - If the user did not name a specific ticket and no stop condition occurred, provide a summary of what was completed and then return to step 1 and select the next actionable ticket.

## Stop Conditions

When running unnamed/default Kanban work, keep going ticket-by-ticket until one of these happens:

- No in-progress, todo, or ready planning/backlog tickets remain.
- The next ticket is blocked, ambiguous, or conflicts with another active ticket.
- Verification fails for the current ticket.
- The current ticket reveals scope that would require expanding beyond its acceptance criteria.
- The user interrupts, redirects, or asks to stop.
- Continuing would mix unrelated risky refactors into the same working state without a clean verification point.

## Board Defaults

When no local convention exists, assume ordered columns equivalent to:

1. planning/backlog
2. todo
3. in-progress
4. done

Use the repository's actual names, numeric prefixes, spelling, and directory structure when present. Do not rename or normalize an existing board just to match these defaults.

## Completion Standard

A ticket is done only when all of the following are true:

- The implemented behavior satisfies the ticket goal.
- Acceptance criteria are checked off or clearly addressed.
- Relevant tests/checks/manual verification have passed or are documented as not runnable.
- The ticket progress notes explain what changed at a useful level.
- No unrelated changes were reverted or mixed into the ticket.

## Progress Note Pattern

Use concise notes like:

```markdown
## Progress Notes
- Started: inspected current behavior and identified implementation surface.
- Completed: implemented the requested behavior and updated related checks.
- Verified: ran the relevant test/check command successfully.
```

If the ticket already has a progress section, append to it instead of replacing it.

## When to Stop and Ask

Ask a focused question only when:

- The selected ticket conflicts with another active ticket.
- Acceptance criteria are mutually incompatible.
- Multiple implementation paths would create meaningfully different product behavior.
- Required credentials, services, or unavailable dependencies block verification.

Do not ask questions that can be answered by reading the repo.
