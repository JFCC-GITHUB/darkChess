# Building Banqi

## Prerequisites

- Godot 4.7.2 (`godot` in PATH), plus `zip`, `unzip`, `tar`.
- Godot 4.7.2 export templates (one-time, below).

## Install export templates (once)

```
curl -L -o /tmp/templates.tpz https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/Godot_v4.7.2-stable_export_templates.tpz
unzip -q /tmp/templates.tpz -d /tmp/godot-templates
mkdir -p ~/.local/share/godot/export_templates/4.7.2.stable
cp -r /tmp/godot-templates/templates/* ~/.local/share/godot/export_templates/4.7.2.stable/
```

`./build` checks for them and prints this hint if they are missing.

## Usage

```
./build [linux|windows|macos|all]    # default: all
```

The version comes from `config/version` in `game/project.godot`. The Linux build
is smoke-checked (unpacked in an empty temp dir, run with `--headless --quit-after 5`).

## Outputs (in `dist/`)

- `banqi-<version>-linux.tar.gz`
- `banqi-<version>-windows.zip` (contains `banqi.exe`)
- `banqi-<version>-macos.zip` (contains `Banqi.app`, universal)

## Unsigned builds

- macOS: right-click `Banqi.app`, choose Open, then Open again.
- Windows: SmartScreen shows "Windows protected your PC": click More info, then Run anyway.

## Manual test checklist (Windows and macOS)

- [ ] Unpack the archive to a fresh folder and start the game
- [ ] Title screen appears
- [ ] Start a match and play it to the end
- [ ] Fighter art and sounds work during a capture
- [ ] Quit cleanly
