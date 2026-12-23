# core

Habits worth having in every repository.

| Kind | Name | What it does |
|------|------|--------------|
| Skill | `explore` | Maps the code a change will touch into `.scratch/<slug>/notes.md`. |
| Skill | `plan` | Turns the notes into an approach with runnable acceptance criteria in `plan.md`. |
| Skill | `write-test-scenarios` | Turns the plan's criteria into acceptance tests before the code exists, then stops for your review. Slash command only. |
| Skill | `ship` | Builds the plan, checks it against those criteria, keeps `state.md` current. |
| Skill | `review-diff` | Reviews the working diff or branch before commit or PR: parallel finders — bugs, security, and the repo's written guidelines — then verifiers vote (except the `quick` tier). |
| Skill | `review-mr` | Reviews an existing MR or PR, intent first, verifies the findings, and posts them to it. |
| Skill | `commit` | Commits the staged work on a work branch, with a ticket number and a message in the project's own convention. |
| Skill | `open-mr` | Opens a draft MR or PR from the current branch, filled from the project's own template and the recorded proof. |
| Skill | `to-issues` | Breaks a plan or spec into independently-grabbable vertical-slice issues. |
| Skill | `grill-me` | Interrogates a plan or decision one question at a time until the thinking holds. |
| Skill | `handoff` | Compacts the conversation into a handoff document for a fresh agent. Slash command only. |
| Skill | `research` | Sends a background agent to answer a question from primary sources and write up the findings. |
| Skill | `house-rules` | Writes the standing coding rules into a project's `CLAUDE.md`, once per repository. Slash command only. |
| Skill | `copywriter` | Writes and edits prose in any language so it reads as written by a person, not generated. |
| Skill | `eli5` | Explains any topic to a total beginner as one HTML page of big pictures and few words. |
| Skill | `prove-it` | Proves a claim works by running the real thing and quoting the output, never a proxy like "it compiles". |
| Skill | `statechart` | Draws how a system moves between states from the real code, and finds dead ends and paths that break a rule. |
| Skill | `automate-me` | Turns the user's own working conventions into a personal `-mode` skill. Slash command only. |
| Agent | `diff-reviewer` | Reads a diff in its own context and returns tagged findings. Spawned by `review-diff`. Runs on `opus`. |
| Agent | `mr-reviewer` | Reviews an existing MR or PR: intent first, code only once the intent holds. Spawned by `review-mr`. Runs on `opus`. |
| Agent | `finding-verifier` | Checks candidate findings against the code and votes `important`, `nit`, `pre-existing`, or `drop`. Spawned three at a time by both review skills. Runs on `opus`. |

The first four are one loop: **map → decide → set the bar → build and prove**. Setting the bar is optional: you type it, or you skip it. State lives in files under `.scratch/<slug>/`, so the chain survives a lost context instead of relying on the model to remember where it was. The other fourteen plug into that loop or stand alone. Reading-heavy work is delegated: `explore` fans the codebase reading out to read-only subagents, `review-diff` hands the diff to `diff-reviewer` finders and their findings to `finding-verifier`, and `research` sends a background agent to primary sources — so the conversation keeps its room for deciding and building. No agent inherits the session model: the three agents above pin `opus` in their frontmatter, and the skills name a model where they spawn a built-in agent (`sonnet` for `explore`, `statechart` and `research`, `haiku` for `automate-me`).

```
/explore <task> → /plan → [/write-test-scenarios] → /ship → /review-diff
```

Enter mid-chain whenever the earlier artifact already exists. Skip the loop entirely for a one-or-two-file fix whose cause you already know — that is what `review-diff` alone is for.

**[Read WORKFLOW.md](WORKFLOW.md)** for the artifact contract, when each tier of process is worth it, worked examples, and where it will let you down.

## REVIEW.md

Optional file at a repository's root, written by its code owners. `review-diff`, `review-mr`, and their agents read it next to the other guideline files. Keep it short: every finder and verifier loads it.

```markdown
# Review rules

## What failure looks like here
- docs/: it lies — a command or flag that does not exist.
- config/: it misroutes — traffic or a job goes to the wrong place.
- migrations/: it cannot be rolled back.

## Skip
- generated/, vendor/, *.lock

## Deep paths
- billing/, auth/, .github/workflows/

## Nit cap
3
```

**Skip** paths get no findings. A change under a **Deep paths** entry runs the `deep` tier and gets `risk: high` in the report, which suggests two human approvals; CI/CD pipeline files get `high` too, changes to only docs and added test files get `low`, everything else `medium`. **Nit cap** limits `nit` lines per report (default 3). When the same finding keeps coming back across reviews, write the rule here or in `CLAUDE.md` instead of fixing it again each round.

## Guideline checks

Both review skills check the change against the rules written in `REVIEW.md`, `CLAUDE.md`, `AGENTS.md`, and `CONTRIBUTING.md`. A nested file covers only its own directory. On the `standard` and `deep` tiers this is one extra finder, spawned only when such a file covers the change.

Each finding quotes the rule and where it is written. Must, never, always, do not, or required makes it `important`; softer wording makes it a `nit`, which the nit cap can cut. Rules too vague to test against one line, and rules your linter already enforces, get no findings.

## Install

```
/plugin marketplace add ok2ju/ai-dev-toolkit
/plugin install core@ai-dev-toolkit
```

Nothing here hardcodes a language, a test runner, or a directory layout — per-project facts belong in that project's `CLAUDE.md`.

No hooks, no MCP servers, so nothing here executes code on your machine.
