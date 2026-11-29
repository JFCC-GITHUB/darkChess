# desktop-builds Specification

## Purpose

Defines how the game is packaged as a self-contained program for Windows, macOS and Linux, so a player can run it without installing Godot.

## Requirements

### Requirement: One build per desktop platform
The repository SHALL build a runnable program for each of Windows (x86_64), macOS (universal) and Linux (x86_64) from the same source, using Godot export presets checked into the repository.

#### Scenario: Build a single target
- **WHEN** the maintainer runs `./build linux`
- **THEN** `dist/` contains a Linux archive holding an executable that starts the game

#### Scenario: Build all targets
- **WHEN** the maintainer runs `./build all`
- **THEN** `dist/` contains one archive each for Windows, macOS and Linux, named with the game name, version and platform

### Requirement: Builds are self-contained
A built program SHALL run without Godot installed and without the source tree, with all game data (scenes, scripts, fighter art, sounds) included.

#### Scenario: Run away from the project
- **WHEN** the Linux archive is unpacked in an empty directory and its executable is started
- **THEN** the title screen appears and the fight art and sounds work

### Requirement: Missing templates are reported clearly
The build SHALL stop with a message naming the missing export templates and the exact command to install them, instead of a raw engine error.

#### Scenario: Templates not installed
- **WHEN** `./build` runs and the export templates for the installed Godot version are absent
- **THEN** it exits non-zero and prints how to install them

### Requirement: Build output checked
Each build SHALL be checked before it is reported as done: the expected files exist, and the Linux build starts headlessly and exits with success.

#### Scenario: Smoke check passes
- **WHEN** the Linux build finishes
- **THEN** the script runs it headlessly with a quit flag and reports success only if it exits with code 0

### Requirement: Same behavior as the editor run
A built program SHALL behave like `./play`, including command-line options such as `--fighter-demo`.

#### Scenario: Option passes through
- **WHEN** the Linux build is started with `--fighter-demo`
- **THEN** it opens the fighter demo like `./play --fighter-demo` does
