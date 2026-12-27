# User guide

[Po polsku](USER_GUIDE.pl.md) · [Back to the README](../README.md)

## What you need

- A MiSTer with an **SDRAM module** (any size). The Z88 has a 4 MB address space, and the core keeps all of it in the SDRAM.
- A Z88 ROM image of your own: [roms/README.md](../roms/README.md).

## Installation

1. Copy `Z88_YYYYMMDD.rbf` to `_Computer` on the SD card (or use the downloader file, see the README).
2. Copy your ROM image to `games/Z88/boot.rom`. A 128 KB file is an original ROM (OZ 2.2 to 4.0); a 512 KB file is a newer OZ
   (4.2 to 4.7.1).
3. Make the RAM file `games/Z88/boot.vhd`: run `z88_setup` from the Scripts menu, or make an empty file of 512 KB yourself.
4. Start the core from the MiSTer menu. The Z88 shows the Index.

## Your files: the RAM file

A real Z88 keeps its files in battery-backed RAM. The core keeps that RAM in the file `games/Z88/boot.vhd`:

- When the core starts, it loads the file into the RAM and the Z88 does a soft reset. Your files are there; programs that
  were open are closed, as after the reset button of a real Z88.
- **The RAM is written to the file every time you open the menu (F12)**, and with the menu entry "Save RAM to the file
  now". The Z88 stands still for about a second meanwhile. So: open the menu before you switch off or load another core.
- Without the file the core works, but everything is lost when it is closed.
- "Mount RAM file" in the menu chooses another file. A copy of `boot.vhd` is a backup of the whole Z88.

## The screen

The core sends a 640x360 picture, which a 1920x1080 screen shows enlarged exactly 3 times. The Z88 LCD (640x64) is the strip near
the top. Under it is a panel with the key map in large letters. **F4** hides the panel (the LCD then moves to the middle) and
shows it again.

## Keys

| Z88 key | PC key |
|---|---|
| INDEX | F2 |
| MENU | F3 |
| HELP | F1 |
| DIAMOND (◇) | Ctrl |
| SQUARE (□) | Alt |
| DEL | Backspace or Delete |
| ESC, TAB, CAPS LOCK, ENTER, arrows | the same keys |
| £ | ` (left of 1) |
| both SHIFT keys | switch the Z88 off and on |

All other keys are in the same places as on a PC keyboard with the US layout (for example Shift+2 gives `@`).

## The menu (F12)

| Entry | Meaning |
|---|---|
| Load ROM | loads another ROM image and restarts the Z88 |
| Mount RAM file | chooses the file that holds the RAM; it is loaded at once |
| Save RAM to the file now | writes the RAM to the file (opening the menu does the same) |
| Internal RAM | 512 KB, 128 KB or 32 KB; takes effect after a reset |
| Clock | From MiSTer: the Z88 clock shows the date and time of the MiSTer and cannot be set by hand. Z88 only: the clock starts from the date of the ROM and you set it in the Clock program |
| Key panel (F4) | shows or hides the key panel |
| Reset | the reset button of the Z88: a soft reset, files in the RAM stay |
| Hard reset | reset with the card flap open: OZ erases the RAM |
| Debug strip | for developers: a row of squares at the top with the state of the core (reset, SDRAM, program counter) |

## Not there yet

See the [plan](PLAN.md): there are no cards in the slots and no serial port.
