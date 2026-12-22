# Building Banqi 🇹🇼

**English** | [正體中文](BUILDING.zh-TW.md)

## Prerequisites

The build host must be **Linux** (the `./build` script is a bash script that uses GNU `timeout`,
`zip`, `unzip` and `tar`). The `./play` script is bash too.

- Godot 4.7.2 (`godot` in `PATH`), plus `zip`, `unzip`, `tar`.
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
./build [linux|windows|macos|web|all]    # default: all
```

The version comes from `config/version` in `game/project.godot`. The Linux build
is smoke-checked (unpacked in an empty temp dir, run with `--headless --quit-after 5`).
`./build` refuses to run if `LICENSE`, `LICENSES/` or `THIRD_PARTY_LICENSES.txt` is missing.

## Outputs (in `dist/`)

- `banqi-<version>-linux.tar.gz` (x86-64)
- `banqi-<version>-windows.zip` (contains `banqi.exe`, x86-64)
- `banqi-<version>-macos.zip` (contains `Banqi.app`, universal, ad-hoc signed)
- `banqi-<version>-web.zip` (the web build; unzip it into any static web folder)

Every archive also contains `LICENSE`, `LICENSES/` and `THIRD_PARTY_LICENSES.txt`.
The Godot license requires its notice to ship with the game, and the font and the
noncommercial licenses must travel with it too.

## Hosting the web build

The web build uses threads, which browsers only allow on a page that is "cross-origin isolated".

- **Preview:** the same `Pages` workflow also builds the latest `master` under `/lab/`, to try on a phone before a release.
- **GitHub Pages** (the project's own setup): the `Pages` workflow publishes the web zip from
  the latest release. The build's service worker adds the needed headers, so no server
  setup is needed. The first visit reloads once.
- **Your own server:** serve the unzipped folder over **HTTPS**. For the smoothest start, also
  send `Cross-Origin-Opener-Policy: same-origin` and `Cross-Origin-Embedder-Policy: require-corp`.
- **Try it locally:** `python3 -m http.server --directory dist/web`, then open
  `http://localhost:8000`. Do not open `index.html` from a folder (`file://`).
- Firefox private windows block service workers, so the threaded build does not start there.

## Unsigned builds

- macOS: open `Banqi.app` once, then go to System Settings → Privacy & Security and choose Open Anyway.
  (On macOS 15 and later the old right-click → Open shortcut no longer works.) Or run
  `xattr -dr com.apple.quarantine Banqi.app`. The app is ad-hoc signed but not notarized.
- Windows: SmartScreen shows "Windows protected your PC": click More info, then Run anyway.

## Manual test checklist (Windows, macOS, Safari and phones were never tested by the author)

- [ ] Unpack the archive to a fresh folder and start the game
- [ ] Title screen appears with Chinese text (no hex boxes)
- [ ] Start a match against the computer at "master" and play it to the end
- [ ] Fighter art and sounds work during a capture
- [ ] Quit cleanly
- [ ] Web: the page reloads once on the first visit, then the game starts; the browser tab does not freeze while the computer thinks
