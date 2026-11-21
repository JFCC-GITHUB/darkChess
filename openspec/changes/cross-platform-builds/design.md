# Design

## Context

Godot 4.7.2 (project `game/project.godot`, config feature 4.7, 1280x720 minimum window,
GDScript only, no native extensions, no export presets yet). `./play` is
`exec godot --path game -- "$@"`. `dist/` and `build/` are already in `.gitignore`. A web
export was tried and removed; templates for any platform are not installed on this
machine. See proposal.md.

## Goals / Non-Goals

**Goals:**
- One command builds each desktop target; outputs are plain archives.
- Reproducible from a clean checkout plus installed templates.

**Non-Goals:**
- Code signing, notarization, installers, auto-update, app stores.
- Web, mobile, ARM Windows/Linux.
- CI pipeline (can be added later on the existing GitHub remote).

## Decisions

**Godot's own exporter, not another tool.** `godot --headless --path game --export-release
"<preset>" <out>` is the supported route and needs no extra dependency. Alternative:
rewrite in another engine; rejected, the game already works.

**Presets committed in `game/export_presets.cfg`.** Three presets named `Windows`, `Linux`,
`macOS`. Linux and Windows embed the pack (`binary_format/embed_pck=true`) so each is a
single file; macOS keeps the pack inside the `.app` bundle. macOS uses
`application/bundle_identifier` of the form `com.example.banqi` (placeholder, to be changed
by the owner), universal binary, ad-hoc/no signing, `codesign` disabled. Exclude
`tests/*` from export so test code is not shipped (`exclude_filter="tests/*"`).

**`./build` shell script.** Arguments `linux|windows|macos|all` (default `all`). Steps:
check `godot` and the templates directory
(`~/.local/share/godot/export_templates/4.7.2.stable/`); export to `dist/<name>/`; zip
(Windows, macOS) or tar.gz (Linux, keeps the executable bit); print sizes. Plain bash,
same style as `./play`.

**Template install is a documented one-time step**, not done silently: the script prints
the download URL and unpack path. Reason: about 1 GB download, user decision. Alternative:
auto-download from the script; rejected for now.

**Verification.** Linux: run the exported binary with `--headless --quit-after 2` (or a
short script flag) and require exit 0; also check the fighter art loads (the exported pack
must contain the PNG strips and `clips.json`, so imported resources are checked by running
the fighter demo headless for a few frames). Windows and macOS: check the archive layout
(`.exe`, `.app/Contents/MacOS`) only.

**Versioning.** Version string read from `config/version` in `project.godot` (added by this
change, starting at `0.1.0`) and used in archive names.

## Risks / Trade-offs

- [Windows/macOS builds cannot be run here] -> layout check plus a short manual checklist
  in `BUILDING.md`; the owner tests on real machines.
- [Unsigned apps trigger warnings] -> document the one-time bypass (macOS: right-click,
  Open; Windows: More info, Run anyway).
- [Resources not imported before export in a fresh checkout, so assets are missing] ->
  the script runs `godot --headless --path game --import` first.
- [Linux headless export crashes at exit with leaked-resource errors, as the test runner
  does] -> judge success by the files produced and the smoke-run exit code, not by log noise.
- [Templates version must equal the editor version exactly] -> the script reads
  `godot --version` and builds the template path from it.

## Migration Plan

Additive: new files only plus one `config/version` line. Rollback is deleting
`export_presets.cfg`, `build` and the version line.

## Open Questions

- Final bundle identifier and game icon (default Godot icon for now).
- Whether to add a GitHub Actions workflow to build all three on push or tag.
