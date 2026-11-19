# Project rules

## Git: master is the only lasting branch

- `master` is the only branch that stays. All finished work ends up on `master`.
- Do not create feature branches, speckit feature branches (for example `005-...`), or any other lasting branch, and do not push another branch.
- Background jobs may use a temporary git worktree with its own `worktree-*` branch, because the harness requires it. When the work is done: merge `master` into that branch first (a new worktree starts from an older base), run the tests, merge the branch into `master`, then remove the worktree and delete the branch. Do not leave `worktree-*` branches behind.
- Spec folders under `specs/NNN-name/` are plain directories on `master`, not branches. When a speckit script wants a feature branch, use `SPECIFY_FEATURE_DIRECTORY` or `.specify/feature.json` instead of creating one.
- Commit only when the user asks, except that a background job commits its worktree work so it survives. Never force-push, and do not push unless asked.
