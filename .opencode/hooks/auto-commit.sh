#!/usr/bin/env bash
# Stage all changes and commit them if there is anything to commit.
# Usage: .opencode/hooks/auto-commit.sh "short description of the change"
set -euo pipefail

message="${1:-chore: auto-commit agent edits}"
signature="${AGENT_SIGNATURE:-opencode/claude-haiku-5-5}"
repo_root="$(git rev-parse --show-toplevel)"
cd "$repo_root"

git add -A

if git diff --cached --quiet; then
  echo "auto-commit: nothing to commit"
  exit 0
fi

git commit --quiet -m "$message" -m "Signed-off-by: $signature"
echo "auto-commit: committed $(git rev-parse --short HEAD): $message"
