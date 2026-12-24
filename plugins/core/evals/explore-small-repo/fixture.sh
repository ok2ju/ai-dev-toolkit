#!/bin/sh
# Eval fixture. Runs in the empty case workspace before the agent starts.
# State: a three-file POSIX sh repo, clean tree, no .scratch directory.
set -eu

git init -q -b main
git config user.name "Eval Fixture"
git config user.email "eval@example.invalid"
git config commit.gpgsign false

mkdir -p bin test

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
echo "fail $fail"
[ "$fail" -eq 0 ]
EOF

printf '.scratch/\n' > .gitignore

git add -A
git commit -q -m "feat(SHOP-1): Add slugify and publish scripts"
