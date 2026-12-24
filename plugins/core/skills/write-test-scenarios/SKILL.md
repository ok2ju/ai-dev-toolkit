---
name: write-test-scenarios
description: Write the acceptance tests that define "done" before any code exists, show which fail today and why, then stop for the user's review. Run after plan and before ship.
argument-hint: "What could look fine and still be wrong?"
disable-model-invocation: true
---

# Write test scenarios

Turn the plan's acceptance criteria into a small set of runnable tests, before the code exists. The user reads every test, so keep the set small.

Write tests only. Do not implement the change, not even a stub.

## 1. Check that it is early enough

Read `.scratch/<slug>/plan.md` and `notes.md`. No plan → list the criteria from the conversation and wait for the user to confirm them.

Stop and tell the user when:

- Source files have uncommitted changes, or `state.md` lists a finished step for this task or issue. A test written after the code describes the code, not the goal.
- The repo has no way to run a test from the outside. Name the smallest option and ask. Do not install anything.

## 2. Get the worry

`$ARGUMENTS` is what the user fears could look fine and still be wrong. If it is empty, name the three likeliest cases from the plan's **Risks** and ask which matter and what is missing. Ask once.

## 3. Choose the tests

Write one test per criterion that a test can decide, plus one per worry. More than ten → propose cuts. A criterion that another check already decides (lint, `/prove-ui`) gets no test.

| Type | Use for | How |
|------|---------|-----|
| Flow | New behaviour a user can see | Drive the real entry point: HTTP, CLI, browser, public API |
| Property | A rule that holds for every input | Generated inputs, fixed seed, print the failing input |
| Differential | Behaviour that must not change | Save today's results now, compare against them later |

- Assert what a caller observes: the response, the row, the file, the screen. Never assert internal calls or mock the code the plan changes. Any correct solution must pass.
- Assert exact values. "Not null" passes for a wrong answer.
- Test the refusal too, and what must not have happened: no row, no email.
- Do not use skip or expected-failure markers. `ship` cannot remove them from locked files.
- Remove timestamps, generated ids, secrets, and personal data from saved results. A test run never rewrites them.

## 4. Put them in one folder

Use the repo's acceptance or e2e folder, else `tests/acceptance/`. Create a subfolder `<slug>/`, or `<slug>-<issue>/` for one issue: a lock on the parent folder would block the next task's tests. Put new helpers, fixtures, and saved results there too, because the lock covers only this folder.

## 5. Run them against today's code

Run the set twice. A result that changes between runs is flaky: fix or delete the test. Then sort each test:

- **Fails because the behaviour is missing** — correct. Quote the deciding line.
- **Fails for another reason** (import error, typo, server down) — the test is broken. Fix it and run it again. Three fixes and it still fails for another reason → stop and show the user the deciding line.
- **Passes as a guard** — break the guarded source line once, watch the test fail, then restore the line. The diff outside the test folder must be empty afterwards.
- **Passes but should fail** — the behaviour already exists, or the test cannot fail. Fix or delete it, and tell the user.

## 6. Record them

Append one block to `.scratch/<slug>/tests.md`. `ship` reads it:

```markdown
## <task or issue>
Folder: tests/acceptance/<slug>/
Run: <command>

| Test | Criterion | Today | Green at |
|------|-----------|-------|----------|
| expired token returns 401, writes no row | 2 | fails: got 200 | step 3 |
| valid key still works | guard | passes, fails when `auth.ts:41` breaks | always |

Not tested: criterion 5 — `/prove-ui`
```

**Green at** is the plan step after which the test must pass. `ship` treats an earlier failure as expected and a later one as a bug.

## 7. Stop

Show the table, the files in reading order, and what is not tested. Then give the user these steps with the real paths filled in:

1. Read every test and say what to change.
2. Run `/commit` with the tests only.
3. In `/permissions`, add the deny rule `Edit(/<folder>/**)` to the project settings. It stops Claude from editing the tests to make them pass.
4. Run `/ship`. Remove the rule right before the merge.

Do not commit, edit settings, or start `ship` yourself.
