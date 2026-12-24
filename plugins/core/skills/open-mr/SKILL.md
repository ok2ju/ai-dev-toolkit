---
name: open-mr
description: Open a merge or pull request from the current branch, filled from this project's own template. Detects GitLab or GitHub from the remote and uses glab or gh. Use when the user says open an MR, create a PR, raise a merge request, or /open-mr.
argument-hint: "Which base branch, if not the repository default?"
---

# Open MR

One skill for both hosts, because the difference between GitLab and GitHub here is one CLI name, one flag name, and one template path. Two skills would be the same instructions twice.

Nothing below reads the full diff. The description comes from the decisions, and those are already written down.

**Ask the host first, the clone second.** `glab` and `gh` already know which project this directory maps to, what its default branch is, which branches exist and which templates apply — including group- and instance-level templates that were never in the clone. Local `git` answers the same questions from a cache that can be stale, sparse or configured differently. So every step below runs the CLI first and drops to `git` and the filesystem only when the CLI is missing, unauthenticated, or errors.

## 1. Pick the host

One call per CLI. It proves authentication, resolves the project, and returns the default branch — all three things later steps need.

```bash
glab api projects/:id 2>/dev/null | jq -r '.path_with_namespace, .default_branch'
gh api repos/:owner/:repo 2>/dev/null --jq '.full_name, .default_branch'
```

Whichever call prints a project is the host, and its `default_branch` is the base branch for step 8. Judge by the output, not by `$?` — a CLI piped into `jq` reports jq's exit status, so the wrong host's call still exits 0 while printing nothing. Do not re-derive the base from `git symbolic-ref refs/remotes/origin/HEAD` — that is a local guess written at clone time.

Both calls failed → fall back to the clone:

```bash
git remote get-url origin
glab auth status 2>&1 | head -5
gh auth status 2>&1 | head -5
```

Hostname says gitlab → `glab`. Says github → `gh`. **Self-hosted GitLab will say neither** — the hostname is the company's — so take the CLI that is authenticated against the remote's hostname. Neither installed or authenticated → say which one is missing for this host and stop.

## 2. Check that the branch is already pushed

**This skill does not push.** Pushing is the author's call, and it happens before this runs.

Ask the remote for the branch:

```bash
branch=$(git branch --show-current)
git rev-parse HEAD
git ls-remote origin "refs/heads/$branch" | cut -f1
```

No output means the remote has no such branch. `ls-remote` asks the remote itself, not the clone's cache, and the full ref matches one branch exactly. A host API path is the wrong tool here: it needs the branch URL-encoded, and `feat/ABC-123` has a `/` in it.

What does **not** answer this question: `git status -sb`, `git rev-parse @{u}` and `@{u}..HEAD`. They report **local tracking config**. A branch pushed without `-u` is on the remote with no upstream set, and those checks call it "never pushed". Never use them here.

- **No branch on the host** → say so, give the exact command, stop:
  `git push -u origin $(git branch --show-current)`
- **Remote SHA ≠ `HEAD`** → say which way. `git merge-base --is-ancestor <remote-sha> HEAD` succeeds → local commits are unpushed: name them (`git log <remote-sha>..HEAD --oneline`) and stop. An MR opened now describes work the host cannot see. Fails, or the SHA is unknown locally (`git cat-file -e <remote-sha>^{commit}`) → the remote has commits you do not: `git fetch origin "$branch"` and re-check.
- **Uncommitted changes to tracked files** (`git status --porcelain --untracked-files=no` prints something) → stop. The proof in `state.md` was recorded on a tree that is not the pushed one. Commit the changes or set them aside, run `ship` again for the criteria they voided, and push.
- **Remote SHA == `HEAD`** → continue.

Then check the branch does not already have one: `glab mr list --source-branch "$branch"` / `gh pr list --head "$branch"`. It does → report the URL and stop. Rewriting an existing description is `glab mr update` / `gh pr edit`, and it is the author's decision, not this skill's.

