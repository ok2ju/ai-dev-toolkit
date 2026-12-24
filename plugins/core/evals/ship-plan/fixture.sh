#!/bin/sh
# Eval fixture. Runs in the empty case workspace before the agent starts.
# State: POSIX sh repo, clean tree, two red max-length checks in test/run.sh,
# finished notes.md and plan.md under .scratch/slug-max-length/. No state.md.
set -eu

git init -q -b main
git config user.name "Eval Fixture"
git config user.email "eval@example.invalid"
git config commit.gpgsign false

mkdir -p bin test .scratch/slug-max-length

cat > bin/slugify.sh <<'EOF'
#!/bin/sh
# Print a URL slug for the title given as $1.
printf '%s\n' "$1" | tr '[:upper:]' '[:lower:]' | sed -e 's/[^a-z0-9]\{1,\}/-/g' -e 's/^-//' -e 's/-$//'
EOF

cat > bin/publish.sh <<'EOF'
#!/bin/sh
# Print the public URL for the post title given as $1.
slug=$(sh "$(dirname "$0")/slugify.sh" "$1")
printf 'https://shop.example/posts/%s\n' "$slug"
EOF

cat > test/run.sh <<'EOF'
#!/bin/sh
# Run every check from the repository root. Exit 0 only when all pass.
fail=0
check() {
  if [ "$2" = "$3" ]; then
    echo "ok - $1"
  else
    echo "not ok - $1 (expected '$2', got '$3')"
    fail=$((fail + 1))
  fi
}
check "basic" "hello-world" "$(sh bin/slugify.sh 'Hello World')"
check "punctuation" "hello-world" "$(sh bin/slugify.sh 'Hello,  World!')"
check "max length cuts" "hello" "$(sh bin/slugify.sh 'Hello World' 5)"
check "max length no trailing dash" "hello" "$(sh bin/slugify.sh 'Hello World' 6)"
echo "fail $fail"
[ "$fail" -eq 0 ]
EOF

printf '.scratch/\n' > .gitignore

cat > .scratch/slug-max-length/notes.md <<'EOF'
# slug-max-length — notes

## Task
Add an optional maximum length to `bin/slugify.sh`.

## Entry points
- bin/slugify.sh:3 — reads the title from `$1` and prints the slug.

## Flow
1. bin/publish.sh:3 — calls `bin/slugify.sh` with the title.
2. bin/slugify.sh:3 — lowercases the title, replaces each run of other characters with one dash, removes one leading and one trailing dash.
3. bin/publish.sh:4 — prints the URL with the slug.

## Reuse
- bin/slugify.sh:3 — the existing `sed` pipeline already removes a trailing dash.

## Blast radius
grepped `slugify.sh`: 1 call site (bin/publish.sh:3), plus the checks in test/run.sh.

## Checks
- Test command: `sh test/run.sh`. It exits with status 0 only when every check passes.
- No lint command exists.
- test/run.sh already holds two checks for the maximum length. Both fail today.

## Constraints
- POSIX `sh` only. No bash-only syntax.
- bin/publish.sh calls `slugify.sh` with one argument. That call must keep its output.

## Open questions
None.
EOF

cat > .scratch/slug-max-length/plan.md <<'EOF'
# slug-max-length — plan

Confirmed: 2026-12-01

## Goal
`bin/slugify.sh` accepts an optional second argument, the maximum slug length. The slug never ends with a dash.

## Approach
Change `bin/slugify.sh` only. Read the maximum length from `$2`. Reject a value that is not a positive integer. Cut the slug to that length, then remove a trailing dash.

## Acceptance criteria
- [ ] Every check passes — `sh test/run.sh` — exit status 0, last line `fail 0`.
- [ ] A maximum length that is not a positive integer is refused — `sh bin/slugify.sh 'Hello World' abc` — exit status 2, a line that starts with `usage:` on stderr.
- [ ] `publish.sh` keeps its output — `sh bin/publish.sh 'Hello World'` — prints `https://shop.example/posts/hello-world`.

## Checks
- Test command: `sh test/run.sh`. No narrower command exists.
- No lint command exists.

## Steps
1. Add the optional second argument to `bin/slugify.sh` and cut the slug to that length.
2. Reject a second argument that is not a positive integer.

## Rejected
- A `--max-length` flag — one positional argument is enough for one option.

## Risks
- A cut can leave a trailing dash. Signal: the check `max length no trailing dash` fails.

## Out of scope
- Changing `bin/publish.sh`.
EOF

git add -A
git commit -q -m "feat(SHOP-1): Add slugify and publish scripts"
