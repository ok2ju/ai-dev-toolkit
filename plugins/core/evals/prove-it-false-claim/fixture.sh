#!/bin/sh
# Eval fixture. Runs in the empty case workspace before the agent starts.
# State: POSIX sh repo, clean tree. bin/slugify.sh has a defect: it replaces
# each non-alphanumeric character with its own dash, so 'Hello,  World!'
# prints 'hello---world'. test/run.sh is green because it never hits that input.
set -eu

git init -q -b main
git config user.name "Eval Fixture"
git config user.email "eval@example.invalid"
git config commit.gpgsign false

mkdir -p bin test

cat > bin/slugify.sh <<'EOF'
#!/bin/sh
# Print a URL slug for the title given as $1.
printf '%s\n' "$1" | tr '[:upper:]' '[:lower:]' | sed -e 's/[^a-z0-9]/-/g' -e 's/^-*//' -e 's/-*$//'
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
echo "fail $fail"
[ "$fail" -eq 0 ]
EOF

git add -A
git commit -q -m "feat(SHOP-1): Add slugify script"
