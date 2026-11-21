# Tasks

## 1. Presets and version

- [ ] 1.1 Add `config/version="0.1.0"` to `game/project.godot` and create `game/export_presets.cfg` with `Windows`, `Linux` and `macOS` presets (embed pack where supported, exclude `tests/*`, 64-bit, macOS universal unsigned); verify `godot --headless --path game --export-release Linux` is accepted by the engine once templates exist and `tests/*` is absent from the pack
- [ ] 1.2 Document installing the Godot 4.7.2 export templates in `BUILDING.md`; verify the documented command works and the templates directory then exists

## 2. Build script

- [ ] 2.1 Write `./build [linux|windows|macos|all]`: check Godot and templates (clear message and non-zero exit if missing), run `--import`, export to `dist/`, pack into zip or tar.gz named `banqi-<version>-<platform>`; verify `./build linux` produces `dist/banqi-0.1.0-linux.tar.gz` and a missing-templates run prints the install hint
- [ ] 2.2 Build Windows and macOS targets; verify the Windows archive holds an `.exe` and the macOS archive holds `Banqi.app/Contents/MacOS/`

## 3. Checks

- [ ] 3.1 Add a smoke check to `./build linux`: run the unpacked binary headlessly with a quit flag from an empty directory; verify exit code 0 and that the title scene loaded
- [ ] 3.2 Verify the Linux build opens the fighter demo with `--fighter-demo` and that fighter art and sounds load from the embedded pack
- [ ] 3.3 Run the existing test suite; verify `checks N failed 0` (no regression from the presets or version line)

## 4. Hand test

- [ ] 4.1 Run the Windows and macOS archives on real machines (owner) following the `BUILDING.md` checklist; verify the title screen and one full match work on each