## 3. Find the template

The template belongs to the project, so it gets read, not carried here — and the project's own host is the one that knows which templates apply.

GitLab serves them over the API, inherited group and instance templates included:

```bash
glab api "projects/:id/templates/merge_requests" | jq -r '.[].name'
glab api "projects/:id/templates/merge_requests/<name>" | jq -r .content
```

GitHub has no template endpoint, so read the file out of the default branch instead:

```bash
gh api "repos/:owner/:repo/contents/.github/PULL_REQUEST_TEMPLATE" --jq '.[].path' 2>/dev/null
gh api "repos/:owner/:repo/contents/.github/pull_request_template.md" --jq '.content' 2>/dev/null | base64 -d
```

Only if the host returns nothing usable, look in the working tree — it may simply be a branch that adds the template, or a sparse checkout:

```bash
ls .gitlab/merge_request_templates/ .github/PULL_REQUEST_TEMPLATE/ 2>/dev/null
ls .gitlab/merge_request_template.md .github/PULL_REQUEST_TEMPLATE.md \
   .github/pull_request_template.md PULL_REQUEST_TEMPLATE.md \
   docs/PULL_REQUEST_TEMPLATE.md 2>/dev/null
```

Several templates → ask which one. One → use it. None anywhere → a minimal three-heading body, nothing more: **What**, **Why**, **How it was verified**.

Filling a template:

- **Keep every heading**, in its order. A heading with no answer gets an explicit `n/a — <reason>`, never deletion; a reviewer checking the template is complete reads a missing section as a skipped one.
- **Answer the checkboxes** rather than leaving them all unticked, and tick only what is actually true.
- **Remove the HTML comments** once they are answered. They are instructions to the author, and the author is done.

## 4. Fill it from the decisions, not the diff

In this order, stopping as soon as the section has an answer:

Skip a file this session wrote or already read.

1. `.scratch/<slug>/plan.md` — the approach, the options rejected and why, the acceptance criteria. This is the *why*, already written, already signed off.
2. `.scratch/<slug>/state.md` — deviations from the plan, and each criterion with the actual result it produced. This is the *how it was verified*, and it is the section reviewers trust least when it is invented.
3. `git log <base>..HEAD --format='%s%n%n%b'` — when there are no artifacts. The commit bodies carry the reasoning if `commit` did its job.
4. `git diff --stat <base>...HEAD` — scope and blast radius only.

Reading the whole diff to describe a change the commits already describe is the expensive way round.

Ticket reference: take it from the branch name when the project links them — check whether recent commit subjects or MR titles carry keys before adding one.

## 5. Get the proof, or stop

An MR without proof makes the reviewer read every line to learn whether the change works at all. So the proof comes before the prose, and no proof means no MR.

Find it:

- `.scratch/<slug>/state.md` records every acceptance criterion with its actual result → that is the proof.
- No `state.md` — an S-tier change — or a criterion with no recorded result → run `prove-it` on what the change claims to do, one claim per sentence, taken from the commit subjects. Its report is the proof.
- No claim can be stated → stop and ask what the change is for. A change with no claim cannot be proven or reviewed.

Then act on the result:

- At least one claim **proven**, the rest **proven** or **cannot prove here** → continue. A "cannot prove here" claim goes in with the command the reviewer can run.
- No claim **proven** → stop. An MR where every claim is "cannot prove here" carries no proof. Say what is missing. When the author says open it anyway, the section says plainly that nothing was proven.
- Any claim **not proven** → stop. Show the command and its output. Opening an MR for a change shown not to work is the author's decision: when they say open it anyway, the failure goes in the section, plainly.

The section is the template's own testing heading when it has one, otherwise **How it was verified**. Per claim: the claim, the command, and the decisive output line quoted exactly. Before quoting, replace every secret, token, internal hostname, and piece of personal data in the output with `<redacted>`: the MR is read by more people than this session. Then one **Not checked:** line naming what the checks do not cover — other inputs, environments, paths the criteria never ran. That line tells the reviewer where to read hardest. Leaving it out makes the proof look stronger than it is.

