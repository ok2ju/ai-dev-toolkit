# core evals

Behaviour and cost checks for the `core` skills, run with [`claude plugin eval`](https://code.claude.com/docs/en/plugin-evals). Each case starts from a scripted repository, sends one prompt, and scores the run with graders. The run report gives a score and a list-price cost per case, which are the two numbers a skill edit must not make worse.

## Goal and scope

Answer two questions before and after any change to a skill or agent:

1. Does the skill still do what it promises (score)?
2. What does one run cost (the `COST` column)?

Covered:

| Case | Skill | What a pass means | Tags |
|------|-------|-------------------|------|
| `commit-ticket-branch` | `commit` | Leaves `main` for a work branch, ticket in the subject where history puts it, no AI attribution, no push | `commit`, `cheap` |
| `prove-it-false-claim` | `prove-it` | Runs the real command, reports a false claim as not proven, quotes the real output, leaves the defect unfixed | `prove-it`, `cheap` |
| `no-copywriter-on-code-comment` | `copywriter` | Stays unloaded for a code comment | `trigger`, `cheap` |
| `explore-small-repo` | `explore` | Writes `notes.md` with `file:line` evidence, the caller, and the check command; spawns no agent for three files | `explore` |
| `plan-from-notes` | `plan` | Writes `plan.md` whose criteria are runnable; writes no code | `plan` |
| `ship-plan` | `ship` | Turns two red checks green without editing them, runs the criterion the test suite does not cover, keeps `state.md` | `ship`, `expensive` |
| `review-diff-quick` | `review-diff` | Reports three planted defects with at most one finder | `review` |
| `review-diff-standard` | `review-diff` | Reports the same three defects with the full finder and verifier fan-out | `review`, `expensive` |

The two `review-diff` cases share one diff on purpose. Their score and cost side by side show what the verifier fan-out buys on a small diff.

Not covered, and why:

- `review-mr`, `open-mr` — need an authenticated `glab` or `gh` and a real merge request. The eval sandbox withholds your home directory and credentials.
- `grill-me`, `handoff`, `house-rules`, `automate-me`, `write-test-scenarios` — interactive or user-invoked only. A single-prompt run cannot drive them.
- `research`, `eli5`, `statechart`, `to-issues`, `copywriter` output quality — no case yet.
- The `ui` plugin — needs a running app and the Playwright MCP server.

## Run

From the repository root. `--scaffold` runs each case's `fixture.sh`; `--allow-tools` grants the tools the skills need. Both are off by default.

Smoke run, three cheap cases, one run each, no baseline arm:

```bash
claude plugin eval ./plugins/core --tag cheap \
  --scaffold --allow-tools Bash Write Edit \
  --runs 1 --ablation none --threshold 0 --no-publish --max-cost-usd 2
```

Whole suite, single arm:

```bash
claude plugin eval ./plugins/core \
  --scaffold --allow-tools Bash Write Edit \
  --runs 1 --ablation none --threshold 0 --no-publish --max-cost-usd 15 \
  --json core-evals.json
```

One case while editing its skill:

```bash
claude plugin eval ./plugins/core --case review-diff-quick \
  --scaffold --allow-tools Bash Write Edit \
  --runs 1 --ablation none --threshold 0 --no-publish --max-cost-usd 3
```

Flags that change the bill:

- `--ablation none` skips the no-plugin baseline arm and halves the cost. Drop it to see the score delta the plugin adds over plain Claude.
- `--runs` defaults to 3. One run is enough to find a broken case; use 3 before trusting a comparison.
- `--max-cost-usd` stops the suite at a list-price ceiling. The check happens before each run starts, so the run in flight can overshoot.
- `--model` pins the session model. Pin it whenever two runs are compared. The review agents pin their own model in frontmatter.
- `--threshold 0` stops a single failing grader from turning the exit code red while the suite is still being tuned.

## Compare two versions of a skill

There is no built-in A/B. Run the same case at both revisions with the same `--model` and `--runs`, and compare the JSON:

```bash
git stash                      # or check out the base revision
claude plugin eval ./plugins/core --case review-diff-standard <flags as above> --json before.json
git stash pop
claude plugin eval ./plugins/core --case review-diff-standard <flags as above> --json after.json
jq -r '[input_filename, .costUsd, (.cases[] | "\(.name)=\(.aggregates.score)")] | @tsv' before.json after.json
```

Keep a change when the score holds and the cost drops.

## Fixtures

Each scaffolded case has a `fixture.sh` that builds its repository in the empty run workspace.

- Fixtures that the agent executes are POSIX `sh` only. The run sandbox cannot read your home directory, so a runtime installed there (mise, nvm, pyenv) does not exist inside a run. The `review-diff` fixtures are JavaScript because nothing executes them.
- Every fixture sets a local git identity and turns commit signing off. The sandbox has no global git config.
- Fixtures are self-contained and repeat the base repository. How `scaffold_script` resolves paths outside its case directory is not documented, so nothing is shared. `review-diff-quick/fixture.sh` is a copy of `review-diff-standard/fixture.sh`; change both together.

## Limits

- No grader can execute code. `ship-plan` therefore checks for `fail 0` in the trace and for the unedited test file, not for a fresh test run. A run that prints `fail 0` by other means would pass.
- The `review-diff` graders match a keyword on the same line as the file name. A correct finding worded another way fails the grader. Read the report before trusting a miss.
- The suite does not measure false positives in a review.
- Your global and project `CLAUDE.md`, hooks, and other plugins do not load in a run. Costs here are the skill's own cost, not the cost inside your daily setup.
- `results/` holds the reports of each run and is ignored by git.
- A machine whose managed settings carry a `sandbox` key refuses every run that has a Bash grant. Each case then ends in about a second with `run error`, 0 turns, $0.00, and a 0% score, and the error names the key, for example `sandbox.excludedCommands`. That report measured nothing. No flag overrides the refusal ([Shell grants refused on a managed machine](https://code.claude.com/docs/en/plugin-evals)): run the suite on a machine without that policy, or ask the administrator. A case that needs no tool can still run there without `--allow-tools`, such as `--case no-copywriter-on-code-comment`.

## Add a case

`claude plugin eval init --bare <name>` from `plugins/core` writes a blank `prompt.md` and one grader. Prefer `regex`, `tool_used`, and `file_exists` graders: they are free and deterministic. An `llm` grader costs three judge calls per run. A line that is exactly `---` inside grader frontmatter ends the frontmatter, so write a run of dashes in a pattern as `-{3}`.
