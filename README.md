# Brick Breaker (x86 Assembly / DOS)

A classic Brick Breaker (Breakout-style) game written entirely in **x86 16-bit assembly** for **DOS**, using **BIOS interrupts** for graphics, sound, and keyboard input. The game runs in VGA Mode 12h (640×480, 16-color) and features three progressively harder levels, animated menu screens, a PC speaker sound engine, and persistent high-score storage.

## Features

- **VGA Mode 12h graphics** (640×480, 16 colors) drawn pixel-by-pixel and via BIOS rectangle fills (`int 10h`).
- **Animated main menu** with a scrolling "tunnel" effect made of nested colored rectangles.
- **Three unique levels**, each escalating in difficulty:
  1. **Level 1 – Normal**: Standard paddle-at-bottom brick breaking with a mid-level paddle-expand power-up.
  2. **Level 2 – Inverted Screen**: The paddle and bricks flip to the top of the screen, ball physics and death zones invert accordingly.
  3. **Level 3 – Inverted Controls**: Left/right controls are swapped, the paddle shrinks, and bricks are randomly resized.
- **4 rows of bricks (7 columns)**, each row rendering a distinct shape overlay (dot, horizontal line, vertical line, box) and awarding different point values.
- **Lives system** (3 lives) with visual feedback and life-loss detection.
- **Score & high-score tracking**, with the high score persisted to disk (`hi.txt`) via DOS file I/O (`int 21h`).
- **PC speaker sound engine** with distinct musical cues for: game start, level complete, brick hit, paddle hit, wall bounce, power-up collected, life lost, and game over.
- **Pause menu** (`P` key) and an in-game instructions screen.
- **Level transition screens** with a bordered "Level Complete" banner between stages.

## Controls

| Key | Action |
|---|---|
| `←` / `→` (arrow keys) | Move paddle left/right (**inverted on Level 3**) |
| `Space` | Launch the ball / continue past transition & game-over screens |
| `P` | Pause / resume the game |
| `Enter` | Start a new game (from menu) |
| `1` | Start a new game (from menu) |
| `3` | View instructions (from menu) |
| `5` / `Esc` | Exit the game |

## Requirements

- **NASM** (Netwide Assembler) to assemble the source.
- A DOS environment to run the resulting binary — either:
  - **DOSBox** (recommended for modern systems), or
  - Real DOS / FreeDOS.

## Building

Assemble the source into a flat `.com` DOS executable (the `org 100h` directive at the top of the file indicates this is a `.com`-style program):

```bash
nasm -f bin source.asm -o BRICK.COM
```

Replace `source.asm` with the actual filename of the assembly source.

## Running

**With DOSBox:**

```bash
dosbox BRICK.COM
```

Or mount the containing folder as a drive in DOSBox and run `BRICK.COM` from the DOS prompt.

**On real DOS/FreeDOS:**

Copy `BRICK.COM` and `hi.txt` (if present, for the saved high score) into the same directory and run:

```
BRICK.COM
```

> Note: The game reads/writes `hi.txt` in its current working directory for high-score persistence. If the file doesn't exist yet, it will be created automatically the first time a score is saved.

## Code Structure

The single source file is organized into logical sections:

| Section | Purpose |
|---|---|
| `main` / `menu` | Entry point, video mode setup, animated main menu loop |
| `new_game_start` / `level_loop` | Core game loop orchestrating each of the 3 levels |
| `level_transition_screen` | "Level Complete" interstitial screen |
| **File I/O** (`load_highscore`, `save_highscore`) | Persists high score to `hi.txt` via `int 21h` |
| **Game Logic Setup** (`reset_game`, `prepare_next_level`, `lvl2_setup`, `lvl3_setup`, `update_ui_pos`) | Initializes/reconfigures paddle, ball, bricks, and UI per level |
| **Drawing** (`draw_tunnel`, `drawpaddle`, `drawbricks`, `draw_brick_shape`, `drawball`, `drawborder`, etc.) | All VGA rendering routines using BIOS `int 10h` |
| **Physics & Collision** (`check_4_rows`, `checkbrick_generic`, `hit_brick_logic`, `checkpaddle`, `moveball`) | Ball movement, brick/paddle collision detection, scoring, power-ups |
| **Input** (`takeinput`, `paddlerigth`, `paddleft`, `pause_game`) | Keyboard polling via `int 16h`, paddle movement, pause handling |
| **Sound Engine** (`makesound` and `sound_*` routines) | Direct PC speaker (port `61h`/`43h`) tone generation for each game event |
| **UI/Text** (`showscore`, `show_level_num`, `show_lives`, `print_string_at`, `print_num_at`) | On-screen text and numeric rendering |
| `gameover` / `exit_game` | End-of-game screen and clean program exit |
| `section .data` / `section .bss` | Game state variables, brick layout tables, and string constants |

## Known Design Notes

- Brick collision zones and paddle geometry are hard-coded pixel ranges tuned specifically for the 640×480 Mode 12h layout.
- `is_inverted` toggles an alternate code path for Level 2's flipped screen (bricks near the bottom, paddle at top, inverted collision/death checks).
- Level 3 reuses the normal (non-inverted) layout but swaps left/right input handling and randomly shrinks brick widths based on column index.
