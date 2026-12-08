<p align="center">
  <img src="assets/logo.png" alt="Pixel-art space invader" width="170">
</p>

<h1 align="center">ASM Space Invaders</h1>

<p align="center">
  Space Invaders in 8086 assembly. One DOS <code>.COM</code> file, about 1.6 KB, drawn with BIOS calls only.
</p>

<p align="center">
  <img alt="x86 assembly" src="https://img.shields.io/badge/language-x86%20assembly-blue">
  <img alt="Runs on DOS" src="https://img.shields.io/badge/runs%20on-DOS%20%2F%20DOSBox-lightgrey">
  <img alt="MIT license" src="https://img.shields.io/badge/license-MIT-green">
</p>

You move along the bottom, twelve invaders move around above you, and everybody shoots. Hit one and it blows up. Get hit and the game is over. Pick a difficulty, press `R` to try again.

It is based on [flxbe/asm-space-invaders](https://github.com/flxbe/asm-space-invaders), a floppy-boot version. I rewrote it to run under DOS, so there is no bootloader any more and the code lives in three files instead of nine. More on that under [Credits](#credits).

## Run it

You need three things:

- [Git](https://git-scm.com/)
- [DOSBox](https://www.dosbox.com/)
- Borland **TASM 4.1** and **TLINK 7.1**. They are not in this repo because I can't redistribute them.

### 1. Clone

```bash
git clone https://github.com/<your-username>/asm-space-invaders.git
cd asm-space-invaders
```

Copy `TASM.EXE` and `TLINK.EXE` into the `tools/` folder.

### 2. Build and start it in DOSBox

Open DOSBox and mount the project folder as a drive:

```
mount c /path/to/asm-space-invaders
c:
build
build\invaders
```

On Windows the mount line looks like `mount c C:\Users\you\asm-space-invaders`.

`build` runs TASM and TLINK and leaves `build\invaders.com`. If you only want to play and already have the `.com`, this skips the mount:

```bash
dosbox build/invaders.com
```

### Controls

| Key | Action |
|---|---|
| Left / Right arrow | Move |
| Space | Shoot |
| 1 / 2 / 3 | Pick Easy, Medium or Hard on the menu |
| R | Restart after a win or a loss |
| Esc | Quit to DOS (works on every screen) |

### Flicker or slow redraw

The game clears the screen and redraws every character through the BIOS on every frame, so it flickers when DOSBox emulates a slow CPU. Type this at the DOSBox prompt:

```
cycles max
```

`Ctrl+F12` raises the speed one step at a time. This makes the emulated CPU faster, so the flicker gets shorter. If the game now feels too fast, `cycles 10000` (or `Ctrl+F11` to step down) brings it back.

## Difficulty

The levels differ in one thing: how often the invaders shoot. Speed and count are the same on all three.

| Level | `shoot_every` | All invaders fire every |
|---|---|---|
| Easy | 6 | 7 moves |
| Medium | 4 | 5 moves |
| Hard | 2 | 3 moves |

The invaders move once every 41 frames, and when the counter hits `shoot_every` every living invader fires at once.

## Project layout

```
asm-space-invaders/
├── src/
│   ├── invaders.asm   the game: menus, main loop, player, invaders, bullets
│   ├── lib.asm        helpers: input, drawing, movement, the bullet list
│   └── data.asm       constants, texts, tables, variables
├── assets/
│   └── logo.png
├── build/             output goes here (ignored by git)
├── tools/             put TASM.EXE and TLINK.EXE here (ignored by git)
├── build.bat
├── LICENSE
└── README.md
```

`invaders.asm` pulls the other two in with `include`, so TASM only ever assembles that one file.

## How it works

One frame, in order: read a key, move the bullets, move the player, move the invaders, clear the screen, draw everything, check for a win or a loss, sleep 5 ms. Then again.

A few details that might surprise you:

- Positions are a single 16-bit value, `DH` = row and `DL` = column. Comparing two positions is one `cmp`, and a position of `0` means the object is destroyed.
- A bullet is three bytes: a status (`p` yours, `i` theirs, `#` exploding) and a position. The bullet list is just memory that grows from the label `bullets`, so that label must stay the last thing in `invaders.asm`.
- Bullets move every 29 frames and invaders every 41. Invaders are only tested for hits when they move, so a bullet can sit on top of one for a while before anything happens. I left that as it was in the original.
- Everything goes through BIOS interrupts: `10h` for the screen, `16h` for the keyboard, `15h` for the delay. There is no direct video memory access.

The code only uses 8086 instructions (assembled with `.8086`), though `int 15h` function `86h` for the delay needs an AT-class BIOS, so a real XT would need a different delay.

## Troubleshooting

- **`Can't locate file: data.asm`**: TASM looks in the current folder. `build.bat` handles that, but if you call `tasm` yourself, run it from inside `src/`. In DOSBox, files you copied after `mount` may not show up until you press `Ctrl+F4`.
- **`Invalid target` from TLINK**: the option is lowercase, `/t`. Check Caps Lock.
- **`data below initial CS:IP defined`**: the program has to start at `100h`. That is why `invaders.asm` begins with an `entry_point:` label on the first `jmp`, and ends with `end entry_point` instead of `end start`.

## Credits

The game logic and the screen layout come from [Felix Bernhardt's asm-space-invaders](https://github.com/flxbe/asm-space-invaders) (MIT), which in turn thanks [blue-9](https://github.com/blue-9) for contributions, Peter Mikkelsen's [ASM Snake project](https://gitlab.com/pmikkelsen/asm_snake) and [OSDev.org](http://wiki.osdev.org/Main_Page).

What changed here:

- The bootloader and the floppy image are gone. The game is a DOS `.COM` program now.
- Nine source files became three.
- Arrow keys instead of `A`/`D`, `Esc` to quit, your own bullets are drawn in white.
- Rewritten for Borland TASM.

I checked the rewrite against the original frame by frame on an x86 emulator before adding the arrows, the white bullets and `Esc`.

## License

MIT, see [LICENSE](LICENSE). The original copyright notice stays because most of the game is still Felix's.
