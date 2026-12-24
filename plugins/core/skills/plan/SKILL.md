---
name: plan
description: Turn explored notes into an approach with runnable acceptance criteria at .scratch/<slug>/plan.md. Use after exploring, or when the user asks for a plan, an approach, or a design for a change.
argument-hint: "Which task should be planned?"
---

# Plan

Decide the shape of the change, and write down what will prove it works.

**Size first.** No `notes.md`, the cause is already known, and the change fits in one or two files with no new interface → this is S tier. Say so in one line, create nothing, and stop: the fix needs no plan. Continue when `notes.md` exists, when the user asked for a plan in so many words, or when the change touches auth, money, a migration, or data deletion.

## 1. Read the map first

Read `.scratch/<slug>/notes.md`, unless this session wrote it and nothing changed it since. If it is missing, run `explore` — for a small task, reading the two files yourself is enough, but read them. Planning against a remembered codebase produces a plan that is internally consistent and wrong.

Answer the **Open questions** from the notes before writing the plan. Facts you can look up, look up. Decisions belong to the user: put each one to them with your recommended answer, and wait. If the decisions are load-bearing enough that the plan collapses when one flips, use `grill-me` instead of asking them one by one yourself.

## 2. Pick the smallest shape that works

Stop at the first option that holds:

1. Does this need to exist at all? Speculative need — say so and stop.
2. Does the repo already do this somewhere? Reuse it. This is what the **Reuse** section of the notes is for.
3. Does the standard library or the platform cover it?
4. Does an already-installed dependency cover it? Never add a new one for what a few lines can do.
5. Only then: the least code that works.

Write down the options you rejected and why, one line each. This is the section that stops a future session — or a future you — re-opening a settled question and burning an hour on it.

## 3. Make the acceptance criteria runnable

This is the load-bearing part of the whole workflow. Checking is not a phase that happens later; it is this list, written before the code, and `ship` executes it.

Every criterion has three parts: **claim — command — expected output**. Another person can run it without asking you what you meant:

- Good: `POST /orders with an expired token returns 401 and writes no row` — `npm test -- orders.auth` — `1 passed, 0 failed`
- Good: `/checkout at 375x812, light theme: no horizontal scroll` — `/prove-ui` — `scrollWidth <= innerWidth`
- Bad: "auth works correctly", "no regressions", "code is clean"
- Bad: `npm run lint passes` — lint is a proxy, not proof that the change works. It goes under **Checks**, and `ship` runs it anyway.

A claim with no command that can fail moves out of the list and into **Risks**, where its unverifiability is visible.

When the change takes input across a trust boundary — a request, an uploaded file, a queue message, an argument from another system — one criterion is a refusal case: the bad input, the command that sends it, and the refusal that comes back.

## 4. Order the steps so the repo is never broken

Each step should leave the repository in a state that builds and passes its checks. A plan whose step 3 is the first point at which anything runs is a plan with no resume point — and the context will run out at step 2.

## 5. Write the plan

One file, `.scratch/<slug>/plan.md`:

```markdown
# <task> — plan

Confirmed: <the date the user confirmed the criteria — step 6 writes this line, never earlier>

## Goal
What is true when this is done. One or two sentences.

## Approach
The chosen shape, in prose. Name each file that changes and what its change does.

## Acceptance criteria
- [ ] <claim> — `<command>` — <expected output>

## Checks
Copied from the notes: the test command, how to run one file or one test, the lint command, and the tests that cover this area.

## Steps
1. Ordered. Each leaves the repo building and green.

## Rejected
- Option — why not. One line each.

## Risks
- Risk — the signal that it went wrong, and the fallback.
- Each new dependency — its name and version, and why nothing already installed covers the job.

## Out of scope
What a reader would reasonably assume is included and is not.
```

**Write it for an agent.** `ship` reads this file and cannot ask you what you meant. Write in the strict register of ASD-STE100 Simplified Technical English: one instruction or one fact per sentence, 25 words max. Imperative for instructions. Active voice with a named actor. One term per concept, never a synonym for variety. Single plain verbs, not phrasal verbs. No semicolons. State every condition and scope limit. Hedge only when the doubt is real, once, and name what it rests on. Code, paths, commands, and quoted errors stay verbatim.

Keep it shorter than the diff it describes. A plan longer than its own implementation is a document that will be skimmed instead of followed.

## 6. Freeze it

Finish by showing the acceptance criteria and asking whether they are the right bar. When the user confirms, write `Confirmed: <today's date>` under the title. `ship` stops on a plan without that line, so never write it ahead of the answer.

Once `ship` starts, `plan.md` stops changing. Reality diverging from the plan is normal and gets recorded in `state.md` under **Deviations** — that way the plan stays a record of what was decided and why, rather than being quietly edited until it agrees with whatever was built.

Rewrite the plan only when the **Goal** or the acceptance criteria change. That is a new decision, so put it to the user. A rewrite voids what was recorded against the old bar: remove the `Confirmed:` line until the user confirms again, and in `state.md` clear **Criteria** and **Next**, set `Status: in progress`, and record the rewrite under **Deviations**.

Suggest `to-issues` when the work spans sessions or people. When a caller or user can observe the new behaviour, tell the user to type `/write-test-scenarios` before `/ship`: it turns these criteria into tests they review first. Always say so for auth, money, migrations, and data deletion. Only the user can start it.
