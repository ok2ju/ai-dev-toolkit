---
name: prove-ui
description: Prove a UI claim against the running app in a real browser — layout, visibility, spacing, color, contrast, responsive behaviour, dark mode — by measuring the DOM and computed styles, with a screenshot per claim as evidence. Use when the user says "prove the UI", "check it renders", "check it on mobile", "verify the layout", "does this look right", when a plan criterion is a UI check, or before calling a UI change done.
argument-hint: "What UI claim should be proven, and at which URL?"
---

Prove the UI claim in `$ARGUMENTS`. If no claim is given, take the last UI change this session called done. If there is none, ask for one.

This skill proves; it does not fix. If a claim fails, report it and offer the fix. Change code only when the user asks.

The rules of `prove-it` apply here: a check that cannot fail proves nothing, and a self-report is not proof. A model looking at a screenshot and saying "looks right" is a self-report.

## 1. Pin each claim as a measurement

Rewrite the claim as one or more specs. Each spec names where, in what state, what to measure, and what value means false:

```
C1: route=/checkout viewport=375x812 theme=light setup=none
    assert=no horizontal scroll: scrollWidth <= innerWidth
    fails when=scrollWidth > innerWidth
```

- "Works on mobile" becomes specs at `375x812`. Add `768x1024` only when the claim names tablet.
- "Dark mode works" becomes specs with `theme=dark` and a measurable property: contrast ratio, a computed color token.
- A Figma reference becomes checkpoints read from the design: spacing, font size, color. Each checkpoint is one computed-style assertion. Never "matches Figma".
- A part that has no measurable form ("feels balanced") stays in the list as `cannot prove here`. The screenshot goes to the human.

Show the specs to the user only when a reading is ambiguous. Otherwise proceed.

## 2. Find the running app

Take the URL from `$ARGUMENTS`, then `.scratch/<slug>/notes.md`, then the project `CLAUDE.md`. Check it responds: `curl -sS -o /dev/null -w '%{http_code}' <url>`.

No response? Stop. Name the URL and the dev command from `package.json` or `CLAUDE.md`, and ask the user to start it. Do not start it yourself: the sandbox cannot see or stop a server started by another command.

`--base <url>` in the arguments names a second running build, such as a preview deploy of `main`. It gives a before/after screenshot pair. It is evidence only.

A route behind a login: ask the user to log in or to give a test-account path. Never pass a credential to the agent.

## 3. Send the specs to ui-checker

Spawn the `ui-checker` agent. One agent takes at most 10 specs: every screenshot it saves also lands in its context. More than 10 → split them into groups of up to 10, specs with the same route and viewport together, and spawn one agent per group in one message. Give each the base URL, the comparison URL if any, its numbered specs, and the output dir:

- `.scratch/<slug>/ui/` when a task slug exists.
- The scratchpad directory otherwise.

The agent works in its own context, so the screenshots never enter this conversation. Do not open them here unless the user asks.

## 4. Report

One verdict per spec, from the agent's lines:

- **Proven** — the decisive values, and the screenshot path.
- **Not proven** — the measured values, the expected values, and the screenshot path.
- **Cannot prove here** — what is missing, and the screenshot path for the human to judge.

Then:

- The path of `checks.md`, which replays every check.
- Console errors the agent saw.
- One line on what the checks do **not** cover: other routes, viewports, browsers, data states.

When the claim is worth guarding later and the project has `@playwright/test`, suggest turning the specs into a committed test. Commit only if the user agrees.
