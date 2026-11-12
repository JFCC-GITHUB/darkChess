# Agent workflow

## Auto-commit

After you create, modify, or delete files for the current request, run `.grok/hooks/auto-commit.sh "<type>: <short description>"` once, from the repo root, after the edit batch is finished.

- Conventional Commits message. The script adds `Signed-off-by: grok-build/grok-4.7`. Leave that trailer as the script writes it.
- The script runs `git add -A` and commits only when the index has changes.
- If it fails, report the error. Do not use `--no-verify`, amend, or force-push.
- If the tree contains secrets (`.env`, credentials, tokens) or changes you did not make, do not run the script. Name the paths and ask first.
- A Stop hook compares `git status` to the snapshot taken when the prompt arrived. It blocks the turn while new uncommitted paths remain and the tree was clean at the start.

`.opencode/hooks/auto-commit.sh` delegates to the script above.

## Speckit

Feature work uses the skills under `.grok/skills/`. Invoke them in this order when the user is specifying a feature:

1. `speckit-constitution` when principles are missing or the user wants them changed
2. `speckit-specify` from the feature description
3. `speckit-clarify` when the spec still has open questions
4. `speckit-plan` for design artifacts
5. `speckit-tasks` for `tasks.md`
6. `speckit-analyze` after tasks exist (read-only)
7. `speckit-implement` to execute tasks
8. `speckit-converge` only after implement, to append remaining work
9. `speckit-checklist` and `speckit-taskstoissues` when the user asks for a checklist or GitHub issues

Read the matching `SKILL.md` and follow it. Do not rewrite `spec.md` or `plan.md` from `speckit-converge`.
