# Project rules

## Git: master only

- This project uses a single git branch: `master`.
- Do not create, switch to, or push any other branch. This includes feature branches, `worktree-*` branches, and speckit feature branches (for example `005-...`).
- Do not use git worktrees or EnterWorktree. Edit and commit directly on `master`.
- Spec folders under `specs/NNN-name/` are plain directories on `master`, not branches. When a speckit script wants a feature branch, use `SPECIFY_FEATURE_DIRECTORY` or `.specify/feature.json` instead of creating one.
- Commit to `master` only when the user asks. Never force-push.
