# Proposal

## Why

The game only runs through the Godot editor's runtime (`./play` calls `godot --path game`).
To hand it to someone on macOS, Linux or Windows today they would have to install Godot
and a project checkout. The goal is a normal compiled program per platform: download,
unpack, double-click.

## What Changes

- Add Godot export presets for Windows (x86_64 `.exe`), Linux (x86_64) and macOS
  (universal `.app` in a `.zip`), with the game data embedded in the executable where the
  platform allows it.
- Add a `./build` script that builds one or all targets headlessly into `dist/`
  (already git-ignored) and packs each as a zip or tar.gz named with the game and platform.
- Add a way to install the Godot 4.7.2 export templates once (the script checks for them and
  tells the user the command if they are missing).
- Add a smoke check: a headless run of the Linux build reaches the title screen and exits
  cleanly; the other two targets are checked by file layout only, since they cannot run on
  the build machine.
- Document unsigned-app notes: macOS Gatekeeper and Windows SmartScreen warn on first run.
  Signing and notarization are out of scope.
- No change to gameplay, rules, AI or art.

## Capabilities

### New Capabilities
- `desktop-builds`: the game ships as a self-contained program for Windows, macOS and
  Linux, built reproducibly from the repository with one command.

### Modified Capabilities

None. `openspec/specs/` has no packaging capability yet.

## Impact

- New files: `game/export_presets.cfg`, `build` script, a short `BUILDING.md` section.
- Disk: export templates are about 1 GB once under `~/.local/share/godot/export_templates/`;
  each build is roughly 40 to 90 MB.
- Risks: macOS and Windows builds cannot be run on this Linux machine, so they are untested
  at run time here; unsigned apps show security warnings. Earlier a web export was tried and
  dropped, so this change must not bring web back.
- Assumptions: 64-bit only (Windows x86_64, Linux x86_64, macOS universal); no installer,
  no auto-update, no app store; no custom icon for now (default Godot icon), which can be
  added later.