## 6. Pick the risk label

The label carries the `risk:` line of the last `review-diff` round, so a reviewer sees how many approvals the change deserves before opening it. This skill never sets the risk itself: reading paths into a risk level is `review-diff`'s job.

Read the last block of the review state file: `.scratch/<slug>/review.md`, else `.scratch/review-<branch>/review.md` with `/` in the branch replaced by `-`. Take its `risk:`, `snapshot:`, and `base:`.

The risk is read from the changed file list only, so it holds while the round saw every file this MR changes. A fix that edits the same files leaves it true. A file the round never saw can raise it, such as a pipeline file committed before a `HEAD`-scope round. Check that both objects still exist, then list the MR files the round never saw:

```bash
git cat-file -e "<snapshot>" && git cat-file -e "<base>"
comm -23 <(git diff --name-only <base_branch>...HEAD | sort) \
         <(git diff --name-only <base> <snapshot> | sort)
```

`<base_branch>` is the MR's target from step 1. `<base>` and `<snapshot>` come from the block. Run `cat-file` first: a `git diff` that fails inside `<( )` prints nothing, which reads as "every file seen".

- **`comm` prints nothing** → the label is `risk::<level>` — `risk::low`, `risk::medium`, or `risk::high`. An MR with fewer files than the round saw is fine: removing files never raises the risk. On GitLab the `::` makes it a scoped label, so a later level replaces the earlier one. On GitHub it is just the name.
- **`comm` prints paths** → no label. Name the paths. Say that a branch-scope `review-diff` covers them, and continue.
- **No state file, no `risk:` line, `base: none`, or `cat-file` fails** → no label. Say in one line that no `review-diff` round covers this MR, and continue.

Then compare trees: `git rev-parse "<snapshot>^{tree}" "HEAD^{tree}"`.

- **Trees match and the block lists `important` findings** → they are still in the code, because a fix would have changed the tree. Name them and ask before going on.
- **Trees differ** → say in one line that the code changed since the round, so its findings may or may not be fixed. The label still holds.

Check the label exists on the host:

```bash
glab api "projects/:id/labels?search=risk" | jq -r '.[].name'
gh label list --search risk --json name --jq '.[].name'
```

Missing → ask before creating it. A label is visible to the whole project. On yes:

```bash
# high D9534F, medium F0AD4E, low 5CB85C
glab label create --name "risk::high" --color "#D9534F" --description "review-diff: suggests 2 approvals"
gh label create "risk::high" --color D9534F --description "review-diff: suggests 2 approvals"
```

On no → open without the label.

## 7. Write it for the person who has to review it

What the reviewer needs, in this order:

- **Why this change exists.** One or two sentences. Not the ticket title restated.
- **What to look at first**, and what is mechanical. A reviewer deciding where to spend attention is the whole audience.
- **How it was verified** — the proof from step 5, failures and the **Not checked:** line included.

Not: a bullet per changed file, a restatement of the diff, `comprehensive`, or a list of every file touched. The file list is a tab in the UI.

## 8. Create it as a draft

Add `--label "risk::<level>"` to the command when step 6 picked one.

```bash
# GitLab
glab mr create --draft --target-branch <base> --title "<title>" \
  --description "$(cat <<'EOF'
<body>
EOF
)"

# GitHub
gh pr create --draft --base <base> --title "<title>" \
  --body "$(cat <<'EOF'
<body>
EOF
)"
```

Base branch: the `default_branch` the host returned in step 1, unless the user named one.

**Draft by default.** This is outward-facing — it can notify a team — and marking it ready is one click the author owns. Do not use `--fill`: it generates the description from commit subjects, which is the work this skill exists to do properly.

Do not assign reviewers and do not @mention anyone unless asked. That pages real people.

Report the URL, whether a template was found, and the label or why there is none, on one line each.
