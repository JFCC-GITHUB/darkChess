# Quickstart: Taiwan Menu and Icons

**Feature**: `specs/005-taiwan-menu-icons` | **Date**: 2026-11-19

## Setup

From the repo root:

```text
godot --headless --path game -s res://tests/run.gd
```

Expected: the printed check line ends in `failed 0`, and the process exits 0. The flow checks include the title rows 兩人對弈 and 對電腦, the strength rows 休閒, 標準, 挑戰, and 返回, and a two-player panel that shows 回合：尚未分邊, 紅方對黑方, 悔棋, 認輸, 新局, and 加快或略過戰鬥. The phrases are the list in [phrases.md](./contracts/phrases.md).

Confirm no picture file was added:

```text
find game -type f \( -name '*.png' -o -name '*.jpg' -o -name '*.webp' -o -name '*.svg' -o -name '*.bmp' \)
```

Expected: no paths.

Then:

```text
./play
```

## Scenario A: Chinese title

1. The window opens on 暗棋. The rows are 兩人對弈 and 對電腦. Each row has a pixel icon to the left of the words. The red `>` still blinks on the selected row.
2. Confirm 對電腦. The rows are 休閒, 標準, 挑戰, and 返回, each with its own icon.
3. Confirm 返回. The title returns. No pieces are dealt.
4. Corner pixel blocks decorate the page and do not cover the words or the red mark.

## Scenario B: Chinese match panel

1. Confirm 兩人對弈.
2. Before any flip, the panel reads 回合：尚未分邊 and 紅方對黑方. The trays read 紅方吃子 and 黑方吃子. The quiet line reads 未吃子步數 and a count. The buttons read 悔棋, 認輸, and 新局. The fight row reads 加快或略過戰鬥. Each of those has its own pixel icon. No English word from the phrase list remains.
3. Flip a piece. The turn reads 回合：紅方 or 回合：黑方 to match that piece.
4. Start 對電腦 instead. Before the first flip the sides read 你：尚未分邊 and 對手：尚未分邊. After a red flip they read 你：紅方 and 對手：黑方.

## Scenario C: The same game

1. Play a flip, a legal move, and an illegal click. The board still answers as it does today.
2. 悔棋 restores the previous picture. 認輸 or a finished match shows 紅方勝, 黑方勝, or 和棋.
3. 新局 returns to the Chinese title and hides the board and the panel.
4. The board stays 8 across and 4 down. Discs, the grid, and fights look as they did before this feature. Icons and corner blocks do not cover a square.

## Scenario D: A missing icon

1. If one mask is absent, that phrase's words are still visible and the row or button still works.
2. The other icons still draw.
