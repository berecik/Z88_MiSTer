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

## Cards in slots 1-3

A card is a file with the contents of its chip, from the first byte to the last, without any header (the same as the
`.epr` files of the OZvm emulator). Its size is 32 KB to 1 MB (a power of two); a smaller card repeats through its slot,
as in a real Z88.

1. In the menu open **Cards in slots 1-3**.
2. Choose the **chip** of the slot first, then mount the file with **Card in slot N**.
3. To take the card out, go to the same entry and press Backspace.

| Chip | What it is | Writing |
|---|---|---|
| EPROM | application cards and EPROM file cards | only in slot 3, by the EPROM commands of the Filer (as in a real Z88); bits can only be cleared, there is no eraser |
| RAM | RAM card; a new one is a file filled with zeros | yes; the Z88 is reset when the card goes in or out, because OZ takes RAM cards only at a reset |
| Flash AMD | AMD 29F010B (128 KB), 29F040B (512 KB), 29F080B (1 MB); a new one is a file filled with FF | yes, in every slot |
| Flash Intel | Intel 28F004S5 (512 KB), 28F008SA (1 MB); a new one is a file filled with FF | only in slot 3 (it needs the programming voltage, as in a real Z88) |

For the other cards the core opens the card flap, changes the card and closes the flap, so OZ notices the change.

Files named `games/Z88/boot1.vhd`, `boot2.vhd` and `boot3.vhd` are put into slots 1, 2 and 3 when the core starts. The chip
types are kept with the other settings (save them in the MiSTer menu).

**Changed cards are written back to their files when you open the menu (F12)**, like the internal RAM. A file that is
read-only on the SD card is never written.

## The serial port and file exchange with the SD card

The serial port of the Z88 is connected to the UART inside the MiSTer (`/dev/ttyS1` on its Linux side). The small program
`tools/z88link.py` runs on the MiSTer and exchanges files between the Z88 and a folder on the SD card. It speaks the
format of **Imp-Export**, the file transfer program that every Z88 has in its ROM.

Set-up, once:

1. Copy `tools/z88link.py` to `/media/fat/games/Z88/` and `z88_link.sh` to `/media/fat/Scripts/`.
2. Leave the Z88 Panel (SQUARE S) at its standard values: 9600 baud for sending and receiving, parity None, Xon/Xoff Yes.

Each time: run `z88_link.sh` from the Scripts menu of the MiSTer (it stays running until power off), then load the Z88 core.
The folders are made in `/media/fat/games/Z88/files/`.

**From the Z88 to the SD card.** Start Imp-Export (SQUARE X), press S and ENTER, type the file name, ENTER. The file
appears in `files/from_z88/`. A file with the same name is replaced.

**From the SD card to the Z88.** Put the files in `files/to_z88/`. In Imp-Export press B and ENTER (batch receive), then
open the menu (F12) and choose "Send files to the Z88". All files of the folder are sent; the Z88 shows each name and
"End of batch". Names are cut to what the Z88 allows (12 characters, a dot, 3 characters). The files stay in the folder.

Notes:

- **Start Imp-Export fresh before you receive** (ESC, then SQUARE X again). After a "send", Imp-Export gives the first
  received file the name you typed last ("Using supplied name"), and so replaces the file you have just sent.
- Do not open the menu during a transfer except to start it: the Z88 stops while its RAM is saved.
- The menu entry needs the standard speed of 9600 baud: the core asks the program on the MiSTer with a short code sent at
  that speed.
- The speed is that of a real Z88: about 1 KB per second or less (binary files take three times longer than text).
- With "Serial lines: From MiSTer" the Z88 can send only while the program on the MiSTer runs, as with a real cable that
  is not plugged in. "Always ready" switches this check off.
- Other programs can use the port too: the Z88 Terminal (SQUARE V) or BBC BASIC talk to whatever listens on
  `/dev/ttyS1`.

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
| Cards in slots 1-3 | a page with the card file and the chip type of each slot (see above) |
| Mount RAM file | chooses the file that holds the RAM; it is loaded at once |
| Save RAM to the file now | writes the RAM to the file (opening the menu does the same) |
| Send files to the Z88 | sends the files of `files/to_z88/` to the Z88 (see the serial port chapter) |
| Serial lines | From MiSTer: the Z88 sends only when a program on the MiSTer has the port open. Always ready: no check |
| Internal RAM | 512 KB, 128 KB or 32 KB; takes effect after a reset |
| Clock | From MiSTer: the Z88 clock shows the date and time of the MiSTer and cannot be set by hand. Z88 only: the clock starts from the date of the ROM and you set it in the Clock program |
| Key panel (F4) | shows or hides the key panel |
| Reset | the reset button of the Z88: a soft reset, files in the RAM stay |
| Hard reset | reset with the card flap open: OZ erases the RAM |
| Debug strip | for developers: a row of squares at the top with the state of the core (reset, SDRAM, program counter) |

## Not there yet

See the [plan](PLAN.md): EazyLink and a developer set are not there yet.
