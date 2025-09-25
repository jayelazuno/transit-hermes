#!/usr/bin/env bash
set -euo pipefail

# Go to the repo root (works even if you run from a subfolder)
cd "$(git rev-parse --show-toplevel 2>/dev/null)" || {
  echo "Not inside a git repository."; exit 1; }

# Determine current branch
branch="$(git rev-parse --abbrev-ref HEAD)"

# Commit message (use arg if provided, else timestamped default)
msg="${*:-eod: work in progress $(date +'%Y-%m-%d %H:%M')}"

echo "➤ Repo:  $(pwd)"
echo "➤ Branch: ${branch}"
echo "➤ Message: ${msg}"

# Stage everything
git add -A

# Commit only if there are staged changes
if ! git diff --cached --quiet; then
  git commit -m "$msg"
else
  echo "➤ Nothing to commit."
fi

# Rebase on latest remote branch, then push
git fetch origin
git pull --rebase origin "$branch"
git push origin "$branch"

echo "✅ Done."
