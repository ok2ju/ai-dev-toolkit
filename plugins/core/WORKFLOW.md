# The workflow

Eighteen skills and three agents, one loop: **map the code, decide the approach, build it, prove it.**

Install once, use in every repository. Nothing here is specific to a project, a language, or a stack — see [Using this in every project](#using-this-in-every-project).

---

## Why it is built this way

A skill is a set of instructions loaded into the model's context. There is no pipeline engine, no scheduler, no guarantee that step 3 runs after step 2. That single constraint decides the whole design, so it is worth stating plainly.

Three ways to chain skills exist, and only two of them work:

1. **You run them in order.** Reliable, and it costs a little discipline.
2. **Each skill leaves a file the next one reads.** Reliable, because the state is on disk and survives a lost context, a crashed session, or a different machine.
3. **Each skill's text asks the model to please call the next one.** This is the one that reads well in a README and drops steps in practice.

So this workflow is built on **artifacts, not intentions**. Every phase reads the previous phase's file and writes its own. If a file is missing, the phase says so instead of inventing what it would have contained. The chain is enforced by the filesystem, which does not get distracted.

There is deliberately **no router skill**. An earlier version had one — a skill that sized the task and picked the route for you. It was cut, because sizing a task is the one decision in this workflow that a human makes better: you know the roadmap, the deadline, and how much this area has burned you before. A model sizing from a prompt has none of that. What is left of it is the [tier table](#the-tiers) below, which you read once and then apply from memory.

Two more things this deliberately does **not** do:

- **No separate "tasks" phase.** A plan that does not contain its own ordered steps is not a plan. Splitting work into tickets matters when the work leaves your session for other people or other days — that is `to-issues`, called when it is needed, not a mandatory stop for everyone.
- **No separate "verification" phase at the end.** The last step of a linear pipeline is the step that gets skipped when the session is running out of room. Instead, verification is written down *before* the code as the plan's acceptance criteria, and `ship` executes that list. Same work, ordered so that skipping it is visible.

---

## The artifacts

Everything lives in one directory per task, named by a kebab-case slug:

```
.scratch/<slug>/
├── notes.md    # explore  → what exists today
├── plan.md     # plan     → the approach and its acceptance criteria
├── tests.md    # write-test-scenarios → which acceptance tests exist, and what each did before the code
├── state.md    # ship     → what is built, what is next, what deviated
├── review.md   # review-diff, review-mr → one block per review round
├── handoff.md  # handoff  → what a fresh session needs that the other files do not hold
└── issues/     # to-issues → vertical slices, for L-tier work only; ship keeps <nn>-<name>.state.md beside each
```

| File | Written by | Read by | Lifecycle |
|------|-----------|---------|-----------|
| `notes.md` | `explore` | `plan`, `ship` | Append-only once `plan` starts. |
| `plan.md` | `plan` | `ship` | **Frozen** once `ship` starts. Carries `Confirmed: <date>`, your sign-off on the criteria; `ship` stops without it. |
| `tests.md` | `write-test-scenarios` | `ship` | Append-only, one block per task or issue. Optional. It points at the tests, which are committed in the repo and not kept here. |
| `state.md` | `ship` | `explore`, `ship`, `handoff` | Rewritten continuously. The resume point. Ends at `Status: done`, which frees the slug's name for a new task. |
| `review.md` | `review-diff`, `review-mr` | the same skills, next round | Append-only, one block per round. Lets a later round review only the delta and never repeat a finding. Without a task slug it lives in `.scratch/review-<branch>/` or `.scratch/mr-<iid>/`. |

The immutability split is the part that earns its keep. `plan.md` frozen means it stays a record of *what was decided and why*, including the options rejected — so a later session cannot quietly re-open a settled question. `state.md` mutable means reality has somewhere to go: deviations get recorded rather than back-fitted into the plan until the plan agrees with whatever got built.

The reader of `notes.md`, `plan.md`, `state.md`, and a `handoff` document is another agent that cannot ask what a sentence meant. So `explore`, `plan`, `ship`, and `handoff` write them in the strict register of ASD-STE100 Simplified Technical English: one instruction per sentence, imperative, active voice, one term per concept. Each skill carries the rule list. The skills and agents follow one vocabulary rule of their own: "check" means the agent examines something, and "confirm" means the user approves.

`.scratch/` is git-ignored. These are working notes; the durable output is the diff, the commits, and whatever ADRs the decisions deserve.

---

## The tiers

Size the task yourself, then run that much process and no more.

| Tier | Looks like | What you run |
|------|-----------|--------------|
| **S** | Cause already known, one or two files, no new interface | Nothing. Ask for the fix, then `review-diff`. No artifacts beyond the review's own round log. |
| **M** | Three to ten files, one subsystem, real unknowns | `explore` → `plan` → `write-test-scenarios` → `ship` → `review-diff` |
| **L** | New subsystem, migration, schema or contract change, multi-session | `explore` → `plan` → `grill-me` → `to-issues` → `write-test-scenarios` and `ship` per issue |

Five rules, because this is where the workflow actually succeeds or fails:

- **When two tiers fit, take the lower one.** A task can be promoted the moment it outgrows its tier — `notes.md` survives a re-plan. Process spent on a task that never needed it is not refundable.
- **Size by blast radius, not by how the request was worded.** "Just add a field" that lands in a migration, an API response, and three clients is **L** in an **S** costume.
- **Unknowns count.** Two files you have never read is not **S**.
- **Auth, money, migrations, and anything that deletes data is at least M**, whatever its line count. Those are the changes where being wrong is expensive to undo.
- **`write-test-scenarios` is the optional step.** Run it when a caller or user can observe the new behaviour, and always for the four areas above. Skip it for styling, docs, and config. Skipping means not typing it: only you can start it, and `ship` applies its rules only when `tests.md` exists. **S** never reaches it, and puts its one failing case in the regular suite.

`explore` and `plan` carry the **S** line themselves: handed a one-or-two-file fix whose cause is known, they say so and stop, unless you asked for the map or the plan in so many words.

The auth-and-money rule is the one worth pinning where it will actually fire — see the `CLAUDE.md` line under [Using this in every project](#using-this-in-every-project).

---

## The phases

### `explore` → `notes.md`

Answers one question: what exists today, and what will the change have to touch? It traces one real input end to end with `file:line` at each hop, counts the call sites with a number rather than an adjective, finds the code that already does this job, and finds the test command.

It does not propose solutions. Reading and deciding at the same time produces a plan aimed at code you imagined.

Anything unread goes in **Open questions**, not into a confident paragraph. That distinction is the whole value of the file: the next phase has to be able to tell what was verified from what was assumed.

It also checks whether `.scratch/<slug>/` already exists. If there is a `state.md` there that is not `Status: done`, the task is in flight and it sends you to `ship` rather than re-mapping half-built ground.

The reading itself is delegated once the area is bigger than two or three files you can name: one read-only subagent up to about ten files, three in parallel past that, each capped at 40 lines of `file:line` evidence. They bring back the trace, the call-site counts, and the ground rules, and this thread writes `notes.md` from their reports. The raw files end up on disk as notes either way — paying for them in conversation context at the *start* of a task means the shortage lands on `plan` and `ship`.

For questions about an external library, API, or spec, it hands off to `research`, which sends a background agent to primary sources while you keep working.

### `plan` → `plan.md`

Reads `notes.md`, resolves the open questions — facts by looking them up, decisions by asking you — then picks the smallest shape that works: does this need to exist, does the repo already do it, does the standard library, does an installed dependency, and only then new code.

It writes down the options it rejected with one line each, orders the steps so every step leaves the repo green, and writes acceptance criteria that are actually runnable:

- `POST /orders with an expired token returns 401 and writes no row` — `npm test -- orders.auth` — `1 passed, 0 failed`
- not `auth works correctly`

Every criterion is claim, command, expected output. A claim with no command moves to **Risks**. Input that crosses a trust boundary gets one refusal-case criterion, and each new dependency is named under **Risks**.

Then it records your sign-off as a `Confirmed:` line and freezes. It ends by suggesting `grill-me` when the decisions are load-bearing, and `to-issues` when the work spans sessions or people.

### `write-test-scenarios` → `tests.md`

Turns the acceptance criteria into a few runnable tests while the code still does not exist, so a test cannot be shaped to fit what got built. You pass it your worry — what could look fine and still be wrong — and it writes flow, property, or differential tests that observe the system from the outside.

It runs them against today's code and sorts the results. A test for new behaviour must fail because the behaviour is missing, not because of an import error. A guard for old behaviour passes, and has to be seen failing once when the guarded line breaks.

Then it stops. You read every test, commit them, and add a deny rule for that one folder, such as `Edit(/tests/acceptance/<slug>/**)`. A few short tests are cheaper to review than the whole change at the end. Remove the rule right before the merge.

The order comes from [Rethinking Claude Code best practices](https://claude.dev/blog/rethinking-claude-code-best-practices/#write-the-tests-first).

### `ship` → `state.md`

Reads state, then plan, and stops when the plan is missing or has no `Confirmed:` line. Builds one step, runs the tests that cover it, updates `state.md`, then starts the next step — in that order, because a state file written at the end of the session is a state file that never gets written.

When `tests.md` exists, `ship` records the commit that holds the acceptance tests before it writes code, and runs them after every step. Tests due at a later step may stay red. At the end it diffs the folder against that commit: a changed test means the results prove nothing. A wrong test comes back to you.

Then it runs the full suite and lint once, and works the acceptance criteria one by one, running each and recording the deciding output line. It never ticks a box it did not run. A failing criterion is a reported result, not something to smooth over. An edit after a tick voids the tick, review fixes included. A check that fails three times in a row goes under **Blocked** and comes back to you.

When the plan turns out to be wrong: tactical deviations get recorded and the work continues; structural ones — the goal moves, a criterion becomes wrong — stop and come back to you. `plan.md` is never edited to match what was built.

Reports criteria met, criteria not met, and anything still blocked, sets `Status: done` when all passed, and ends with `Next: /review-diff`. You start the review, so it runs once.

---

## Calling order

```
# S — no skills
say the task → /review-diff → /commit

# M
/explore <task>   → notes.md
/plan             → plan.md      (asks you to sign off the criteria)
/write-test-scenarios <worry> → tests.md   (optional: you review, /commit, lock)
/ship             → state.md     (updated after every step)
                  → /review-diff → /commit → push → /open-mr

# L
/explore → /plan → /grill-me → /to-issues → [/write-test-scenarios →] /ship <issue file> → /review-diff → /commit → /open-mr per issue

# resuming after a break, a crash, or a new session
/ship <slug>      → reads state.md, continues from Next
```

Enter mid-chain whenever the earlier artifact already exists: `/plan` when `notes.md` is there, `/ship` when `plan.md` is. The phases do not need to be invoked by anything but you.

Run `/clear` between phases. Each phase reads its input from disk, so a clear loses nothing and the next phase starts with a full context. Inside one session a phase skips the read of a file that session wrote.

Off the line, by trigger rather than by order:

| Skill | When |
|-------|------|
| `research` | During `explore`, for anything outside this repo — library behaviour, an API contract, a spec. Runs as a background agent on `sonnet`, so it costs you almost no context, and writes one file: Markdown, or a self-contained HTML report on request. A single fact one source settles is looked up inline instead. |
| `grill-me` | After `plan`, before `ship`, when the plan rests on decisions that would collapse if one flipped. |
| `to-issues` | After `plan`, for **L** only, when slices leave your session for other people or other days. |
| `review-diff` | After `ship`, before every commit or PR. You type it: `ship` ends with `Next: /review-diff` and does not start it. Also the entire process for **S**. Spawns two `diff-reviewer` finders — `correctness`, which also checks the written guidelines in `REVIEW.md`, `CLAUDE.md`, `AGENTS.md`, and `CONTRIBUTING.md`, and `failure`, which also covers security — then one `finding-verifier` that checks every finding against the code. The `deep` tier, for **Deep paths**, runs three verifiers that vote. The `quick` tier, for diffs under 200 lines in at most 5 files or only docs and comments, runs one finder and no verifier, and says its findings are unverified. Findings come back tagged `important`, `nit`, or `pre-existing`; an `important` candidate the verifier could not confirm is listed as `unconfirmed`, at most three. Lockfiles and generated files are skipped and named in a `not reviewed:` line. When `state.md` exists, the `failure` finder checks its recorded criterion results against the diff and reports changed paths that no criterion proves. `review-mr` runs the same finders on the MR's base and head, plus one `mr-reviewer` for the intent, which treats a missing or vague verification section as an `important` finding. It reads `REVIEW.md` and the guideline files at the MR's base, so an MR cannot switch off its own review. A guideline finding quotes the broken rule with its `file:line`. Finders and verifiers pin `opus` and an effort level in their frontmatter, whatever the session runs. The diff is read in the agents' own context — which is what makes a review affordable at the end of a long session, the one time it is always needed. Later rounds review only what changed since the last one, and a fourth round is refused: the approach needs another look. |
| `commit` | Every commit. Refuses to commit onto `main` and creates the work branch instead, greps the staged diff for secrets and prints file names only, reads the convention out of this repository's own `git log` instead of imposing one, puts a ticket number in the title when that history uses them — asking for it rather than guessing — and bans AI attribution from the message. Runs in this thread on purpose: an agent with a clean context does not know why the change was made, and that is the whole body. |
| `open-mr` | Once the branch is pushed — it does not push. Detects GitLab or GitHub from the remote, fills the project's own MR template from `plan.md` and `state.md` rather than from the diff, and opens a draft. No proof, no MR: it takes each criterion's recorded result from `state.md`, or runs `prove-it` when there is no `state.md` (S tier), stops when a claim is not proven, when no claim is proven, or when tracked files have uncommitted changes, redacts secrets from quoted output, and ends the proof with a **Not checked:** line so the reviewer knows where to read hardest. Labels the MR `risk::low`, `risk::medium`, or `risk::high` from the last `review-diff` round, but only when that round's scope covered every file the MR changes (later fixes to the same files keep the label), and asks before creating a label the project lacks. |
| `handoff` | Any time the context is running out. `notes.md` + `plan.md` + `state.md` + a handoff document beats a full context guessing at its own earlier reasoning. The document goes to `.scratch/<slug>/handoff.md`. |
| `house-rules` | Once, when a repository first starts using any of this. Writes the standing rules into that project's `CLAUDE.md`, so they are in context before they are needed rather than after. |
| `copywriter` | Any time prose leaves the session for a human reader — release notes, docs, slides, UI strings. Not code, code comments, or commit messages. `open-mr` writes its description by its own rules. |
| `eli5` | Any time you, or someone you are explaining to, knows nothing about a topic. Draws one HTML page of big pictures with a dozen words per panel, published as an Artifact when that tool is available. |
| `prove-it` | Any time something is called done or working and nobody has watched it work. Pins the claim as "do A, observe B", runs a check that can fail against the real artifact, and reports proven / not proven / cannot prove here with the decisive output line. `ship` step 4 is the same discipline applied to plan criteria, and `open-mr` runs it for changes that have no `state.md`. |
| `prove-ui` | From the separate `ui` plugin. Any time a UI claim needs proof: layout, visibility, spacing, contrast, dark mode, mobile width. Measures the DOM and computed styles in a real browser through Playwright MCP, and keeps screenshots as evidence, never as the verdict. A UI acceptance criterion names the route, viewport, theme, and measured value. |
| `statechart` | During `explore` or before `plan`, when the change touches a status, lifecycle, or multi-step flow. Builds a transition table from every write to the state, draws it as a Mermaid statechart, and reports unreachable states, dead ends, unhandled events, and the shortest path to each rule break. It replays the three most severe breaks against the real code and lists the rest as not replayed. |
| `automate-me` | Once per person, to turn their working conventions into a `-mode` skill other agents then follow. Mines your own transcripts, so it asks before it commits anything. |

---

## Three walkthroughs

**S — a bug with a known cause.**

> the date filter drops the last day of the month

One comparison using `<` where it needs `<=`. Fix it, add the failing case as a test, `/review-diff`. No `notes.md`, `plan.md`, or `state.md`, because nothing here needs to survive the session; the only `.scratch/` file is the review's round log. Reaching for `explore` on this is the mistake the tier table exists to prevent.

**M — a feature inside one subsystem.**

```
/explore add pagination to the orders list endpoint
```

Eight files, unknowns in how the existing list query is built. `explore` traces `GET /orders` from route to SQL, greps the response shape and counts four consumers, records the test command. `/plan` reuses the repo's existing cursor helper found in the notes rather than writing an offset scheme, rejects offset pagination in one line, and writes four runnable criteria. `/write-test-scenarios rows repeated across pages` writes three tests: two fail because no cursor exists, and one guards today's response for the four consumers. You read them, commit them, and lock the folder. `/ship` builds four steps, updating `state.md` after each, runs all four criteria, and reports one failing on empty result sets — then fixes that and re-runs.

**L — a change with a contract in it.**

```
/explore move from API keys to short-lived tokens
```

`explore` maps every auth entry point and counts 31 call sites. `/plan` proposes a dual-accept window, rejects a hard cutover with the reason, and names the rollback. `/grill-me` walks the decision tree — token lifetime, refresh, revocation, what happens to existing integrations — one question at a time. `/to-issues` cuts six vertical slices, each demoable. `/write-test-scenarios` then `/ship` runs per issue, each with its own state, each ending in `review-diff`. `/handoff` fires twice along the way, and both times the next session starts cold and productive.

---

## Using this in every project

These skills carry no project knowledge, which is what makes them portable:

- **No hardcoded commands.** `explore` reads the test and lint commands out of the repo and writes them into `notes.md`; `ship` uses what it finds there. Nothing assumes npm, pytest, cargo, or make.
- **No hardcoded layout.** `.scratch/<slug>/` is the only path the skills own, and it is the convention `to-issues` already used.
- **No hooks, no MCP servers, no scripts.** Nothing in this plugin executes code on your machine. Installing it changes what Claude Code knows, not what it can run.
- **Per-project facts belong in that project's `CLAUDE.md`.** Test command, conventions, ADR locations, deploy rules. The skills read it; they never carry a copy of it.

Install:

```
/plugin marketplace add ok2ju/ai-dev-toolkit
/plugin install core@ai-dev-toolkit
```

Then `/explore <task>` in any repository, or nothing at all for an **S**. Names collide across plugins, so if another installed plugin also defines `plan` or `ship`, address them as `core:plan` and `core:ship`.

**Once per repository, run `/house-rules`.** It writes a marked block into that project's `CLAUDE.md` holding the standing rules — assumptions stated, least code, surgical diffs, checkable goals, causes over symptoms — plus the one sizing rule worth enforcing, and it ignores `.scratch/`. Rules kept in a document are rules nobody re-reads; rules in `CLAUDE.md` are in context before the mistake instead of after it.

That block is charged on every request in the project, which is the reason it is short. It is also the only durable way to share any of this with teammates: `~/.claude/CLAUDE.md` is per-machine, and a plugin cannot ship memory — a committed `CLAUDE.md` travels with the clone.

Everything else stays per-project: test command, conventions, ADR locations. Run `/init` for those, and `claude-md-improver` when the file needs an audit.

---

## Where this will let you down

Stated up front, because a workflow that only documents its happy path is advertising.

| Failure | What actually happens | What contains it |
|---------|----------------------|------------------|
| Sizing is yours now | An **L** gets treated as **M**, and the plan has to be redone mid-flight | Cheap to promote, and `notes.md` survives the re-plan. Bias low, and keep the auth/money/migrations rule in `CLAUDE.md`. |
| Skills are model-invoked | The model may not pick a phase up from a phrasing you thought was obvious | Type the slash command. That is the whole fix. |
| Criteria can be theatre | Criteria written vaguely enough to always pass | Every criterion is claim, command, expected output; a claim with no command moves to **Risks**. Vague ones are the smell. |
| Verification is instruction, not enforcement | Nothing physically stops a run from skipping the checks | Add a `Stop` or `PostToolUse` hook that runs your test command. This plugin ships none on purpose — a hook executes code on your machine, and that call is yours to make per project. |
| The test lock has gaps | The deny rule covers Claude's edit tools and the Bash file commands it recognises. A script may still change a locked test | `ship` diffs the folder against the recorded commit, and `diff-reviewer` reports weakened tests. Both are instructions too, so run `git diff <sha> -- <folder>` yourself before the merge, and put the folder in CODEOWNERS when others can merge. |
| `.scratch/` accumulates | Directories for tasks that shipped months ago | Delete them. They are notes, not history. |
| Plans go stale | A frozen `plan.md` and a repo that moved on | `state.md` holds the drift; if the goal itself moved, re-plan rather than patch. |

The honest summary: this buys **resumability** and **a verification contract written before the code**. It does not buy correctness, and it does not remove the need to read the diff.
