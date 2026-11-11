# Research: One-Script Banqi Game

**Feature**: `specs/002-gdscript-migration` | **Date**: 2026-11-09

## Decision 1: Host and language

- **Decision**: GDScript on Godot 4.7.2 stable. The binary on this machine is `godot` reporting `4.7.2.stable.fedora`.
- **Rationale**: The requester asked for GDScript. Godot is the application that runs it, and 4.7.2 is already installed, so the plan does not pick a version nobody can run.
- **Alternatives considered**: Staying on TypeScript and PixiJS keeps the current game but leaves two languages, which the spec forbids. C# on Godot would be a second language beside the editor's usual script. Godot 3 uses an older script dialect and is not what is installed.

## Decision 2: Where the new game lives

- **Decision**: A Godot project in `game/`, beside the current `src/` tree. Delete `src/`, the Vitest `tests/`, Vite, and `package.json` only after the quickstart passes.
- **Rationale**: The spec requires one game at the end, and a comparison window until the new match matches the old one. Putting the project in a subfolder avoids mixing `project.godot` with the Node files during the port.
- **Alternatives considered**: Replacing `src/` in the first commit removes the reference game before parity is shown. A separate repository splits the specs from the code they describe.

## Decision 3: Rules without the picture

- **Decision**: `game/engine/*.gd` extends `RefCounted`. Functions take and return dictionaries described in `data-model.md`. They do not use nodes, tweens, input, or `get_tree()`. `game/presentation/` is the only code that does.
- **Rationale**: Constitution Principle II demands a headless rules check. `RefCounted` scripts load under `godot --headless` with no scene. Dictionaries keep the notation encoder and the tests free of Godot node types.
- **Alternatives considered**: Putting rules on a `Node` forces a scene tree for every test. Inner classes that extend `Node` leak the same coupling. One autoload that both shuffles and draws the board mixes the two jobs the spec separates.

## Decision 4: How tests run

- **Decision**: `game/tests/run.gd` is a plain script. `godot --headless --path game -s res://tests/run.gd` runs it and exits 0 when every assertion holds, 1 otherwise. No GUT and no gdUnit4.
- **Rationale**: The checks are equality on moves, boards, and notation. A plugin would be a second install step for a few dozen comparisons. Principle V says not to add a framework the tests do not need.
- **Alternatives considered**: gdUnit4 is the common Godot test tool and brings a runner, mocks, and an editor dock the rules do not need. Porting Vitest into the Godot tree would keep TypeScript, which this feature removes.

## Decision 5: Computer reply timing

- **Decision**: After the human ply, wait 0.4–1.0 s on a scene timer, then run `choose_ai_move` on `WorkerThreadPool` with a 500 ms deadline. The deadline is read before every child move, including inside the recursive search, and the function returns the best move found so far. The main thread applies that move and redraws before any fight starts. Pacing plus search stays inside 1.5 s. The fight uses its own 1.2 s budget and does not gate the board update.
- **Rationale**: Spec SC-002 and SC-003 are separate clocks. The current TypeScript loop waits out a capture animation before `paint`, so a capture reply cannot meet 1.5 s. Applying the move first, and drawing during the worker search, meets both clocks. Checking the clock inside the move loop stops one deep branch from running past the budget, which the current search allows.
- **Alternatives considered**: Searching on the main thread freezes the board, which FR-006 forbids. Counting the fight inside the 1.5 s reply makes the 1.2 s animation illegal. A fixed sleep with no deadline brings back the overshoot.

## Decision 6: Notation

- **Decision**: Keep the 001 string exactly: `<pieces> <hidden-mask> <turn>`. Pieces are 32 characters, row-major, `K A E R H C S` for General through Soldier, upper case Red, lower case Black, `*` empty. The mask is 32 characters, `1` face-down and `0` face-up or empty. Turn is `R`, `B`, or `-` before the first flip.
- **Rationale**: Undo already stores this snapshot. Headless tests can paste positions from the current suite without a translator. Xiangqi FEN cannot hold hidden pieces.
- **Alternatives considered**: A Godot-only `ConfigFile` or JSON blob is harder to diff in a failing test. A new compact bitfield would not match positions already written down.

## Decision 7: Fights and input

- **Decision**: Four procedural fights in `fights.gd`, drawn with Godot nodes and tweens, no imported art: Melee, Artillery (cannon), Royal (General captures), GiantSlayer (Soldier takes General). Default length 1.2 s. Skip or the fast-fights toggle jumps to the end state in under 0.2 s. Pointer input is one path for mouse and touch: tap face-down to flip, tap own face-up piece to mark legal squares, tap a marked square to move.
- **Rationale**: The spec asks for the same four fights and the same tap flow, and for the result to look at least as clear as today. Procedural drawing avoids an art dependency the current game does not have.
- **Alternatives considered**: Playing the old PixiJS timelines from GDScript keeps a second renderer. Sprite sheets add files the spec does not ask for. Waiting until the fight ends to move the piece fails the 1.5 s reply clock on captures.

## Decision 8: What "one script" means in the tree

- **Decision**: Every behavior ships as GDScript. Several `.gd` files are allowed, split by job (rules, board, match, opponent, welcome list, board view, fights, HUD). No file in `game/` uses another language. The TypeScript sources are deleted in the last slice.
- **Rationale**: The spec says a maintainer must not need a second language. It does not say the whole game is one physical file. Splitting by job keeps the rules file runnable without the view, which Principle II requires.
- **Alternatives considered**: One giant script would make the headless test import the fight code. Leaving the Vitest files "for reference" leaves a second language in the repo after the feature is done.

## Decision 9: Welcome screen

- **Decision**: The main scene opens on a full-screen title layer drawn by `game/presentation/welcome.gd`. The background is a flat dark fill. The title is the game name, centered. Under it, a vertical list uses Godot's built-in font at a large size. A marker such as `>` sits on exactly one row and blinks. Rows on the first list are "Two players" and "Versus computer". Confirming the second row replaces the list with "Casual", "Standard", "Challenging", and "Back". Up and Down, or W and S, move the marker and stop at the ends. Enter or Space confirms. A pointer click on a row marks it and confirms it. Esc on the strength list goes back. No match exists until confirm. "New match" and the end of a finished match hide the board and show this list again. The layer does not load art files and does not call `new_match` until confirm.
- **Rationale**: The requester asked for an old-school title where you pick how to play before the game starts. A marked row, a blink, and a confirm key are the whole arcade pattern. A built-in font keeps the screen free of a font or sprite pack, which the board and fights also avoid. Keeping the list out of `game/engine/` leaves the headless rules run unchanged.
- **Alternatives considered**: Buttons scattered on the board, which is what the current browser game does, skip the title the requester asked for. A second Godot scene file adds a load step for two labels. A pixel-font download adds an asset the rest of the game does not use. Putting the menu index inside the match dictionary would write presentation state into the rules.
