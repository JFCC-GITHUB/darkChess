# Project rules

## Git: master is the only lasting branch

- `master` is the only branch that stays. All finished work ends up on `master`.
- Do not create feature branches, speckit feature branches (for example `005-...`), or any other lasting branch, and do not push another branch.
- Background jobs may use a temporary git worktree with its own `worktree-*` branch, because the harness requires it. When the work is done: merge `master` into that branch first (a new worktree starts from an older base), run the tests, merge the branch into `master`, then remove the worktree and delete the branch. Do not leave `worktree-*` branches behind.
- Spec folders under `specs/NNN-name/` are plain directories on `master`, not branches. When a speckit script wants a feature branch, use `SPECIFY_FEATURE_DIRECTORY` or `.specify/feature.json` instead of creating one.
- Commit only when the user asks, except that a background job commits its worktree work so it survives. Never force-push, and do not push unless asked.

## Releasing (the owner allowed Claude Code to merge its release PR, 2026-12-17)

When the owner asks for a release, Claude Code does every step itself:

1. Bump the version in `game/project.godot` (`config/version`) and in `game/export_presets.cfg` (`file_version`, `product_version`, `short_version`, `version`), on a short-lived `claude/release-<version>` branch.
2. Open a pull request into `master` and squash-merge it without asking first. The owner approved this on 2026-12-17. A release PR's branch is the one exception to "do not push another branch".
3. The merge starts the `Release` workflow, which builds the web zip, creates tag `v<version>` and the GitHub release on the merged commit, then runs `Pages`. Do not push tags: the cloud git proxy refuses them, and the workflow makes the tag.
4. Check that `Release` and `Pages` succeeded and the release exists, then report the live URL `https://jfcc-github.github.io/darkChess/`. If a run fails, fix it in a new PR.
