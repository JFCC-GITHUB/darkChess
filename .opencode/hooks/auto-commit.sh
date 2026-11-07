#!/usr/bin/env bash
# Kept so older instructions still work. The Grok copy is the one to run.
set -euo pipefail
root="$(git rev-parse --show-toplevel)"
exec "$root/.grok/hooks/auto-commit.sh" "$@"
