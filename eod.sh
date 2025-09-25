
#!/usr/bin/env bash
# End-of-day helper (default: MERGE pulls, not rebase)
#  - stages & commits (unless --staged-only)
#  - auto-publishes branch if no upstream is set
#  - pulls (merge by default; use --rebase to opt in)
#  - pushes to $REMOTE (default: origin)
set -euo pipefail

# Go to repo root
repo_root="$(git rev-parse --show-toplevel 2>/dev/null || true)"
if [[ -z "$repo_root" ]]; then
  echo "Not inside a git repository."
  exit 1
fi
cd "$repo_root"

REMOTE="${REMOTE:-origin}"
branch="$(git rev-parse --abbrev-ref HEAD)"
default_msg="eod: work in progress $(date +'%Y-%m-%d %H:%M')"

# Defaults: merge (no rebase)
staged_only=false
do_rebase=false
msg=""

# Parse flags
while [[ $# -gt 0 ]]; do
  case "$1" in
    --staged-only) staged_only=true; shift ;;
    --no-rebase)   do_rebase=false; shift ;;   # explicit, but default anyway
    --rebase)      do_rebase=true; shift ;;
    -m|--message)  msg="$2"; shift 2 ;;
    *)             msg="${msg:+$msg }$1"; shift ;;
  esac
done
msg="${msg:-$default_msg}"

echo "➤ Repo:   $repo_root"
echo "➤ Branch: $branch"
echo "➤ Remote: ${REMOTE}"
echo "➤ Message: $msg"

# Abort if a rebase/merge is in progress
if [[ -d .git/rebase-merge || -d .git/rebase-apply || -f .git/MERGE_HEAD ]]; then
  echo "❌ Rebase/merge in progress. Resolve it, then re-run."
  exit 2
fi

# Ensure remote exists (portable check)
remote_url="$(git config --get "remote.${REMOTE}.url" || true)"
if [[ -z "${remote_url}" ]]; then
  echo "❌ Remote '$REMOTE' not found. Add it or set REMOTE=..."
  exit 3
fi

# Stage everything unless user wants staged-only
if ! $staged_only; then
  git add -A
fi

# Commit only if there are staged changes
if ! git diff --cached --quiet; then
  git commit -m "$msg"
else
  echo "➤ Nothing to commit."
fi

# Fetch latest refs
git fetch "$REMOTE" --prune

# If no upstream tracking is set, publish and set it
if ! git rev-parse --abbrev-ref --symbolic-full-name "@{u}" >/dev/null 2>&1; then
  echo "➤ No upstream set for $branch — publishing to $REMOTE and tracking it..."
  git push -u "$REMOTE" "$branch"
  echo "✅ Done (first-time push)."
  exit 0
fi

# Pull (explicit remote/branch)
if $do_rebase; then
  git pull --rebase "$REMOTE" "$branch"
else
  # prevent editor prompt for merge message on older Git
  GIT_MERGE_AUTOEDIT=no git pull --no-rebase "$REMOTE" "$branch"
fi

# Push
git push "$REMOTE" "$branch"
echo "✅ Done."

