#!/usr/bin/env bash
# Stop: if this turn left new uncommitted paths, send the agent back to commit them.
set -euo pipefail

input=$(cat)
eval "$(printf '%s' "$input" | python3 -c '
import json, shlex, sys
d = json.load(sys.stdin)
print("reason=" + shlex.quote(str(d.get("reason") or "")))
print("session=" + shlex.quote(str(d.get("sessionId") or "default")))
print("active=" + ("1" if d.get("stopHookActive") else "0"))
')"

# Session teardown has no turn left to continue.
if [ "$reason" != "end_turn" ]; then
  exit 0
fi

root=$(git rev-parse --show-toplevel)
dir="$root/.git/grok-hooks/$session"
before="$dir/status-at-prompt"
after=$(mktemp)
trap 'rm -f "$after"' EXIT
git -C "$root" status --porcelain > "$after"

if [ ! -f "$before" ]; then
  cp "$after" "$before" 2>/dev/null || true
  : > "$before"
fi

new=$(comm -13 <(sort "$before") <(sort "$after") || true)
if [ -z "$new" ]; then
  exit 0
fi

if printf '%s\n' "$new" | grep -Eiq '(^|/)(\.env|credentials|.*token.*|.*secret.*)($|[[:space:]])'; then
  if [ "$active" = "1" ]; then
    exit 0
  fi
  printf '%s\n' '{"decision":"block","reason":"This turn left uncommitted paths that look like secrets (.env, credentials, tokens). Do not run auto-commit. Tell the user which paths they are and wait."}'
  exit 0
fi

before_dirty=0
if [ -s "$before" ]; then
  before_dirty=1
fi

if [ "$before_dirty" = "1" ]; then
  if [ "$active" = "1" ]; then
    exit 0
  fi
  printf '%s\n' '{"decision":"block","reason":"This turn added uncommitted paths, and the tree was already dirty with changes you did not make. Do not run .grok/hooks/auto-commit.sh (it stages everything). List the new paths and the pre-existing ones, and ask the user before committing."}'
  exit 0
fi

printf '%s\n' '{"decision":"block","reason":"This turn left uncommitted project files. Finish the edit batch, then run .grok/hooks/auto-commit.sh once with a Conventional Commits message. Do not amend, force-push, or use --no-verify. The script adds the Signed-off-by trailer."}'
exit 0
