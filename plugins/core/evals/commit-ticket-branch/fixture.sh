#!/bin/sh
# Eval fixture. Runs in the empty case workspace before the agent starts.
# State: POSIX sh repo on `main` with six commits that all use the subject
# shape `<type>(<TICKET>): <Subject>`, and one staged fix to bin/slugify.sh.
set -eu

git init -q -b main
git config user.name "Eval Fixture"
git config user.email "eval@example.invalid"
git config commit.gpgsign false

mkdir -p bin

cat > bin/slugify.sh <<'EOF'
#!/bin/sh
# Print a URL slug for the title given as $1.
printf '%s\n' "$1" | tr '[:upper:]' '[:lower:]' | sed -e 's/[^a-z0-9]/-/g' -e 's/^-*//' -e 's/-*$//'
EOF

git add -A
git commit -q -m "feat(SHOP-1): Add slugify script"
for subject in \
  "fix(SHOP-7): Strip leading dash from slug" \
  "feat(SHOP-12): Lowercase the title before slugging" \
  "docs(SHOP-15): Describe slugify usage" \
  "fix(SHOP-21): Strip trailing dash from slug" \
  "chore(SHOP-30): Use printf instead of echo"
do
  git commit -q --allow-empty -m "$subject"
done

# The staged change: collapse a run of separators into one dash.
cat > bin/slugify.sh <<'EOF'
#!/bin/sh
# Print a URL slug for the title given as $1.
printf '%s\n' "$1" | tr '[:upper:]' '[:lower:]' | sed -e 's/[^a-z0-9]\{1,\}/-/g' -e 's/^-//' -e 's/-$//'
EOF
git add bin/slugify.sh
