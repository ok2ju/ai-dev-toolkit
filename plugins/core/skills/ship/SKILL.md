---
name: ship
description: Build what plan.md describes, check it against the plan's acceptance criteria, and keep .scratch/<slug>/state.md current. Use when the user says ship it, implement the plan, or continue an in-progress task.
argument-hint: "Which task or step should be built?"
---

# Ship

Build the plan, one step at a time, and prove it against the criteria the plan already committed to.

## 1. Load the state

Read `.scratch/<slug>/state.md`, then `plan.md`. Skip a read when this session wrote the file and nothing changed it since. The check commands are in the plan's **Checks**. Where state and plan disagree, **state wins** — it is the newer truth.

The plan is the gate. Stop, and say which of these it was:

- No `plan.md` → `plan` comes first. An S-tier fix needs no `ship` at all.
- `plan.md` has no `Confirmed:` line, or no **Checks** section → show the acceptance criteria and send the user back to `plan`. Nobody agreed to a bar that was never confirmed.
- `state.md` says `Status: done` → the task shipped. Continue only when the user names new work for it, or says the code changed since: then go to step 4 and run every criterion again.

An issue file from `to-issues` is a plan too. When the argument names `.scratch/<slug>/issues/<nn>-<name>.md`, build that file. Its state file is `<nn>-<name>.state.md` beside it, and its **Checks** are the ones in `.scratch/<slug>/plan.md`. Every rule here holds for that pair.

No `state.md` yet? Create it before writing any code, with **Next** pointing at step 1. A state file created at the end of the work is a state file that never gets created, because the run that needed it is the run that was interrupted.

**Acceptance tests.** When `.scratch/<slug>/tests.md` has a block for this task or issue, its folder is the agreed bar and you never change it:

- `git log -1 --format=%h -- <folder>` prints nothing, or `git status --porcelain -- <folder>` prints something → the tests are not committed. Stop and ask the user to review and commit them.
- Otherwise record that SHA in `state.md` once, before any code. Do not read it again later: a later commit to the folder would move the baseline and hide the edit.

No block → skip every acceptance-test rule below. One exception: the plan touches auth, money, a migration, or data deletion. Stop and ask once whether the user wants `/write-test-scenarios` first. Record the answer under **Deviations** and do not ask again.

## 2. Build one step, then check it

Work the plan's **Steps** in order. After each step, run the tests that cover the files the step changed, as the plan's **Checks** names them. No narrower command exists → run the test command. Do not stack three steps and then debug the pile — the whole point of ordered steps is that a failure has one obvious cause. The full suite and lint run once, in step 4.

Run the acceptance tests after each step too, with the command in `tests.md`. Guards and every test whose **Green at** step is done must pass. A test due at a later step may stay red, also when the regular suite picks it up. That is not a broken step.

The same check fails three times in a row → stop fixing. Record it under **Blocked** with the deciding output line and put it to the user. A fourth attempt at the same failure is a guess.

Keep each step to a commit-sized unit of work.

## 3. Update state.md after every step

Before starting the next step, not at the end of the session:

```markdown
# <task> — state

Updated: <today's date>  |  Plan: ./plan.md  |  Status: in progress
Acceptance tests: <folder> @ <sha>   (only when tests.md has a block)

## Done
- Step 1 — <commit sha, or "uncommitted">

## Next
The single next action, concrete enough for a cold start.

## Blocked
What is stopping it and who can unblock it. "Nothing" is a valid entry.

## Deviations from plan
- What changed, and why.

## Criteria
- [x] Criterion — the command, and the deciding output line.
```

**Next** is the field that matters. Write it so a fresh session with no memory of this conversation can act on it without re-deriving anything.

**Write it for an agent.** The next `ship` run reads this file and cannot ask you what you meant. Write in the strict register of ASD-STE100 Simplified Technical English: one instruction or one fact per sentence, 25 words max. Imperative for instructions. Active voice with a named actor. One term per concept, never a synonym for variety. Single plain verbs, not phrasal verbs. No semicolons. State every condition and scope limit. Hedge only when the doubt is real, once, and name what it rests on. Code, paths, commands, and quoted errors stay verbatim.

## 4. Check against the criteria, not against your impression

First run the full test suite and the lint command from **Checks**, once.

Then walk the plan's **Acceptance criteria** one at a time. For each: run its command, and record the deciding output line in `state.md` — the line, not the log.

- Never tick a box you did not run. A ticked box is a claim that someone else will rely on.
- A criterion that turns out to be unrunnable stays unticked and gets a note saying why.
- A failing criterion is a result, not an embarrassment. Report it with the output.
- An edit to the code after a tick voids the tick. Untick it, set `Status: in progress`, and run the check again. A fix that follows a review counts.

With acceptance tests, check the bar itself first: `git diff <sha> -- <folder>` and `git status --porcelain -- <folder>` must both print nothing. Record the result as its own line under **Criteria**: `Acceptance tests unchanged since <sha>`. Any output → the results prove nothing. Show it to the user and stop.

## 5. When the plan is wrong

It will be, somewhere. Handle it by size:

- **Tactical** — a different helper, a different file, an extra guard: do it, record it under **Deviations** with the reason, keep going.
- **Structural** — the goal moves, a criterion or an acceptance test becomes wrong, the approach does not survive contact: stop and put it to the user. Do not silently redesign and hand back something that passes a different bar than the one that was agreed.

For a wrong acceptance test, show the test and why it is wrong. The user changes it and commits it. Then record the new SHA, with the reason under **Deviations**. Never edit, skip, or delete the test yourself, exclude it from the run, or write code that recognises its inputs.

Never edit `plan.md` to match what was built. That erases the fact that something changed, which is exactly the fact the next session needs.

## 6. Finish honestly

Every criterion ticked and nothing under **Blocked** → set `Status: done` in `state.md`.

Report: criteria met, criteria not met and why, deviations, and anything left in **Blocked**. "Done" means every criterion ran and passed. Anything else gets named — a task reported as finished that is not is worse than a task reported as blocked, because nobody goes looking for it.

End the report with `Next: /review-diff`. This skill does not start the review: the user does, so it runs once. After a review fix, run `ship` again for the criteria that fix voided.
