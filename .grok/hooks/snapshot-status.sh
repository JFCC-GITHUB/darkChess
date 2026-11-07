#!/usr/bin/env bash
# UserPromptSubmit: remember the dirty tree so Stop can tell new edits from earlier ones.
set -euo pipefail

input=$(cat)
session=$(printf '%s' "$input" | python3 -c 'import json,sys; print(json.load(sys.stdin).get("sessionId") or "default")')
root=$(git rev-parse --show-toplevel)
dir="$root/.git/grok-hooks/$session"
mkdir -p "$dir"
git -C "$root" status --porcelain > "$dir/status-at-prompt"
exit 0
