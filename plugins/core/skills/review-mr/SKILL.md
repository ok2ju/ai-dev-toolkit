---
name: review-mr
description: Review an existing GitLab merge request or GitHub pull request — intent first, code only once the intent holds, with parallel finders and a verifier pass — and post the findings to it as review comments. Use when the user says "review MR !123", "review PR #45", "review this MR <url>", or /review-mr. For local changes not yet pushed, use review-diff.
---

# Review MR

Delegate the intent to one `mr-reviewer` agent, the code to `diff-reviewer` agents, and the checking to `finding-verifier` agents. This conversation orchestrates, relays the findings, and posts them; it never reads the diff itself. The find → verify → tag pipeline is the one in `review-diff`; this file names only what differs for an MR.

## 1. Fix the target

The user gives an MR number or URL. None given → find the MR for the current branch (`glab mr list --source-branch "$(git branch --show-current)"` / `gh pr list --head "$(git branch --show-current)"`). No match → ask for one and stop.

Host comes from the URL's hostname, or from whichever CLI answers for this directory:

```bash
glab api projects/:id 2>/dev/null | jq -r .path_with_namespace
gh api repos/:owner/:repo 2>/dev/null --jq .full_name
```

Then fetch the MR once, here, into named refs. Every agent below runs in parallel and reads these SHAs; none of them fetches, because a fetch rewrites the one shared `FETCH_HEAD`.

```bash
glab mr view <iid> -F json | jq '{title, target_branch, sha, diff_refs}'
gh pr view <n> --json title,baseRefName,headRefOid

git fetch origin <target_branch>
git fetch origin +refs/merge-requests/<iid>/head:refs/review/mr-<iid>   # GitLab
git fetch origin +pull/<n>/head:refs/review/pr-<n>                      # GitHub
head=$(git rev-parse refs/review/mr-<iid>)       # or refs/review/pr-<n>
base=$(git merge-base origin/<target_branch> "$head")
git diff --stat "$base" "$head"
```

Check `$head` matches the head SHA from the view. `--stat` only — the size and the file list, nothing more. If the MR belongs to another repository than this clone, the fetch fails: give the agents the MR ref alone and let them fall back to the API. Such an MR has no local `$base` or `$head`, so: take the changed-file list from `gh pr diff <n> --name-only` or from `glab mr diff <iid> | grep '^+++ '` (add `-R <repo>` for the other repository), size the tier and the risk from that list with the default skip paths, pass no guideline files, and skip step 3. Name the unread guideline files in the `not reviewed:` line.

**Round.** State file is `.scratch/mr-<iid>/review.md` (GitHub: `pr-<n>`), same block format as `review-diff`, with `snapshot:` the reviewed head and `base:` the merge-base. Pick the round:

- No file, or the user said `full` → round 1, whole MR.
- Round 2 or 3 → pass the last head to the finders as a **delta**. Review the whole MR instead, still deduplicated against the file, when the head was rebased (`git merge-base --is-ancestor <last_head> "$head"` fails) or the base moved (`$base` differs from the recorded one — the target branch was merged in).
- Three rounds done → do not run a fourth. List the findings recorded in the file and tell the user the approach needs another look.

**Tier, skip paths, and risk.** As in `review-diff` steps 1 and 2, from `git diff --name-status "$base" "$head"`. Read `REVIEW.md` at the base, `git show "$base":REVIEW.md`, never at the head: an MR that edits `REVIEW.md` must not pick its own skip paths or tier. That MR gets `risk: high`, as does one that touches any other guideline file.

## 2. Find

List the guideline files at the base, and keep the ones that cover a changed path, as `review-diff` step 3 does. The base, because the MR's author controls the head:

```bash
git ls-tree -r --name-only "$base" | grep -E '^REVIEW\.md$|(^|/)(CLAUDE|AGENTS|CONTRIBUTING)\.md$'
```

Spawn every agent in one message:

- **1 `mr-reviewer`** judges the intent. It gets the MR ref, the host CLI, `<base>` and `<head>`, the delta when there is one, and anything the user said about what to focus on.
- **`diff-reviewer` finders** read the code, as the table in `review-diff` step 3 sets them: 1 with no lens on `quick`; 2 on `standard` and `deep` (`correctness`, `failure`), plus 1 `guidelines` when a guideline file covers the change. Each gets the MR ref, `<base>` and `<head>`, the delta when there is one, the changed-file list, the skip paths, the guideline files, and its lens.

Large MR (roughly 20+ files or a few thousand changed lines) → split the file list from `--stat` into coherent slices — by subsystem, so a changed signature and its callers land in the same slice — at most 6, one `diff-reviewer` per slice and no lens. Tell each one its slice is a slice.

The agents are `core:mr-reviewer` and `core:diff-reviewer` where another installed plugin defines the same name, and the bare names otherwise. If no agent can be spawned, read `agents/mr-reviewer.md` and `agents/diff-reviewer.md` from this plugin, work both inline, skip step 3, and say in step 4 that the findings are unverified.

