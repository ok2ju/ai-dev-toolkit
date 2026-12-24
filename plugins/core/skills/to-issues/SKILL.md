---
name: to-issues
description: Break a plan, spec, or PRD into independently-grabbable issues using tracer-bullet vertical slices. Use when user wants to convert a plan into issues, create implementation tickets, or break down work into issues.
---

# To Issues

Break a plan into independently-grabbable issues using vertical slices (tracer bullets).

Issues are markdown files in this repo, one per slice: `.scratch/<slug>/issues/<nn>-<short-name>.md`, numbered in dependency order. `<slug>` is the task whose `plan.md` is split. This skill publishes nothing to a remote tracker.

## Process

### 1. Explore the codebase (optional)

If you have not already explored the codebase, do so to understand the current state of the code. Issue titles and descriptions should use the project's domain glossary vocabulary, and respect ADRs in the area you're touching.

### 2. Draft vertical slices

Break the plan into **tracer bullet** issues. Each issue is a thin vertical slice that cuts through ALL integration layers end-to-end, NOT a horizontal slice of one layer.

Slices may be 'HITL' or 'AFK'. HITL slices require human interaction, such as an architectural decision or a design review. AFK slices can be implemented and merged without human interaction. Prefer AFK over HITL where possible.

<vertical-slice-rules>
- Each slice delivers a narrow but COMPLETE path through every layer (schema, API, UI, tests)
- A completed slice is demoable or checkable on its own
- Prefer many thin slices over few thick ones
</vertical-slice-rules>

### 3. Quiz the user

Present the proposed breakdown as a numbered list. For each slice, show:

- **Title**: short descriptive name
- **Type**: HITL / AFK
- **Blocked by**: which other slices (if any) must complete first
- **User stories covered**: which user stories this addresses (if the source material has them)

Ask the user:

- Does the granularity feel right? (too coarse / too fine)
- Are the dependency relationships correct?
- Should any slices be merged or split further?
- Are the correct slices marked as HITL and AFK?

Iterate until the user approves the breakdown.

### 4. Write the issue files

For each approved slice, write one file from the template below. Write them in dependency order, blockers first, so **Blocked by** names real files. The `Confirmed:` line records the approval from step 3: `ship` stops on an issue without it, so never write it for a breakdown the user has not approved.

<issue-template>
Confirmed: <today's date>

## Parent

`../plan.md`, or the issue this one was split from.

## What to build

A concise description of this vertical slice. Describe the end-to-end behavior, not layer-by-layer implementation.

Avoid specific file paths or code snippets — they go stale fast. Exception: if a prototype produced a snippet that encodes a decision more precisely than prose can (state machine, reducer, schema, type shape), inline it here and note briefly that it came from a prototype. Trim to the decision-rich parts — not a working demo, just the important bits.

## Acceptance criteria

- [ ] <claim> — `<command>` — <expected output>

The contract is the one in `plan`: a claim with no command that can fail is not a criterion. Take them from the plan's acceptance criteria. Each plan criterion lands in exactly one issue.

## Blocked by

- The file name of each blocking issue

Or "None - can start immediately" if no blockers.

</issue-template>

Do not edit `plan.md` or a parent issue.

Then tell the user how to build one: `/ship .scratch/<slug>/issues/<nn>-<name>.md`. `ship` keeps that issue's state in `<nn>-<name>.state.md` beside it.