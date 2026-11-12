# Agent Instructions

## Auto-commit after edits

This repository is a git repo. After you create, modify, or delete any file in this project, you MUST commit the changes before finishing your turn:

1. Finish the edit batch for the current user request.
2. Run `.grok/hooks/auto-commit.sh "<type>: <short description>"` from the repository root. `.opencode/hooks/auto-commit.sh` calls the same script.
   - Use a Conventional Commits style message that describes the change, e.g. `feat: add board state model` or `docs: amend constitution to v1.0.1`.
   - The script stages all changes (`git add -A`) and commits only if something is staged. It is safe to run when nothing changed.
   - Every commit gets a `Signed-off-by: grok-build/grok-4.7` trailer added by the script. Do not remove it or replace it with your own name.
3. If the script fails, report the error to the user. Do not use `git commit --no-verify` or rewrite history to get around it.

Rules:
- Run the commit once per user request, after all edits for that request are done, not after every single file write.
- Do not amend or force-push previous commits.
- Do not commit secrets (`.env`, credentials, tokens). If one appears in the working tree, stop and ask the user before committing.
- Changes that were not made by you are still staged by the script. If the working tree contains unrelated changes you did not make, ask the user before running the script.
