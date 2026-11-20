# pixel-fighter-animations Specification

## Purpose

Dramatize every capture with pixel-art fighters for each piece rank, so a capture reads as a short duel between two heroes while turn flow, skipping and rules stay unchanged.

## Requirements

### Requirement: Fighter per rank and side
The game SHALL provide a pixel-art fighter for each of the seven ranks (General, Advisor, Elephant, Chariot, Horse, Cannon, Soldier), shown in the color of the piece's side.

#### Scenario: Red and black versions
- **WHEN** a red piece and a black piece of the same rank fight
- **THEN** both are shown as the same rank's fighter, each in its own side's colors, and they are visually distinguishable

#### Scenario: Ranks look different
- **WHEN** fighters of any two different ranks are shown
- **THEN** their silhouettes are distinguishable at the in-game size

### Requirement: Fighter animation states
Each fighter SHALL have idle, attack, hurt and death animations.

#### Scenario: Capture sequence
- **WHEN** a capture fight plays
- **THEN** the attacker plays idle then attack, and the defender plays idle, then hurt, then death, in that order

### Requirement: Capture plays as a duel
Every capture SHALL play a fight in which the attacker and the captured piece appear as fighters facing each other, and the captured piece's glyph SHALL then go to its tray as before.

#### Scenario: Normal capture
- **WHEN** a piece captures an enemy piece by moving onto it
- **THEN** the two fighters appear, the attacker strikes, the defender is hurt and falls, and the captured glyph moves to its tray

#### Scenario: Board result is unchanged
- **WHEN** a fight finishes
- **THEN** the board, turn and captured pieces are exactly what the rules produced, with no change caused by the animation

### Requirement: Archetype choreography
The existing four fight archetypes (melee, artillery, royal, giant-slayer) SHALL each have distinct choreography on the fighter stage.

#### Scenario: Cannon bombardment
- **WHEN** a Cannon captures over a screen
- **THEN** the Cannon fighter stays in place and fires, and the strike reaches the defender from range

#### Scenario: Soldier defeats General
- **WHEN** a Soldier captures a General
- **THEN** the giant-slayer choreography plays, and the small Soldier fighter visibly overcomes the larger General

### Requirement: Skip and fast fights
Fights SHALL keep the existing skip and fast behavior: a skipped or fast fight finishes quickly, and every fight, however it ends, SHALL signal completion exactly once.

#### Scenario: Player skips a fight
- **WHEN** a fight is playing and the player skips it
- **THEN** it reaches its end state within a short fixed time, and play continues normally

#### Scenario: Fast fights setting
- **WHEN** the skip-fights setting is on and a capture happens
- **THEN** the fight plays in its fast form and still completes

#### Scenario: Fight aborted
- **WHEN** a fight is aborted, for example by leaving the match
- **THEN** it stops, nothing is left on screen, and completion is signaled once

### Requirement: Readable pixel style
Fighters and fight effects SHALL be drawn as crisp pixel art with no smoothing, using the game's existing palette family.

#### Scenario: Scaling
- **WHEN** fighters are shown at any supported window size
- **THEN** pixels stay sharp and are scaled by whole-number factors where the layout allows

### Requirement: Fight sounds follow the duel
A staged fight SHALL play a swing sound as the attacker strikes, a hit sound at the moment of impact, a fall sound as the defender goes down, and the tray move sound as the glyph slides away. A skipped or fast fight SHALL play no per-moment sounds and use the single fight sound instead.

#### Scenario: Normal staged fight
- **WHEN** a staged fight plays at normal speed
- **THEN** swing, hit, fall and slide sounds play once each, in that order, aligned with the animation

#### Scenario: Skipped or fast fight
- **WHEN** a staged fight is skipped or fast fights are on
- **THEN** no per-moment sounds play and the single fight sound is used