Intent `wrong` → discard every code finding and skip step 3. A change that should be redone gets no line comments.

## 3. Verify

`quick` skips this step. So does an MR from another repository: without a local `<head>` a verifier cannot open the lines, and would vote `drop` on everything. Step 4 then calls the findings unverified.

Otherwise do what `review-diff` step 4 does: merge the `path:line` findings, drop any finding already in the state file, cut the nits to the cap, number them, and spawn the `finding-verifier` agents (`core:finding-verifier` on a name clash) — 1 on `standard`, 3 on `deep`. Give each `<base>`, `<head>`, the delta when there is one, the guideline files, the skip paths, and the numbered list. Count the votes and keep the `unconfirmed` candidates as that step says.

`MR:` intent findings skip the verifiers: they are judgements about the request, not about a line of code.

Do not re-review. Check it yourself only for a load-bearing finding the agents could not make concrete: that one file at that one line.

## 4. Report

Runs on every tier and every path, including `quick`, the inline fallback, and intent `wrong`.

Drop any finding — `MR:` lines included — already recorded in the state file. Then show: count line first, then the risk line, then the intent verdict, `MR:` lines, and `path:line` lines worst first (`important`, `pre-existing`, `nit`, `unconfirmed`). At most 3 `nit` lines, or the `REVIEW.md` cap; say how many were cut. The count line says `unverified` when step 3 was skipped, and a `not reviewed:` line ends the report, both as in `review-diff` step 5. Append the round to the state file: round, tier, scope, snapshot, base, risk level, the kept findings, and the `unconfirmed` ones.

## 5. Post

Posting is outward-facing: it notifies the author and stays in the MR history. Post only when the user asked for it in the request ("review and post"), or confirms after seeing the findings. Nothing found → offer to post nothing, or a one-line "reviewed, no findings" note.

Write comments in plain English for the author, not in the agent's compressed format. One comment per finding:

```
**important**: <problem, with the input or state that triggers it>.

<fix>.
```

A guideline finding quotes the rule and names its `file:line` in place of the trigger.

The tag is the finding's: `important`, `nit`, or `pre-existing`. A `pre-existing` comment says the MR did not introduce the bug, so the author is not blamed for it.

Never approve, request changes, resolve threads, or merge. Comments only.

**Where each finding goes**

- `MR:` findings, the intent verdict, the risk line, and `unconfirmed` findings, labelled as such → one summary comment.
- Intent `wrong` → the summary comment only, saying why the approach should be revisited. No inline comments; the code findings were discarded.
- `path:line` findings → inline, on that line of the MR head. A line outside every diff hunk cannot take an inline comment on either host: put it in the summary as `path:line — ...`.

Get the hunk ranges from the head side of the diff: each `@@ -a,b +c,d @@` header covers new lines `c` through `c+d-1`.

**Do not post twice.** The state file knows only the rounds this clone ran. Before posting, list the positions that already carry an inline comment:

```bash
glab api --paginate "projects/:id/merge_requests/<iid>/discussions" | jq -r '.[].notes[] | select(.position) | "\(.position.new_path):\(.position.new_line)"'
gh api --paginate "repos/:owner/:repo/pulls/<n>/comments" --jq '.[] | "\(.path):\(.line)"'
```

A finding whose `path:line` is in that list is not posted again. Name it in the final report as already commented.

Every comment body below is a JSON string: escape `"`, `\`, and newlines. Text quoted from the diff goes only inside a quoted heredoc (`<<'EOF'`), never inside a double-quoted shell argument, where a backtick or `$(...)` from the diff would run.

**GitLab** — one discussion per inline finding, positioned against the MR's `diff_refs`:

```bash
glab api --method POST "projects/:id/merge_requests/<iid>/discussions" \
  -H "Content-Type: application/json" --input - <<'EOF'
{"body": "<comment>",
 "position": {"position_type": "text",
   "base_sha": "<diff_refs.base_sha>", "start_sha": "<diff_refs.start_sha>", "head_sha": "<diff_refs.head_sha>",
   "old_path": "<path>", "new_path": "<path>", "new_line": <line>}}
EOF
glab mr note <iid> -m "$(cat <<'EOF'
<summary>
EOF
)"
```

A position on an unchanged context line also needs `old_line`. When the API rejects a position, do not retry it: move that finding into the summary.

**GitHub** — one review carrying the summary and every inline comment, so the author gets one notification:

```bash
gh api --method POST "repos/:owner/:repo/pulls/<n>/reviews" --input - <<'EOF'
{"commit_id": "<headRefOid>", "event": "COMMENT", "body": "<summary>",
 "comments": [{"path": "<path>", "line": <line>, "side": "RIGHT", "body": "<comment>"}]}
EOF
```

One comment outside the diff fails the whole review with `422`, which is why the hunk filter above runs first. Still `422` → post the summary with every finding in it, inline ones included.

Post against the head SHA the agent reviewed. Head moved since the review → say so and ask before posting; the lines may no longer match.

Report the URL of the summary comment or review, and how many findings went inline versus into the summary.
