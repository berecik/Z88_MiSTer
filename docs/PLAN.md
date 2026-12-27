# Project plan

[Po polsku](PLAN.pl.md) · [Back to the README](../README.md)

State on 27 December 2026: **stages 1 to 3 work in simulation and, with OZ 4.0 UK, on a real MiSTer.**
The table in section 3 says what was tested and how.

## 1. Research results

### 1.1 Existing FPGA work

| Project | What it is | State | Licence |
|---|---|---|---|
| [Torlus/z88fpga](https://github.com/Torlus/z88fpga) | Z88 in Verilog for the Altera DE1 (TV80 processor, `z88_blink.v`, screen, VGA, PS/2 keyboard, Verilator test bench). This is the "Z88 on DE1" project; see the blog posts [Z88 FPGA](https://cambridgez88.jira.com/wiki/spaces/welcome/blog/2016/04/10/81789314/Z88+FPGA) and "Z88 FPGA running!" (October 2016). | 155 commits, the last on 18 October 2016. The README has no status. By file names there is no serial port and no card writing. | **No licence file** (GitHub reports none), so all rights are reserved. It also contains two ROM images. |
| [jimconner/Z88_FPGA_Display](https://github.com/jimconner/Z88_FPGA_Display) | Shows the picture of a real Z88 on another LCD (Tang Nano 20K). Not a computer core. | 1 commit | MIT |
| MiSTer, MiST, ZX-Uno, ZX Spectrum Next | No Z88 core found (GitHub searches, MiSTer-devel organisation). | | |

**Decision: write a new core.** The DE1 project cannot be ported, because it has no licence; nobody may copy or change its code. It
is also incomplete and built for a different board. We do not copy code from it.

### 1.2 Hardware (verified from the sources in 1.4)

- **Processor:** Z80 CMOS (Z84C00). Crystal 9.8304 MHz, divided by 3 in the BLINK: **3.2768 MHz**. (The 1988 notes print
  "3.2876"; that is a misprint.)
- **BLINK** (NEC uPD65031 gate array) does everything else. Ports:

  | Port | Write | Read |
  |---|---|---|
  | `70`-`73` | PB0-PB3: addresses of the four fonts | |
  | `74` | SBR: address of the screen file | |
  | `B0` | COM: speaker (SRUN, SBIT), OVERP, RESTIM, PROGRAM, RAMS, VPPON, LCDON | |
  | `B1` | INT: KWAIT, A19, FLAP, UART, BTL, KEY, TIME, GINT | STA: interrupt status |
  | `B2` | | KBD: keyboard (row chosen by address lines A8-A15) |
  | `B3` | EPR: EPROM programming times | |
  | `B4`, `B5`, `B6` | TACK, TMK, ACK | TSTA (`B5`) |
  | `D0`-`D4` | SR0-SR3: bank for each segment | TIM0-TIM4: clock counters |
  | `E0`-`E6` | RXC, TXD, TXC, UMK, UAK | RXD, RXE, UIT |

- **Memory:** 4 MB = 256 banks of 16 KB. Banks `00`-`1F` internal ROM, `20`-`3F` internal RAM, `40`-`7F` slot 1, `80`-`BF` slot 2,
  `C0`-`FF` slot 3. Four 16 KB segments. Segment 0 is split: the lower 8 KB is ROM bank 0 or RAM bank `20` (COM.RAMS), the upper
  8 KB is half of the bank in SR0. Small cards repeat through their slot.
- **LCD:** 640x64. The screen file is 2 KB: 8 lines of 256 bytes, 2 bytes per character, 108 characters read per line.
  Attributes: hires, reverse, flash (1 s period), grey, underline. Lores characters are 6 pixels wide, hires 8 pixels. Four fonts: LORES0
  (RAM, 64 user characters), LORES1 (ROM), HIRES0 (RAM, the map), HIRES1 (ROM). Special codes: cursor, null.
- **Keyboard:** 8x8 matrix; the full table agrees between the Developers' Notes and MAME.
- **Clock:** TIM0 counts 5 ms units (0-199), TIM1 seconds, TIM2-TIM4 minutes (21 bits). Interrupts TICK, SEC, MIN.
- **Sleep:** snooze (the Z80 clock stops on a keyboard read with KWAIT) and coma (HALT; the I register chooses the wake keys;
  both Shift keys wake the computer).
- **Serial port:** 75 to 38400 baud, separate send and receive speed, RTS/CTS/DCD/DTR lines, 9-pin socket.
- **Speaker:** driven by COM.SBIT, by a 3200 Hz tone, or by the TxD line.
- **Cards:** RAM (32 KB to 1 MB), EPROM (32, 128, 256 KB; written only in slot 3 with VPP), flash (Intel 28F008S5, 1 MB).

### 1.3 ROMs and rights

- Official OZ versions: 2.2 and 3.0 (British, identical except the number), 4.0 (British), and 2.5 Swedish, 2.6 Danish/Norwegian,
  3.12 and 3.26 French, 3.13 Swiss, 3.17 Turkish, 3.18 German, 3.19 Spanish, 3.21 Danish, 3.23 Italian. Unofficial: 4.01 Finnish,
  Icelandic. **No Polish version exists** in any list we found. Names and checksums: [roms/README.md](../roms/README.md).
- Rights: the original ROMs are copyright Cambridge Computer. We found **no permission** to distribute them, and no statement on
  who owns the rights now. So: no ROMs in the repository; the core reads `boot.rom` from the SD card.
- OZ 4.2 to 4.7.1 (2012-2018) is a rewrite from a disassembly of 4.0. The project says it is GPL v2. It needs 512 KB of flash in
  slot 0 or 1.

### 1.4 Sources

- Z88 Developers' Notes v3.27: [hardware](https://worldofspectrum.org/z88forever/dn327/hardware.htm),
  [motherboard](https://worldofspectrum.org/z88forever/dn327/motherbd.htm),
  [screen files](https://worldofspectrum.org/z88forever/dn327/scrfiles.htm),
  [serial interface](https://worldofspectrum.org/z88forever/dn327/serintfc.htm),
  [index](https://worldofspectrum.org/z88forever/dn327/index.htm); the
  [1988 edition](https://www.cl.cam.ac.uk/~jrh13/devnotes/all.html); the current edition is on the
  [Cambridge Z88 wiki](https://cambridgez88.jira.com/wiki/spaces/DN/)
- MAME (BSD-3-Clause): [z88.cpp](https://github.com/mamedev/mame/blob/master/src/mame/sinclair/z88.cpp),
  [z88_v.cpp](https://github.com/mamedev/mame/blob/master/src/mame/sinclair/z88_v.cpp),
  [upd65031.cpp](https://github.com/mamedev/mame/blob/master/src/mame/sinclair/upd65031.cpp),
  [cards](https://github.com/mamedev/mame/tree/master/src/devices/bus/z88)
- OZ: [release summary](https://cambridgez88.jira.com/wiki/spaces/OZ/pages/12746769/Release+summary),
  [sources](https://bitbucket.org/cambridge/oz), [ROM files](https://sourceforge.net/projects/z88/files/Z88%20ROM/)
- OZvm emulator: [wiki](https://cambridgez88.jira.com/wiki/spaces/OZVM/), [SourceForge](https://sourceforge.net/projects/z88/)
- OZ version lists: [z88vers](http://privat.bahnhof.se/wb782177/z88/z88vers.htm),
  [Retro Isle](http://retroisle.com/sinclair/z88/Technical/Hardware/Z88-OZversions.php)
- [z88dk](https://github.com/z88dk/z88dk), [Wikipedia](https://en.wikipedia.org/wiki/Cambridge_Z88)

### 1.5 Not verified yet

These pages could not be opened by our tools (they need a browser), so the facts below are still open:

- the file formats of OZvm (`.epr`, `.z88`). Verified since the first version of this plan: the
  [OZ sources](https://bitbucket.org/cambridge/oz) carry GPL v2-or-later headers and say they were reverse engineered from
  OZ 4.0 UK; OZvm 1.3.1 is GPL v2. Both are used as references for behaviour;
- the wire format of EazyLink. (Imp-Export is now known from the simulation: `ESC N` name `ESC F` data `ESC E` for each file, `ESC Z` at the end of a batch, `ESC B` and two hex digits for a byte that is not plain text);
- the z88dk Z88 target (needed for stage 9);
- flash card commands and which slots can write flash;
- how the real LCD makes grey; hires codes `100`-`2FF` (the notes and MAME differ);
- reset values of some registers (MAME and OZvm differ; the core follows OZvm). NMI: the OZ sources say it comes from a power
  failure, an opened flap or a card insertion; the core does not raise it yet.

## 2. Design

- **Framework:** Template_MiSTer `sys/`, structure and tools as in the Elwro 800 Junior core (`rtl/`, `sim/`, `tools/compile.sh`).
- **Processor:** T80 (the same as in the Elwro core).
- **Clock:** PLL 39.3216 MHz = 4 x 9.8304 MHz; the processor gets every 12th cycle. Each processor clock has two memory slots
  of 6 cycles: one for the processor, one for the LCD (as the BLINK shares the memory).
- **BLINK:** new SystemVerilog, written from the Developers' Notes; MAME and OZvm are used to compare behaviour.
- **Memory:** internal ROM 512 KB, internal RAM 512 KB and three slots of 1 MB make 4 MB, more than the FPGA's own memory. Plan:
  the SDRAM module holds everything; without it only a small machine could work (128 KB ROM, 128 KB RAM, no cards).
- **Picture:** the LCD is drawn into a 640x64 frame buffer, read from the screen file and the fonts as the BLINK does. The output
  is 640x360 at 60 Hz (x3 = 1920x1080): the LCD strip in the middle and a key panel under it (F4). Colours as in OZvm.
- **Licence:** GPL-3.0 or later (required by `sys/hps_io.sv`).

## 3. Stages

Each stage is simulated first (C++ and Verilator, picture saved to a PNG file), then tried on the real MiSTer.

| Stage | Goal | State |
|---|---|---|
| 1 | Processor, BLINK paging, ROM; the OZ start screen appears | simulated: all 13 original ROMs, OZ 4.3.1 and OZ 4.7 reach the Index; compiled, timing met; **on the MiSTer: OZ 4.0 UK reaches the Index, soft reset works** (other ROMs not tried there) |
| 2 | LCD with all attributes, scaled for 1920x1080 | simulated: 640x360 picture with the LCD and the key panel; grey, reverse, underline and cursor seen; flash not yet seen; **on the MiSTer: the same picture, with the PipeDream map** (seen in screenshots of the core, not on a monitor by me) |
| 3 | Keyboard: PC keys for Index, Menu, Help, Square, Diamond | simulated at the matrix: BBC BASIC started with □B and a command typed; both SHIFT keys switch off and on; **on the MiSTer** (keys sent through a virtual keyboard): letters, digits, SHIFT, ENTER, ESC, F1-F4, Alt as SQUARE, both SHIFT keys; BBC BASIC, PipeDream and the Clock used; DIAMOND, arrows and the other signs not yet tried |
| 4 | Interrupts, clock set from the MiSTer, sleep and wake, speaker | works in simulation: interrupts, snooze and coma; the Clock shows the time of the MiSTer (OZ 2.2, 4.0, 4.3.1, 4.7); the speaker gives 3200 Hz for 200 ms on `VDU 7`. On a real MiSTer the Clock shows the time of the MiSTer (OZ 4.0); the sound was not heard there yet. NMI not tested |
| 5 | RAM saved to the SD card | works: the RAM is the file `games/Z88/boot.vhd`, loaded at start and written when the menu opens. Simulated with OZ 4.0 (128 KB) and OZ 4.7 (512 KB). **On the MiSTer** (OZ 4.0): a BASIC program saved with `SAVE`, the menu opened, the core loaded again, the program loaded and run (also with the released build 20261230). Not tested: a read-only file, files of other sizes on the MiSTer |
| 6 | Cards in slots 1-3: RAM, EPROM, flash, with writing | works in simulation. Chip level (test ROM `tools/selftest/make_cardtest.py`): AMD flash 128 KB and 512 KB (identification, programming, sector erase), Intel flash 512 KB (with and without programming voltage), EPROM programming, RAM card; a changed card is written back to its file. With OZ: OZ 4.0 shows a 512 KB RAM card (at start, and put in while running) and a 128 KB ROM card; OZ 4.7 creates and lists a file area on a 1 MB AMD flash card in slot 3, and the saved file has the file-area header. **On the MiSTer** (OZ 4.0, build 20261231): a 512 KB RAM card in slot 1 and a 128 KB ROM card in slot 2 are shown by OZ; a program saved to `:RAM.1` and one in `:RAM.0` both load after the core is loaded again. Flash and EPROM were not tried there. Not tested: real application cards, saving files to a card, Intel flash and EPROM under OZ, taking cards out |
| 7 | Serial port through the MiSTer UART; file exchange with a folder on the card | works in simulation (OZ 4.0, 9600 baud, a model of the other end of the cable): Imp-Export sends a BASIC program, byte for byte right; a 1350-byte file with binary data is received in batch mode ("End of file", "End of batch") with XOFF/XON and the RTS line in use, and sent back the same. `tools/z88link.py` (the program on the MiSTer) is tested on the PC with a pseudo-terminal and the bytes captured from the simulation. **On the MiSTer** (OZ 4.0, build 20270101): a BASIC program sent with Imp-Export arrives in `files/from_z88/`; a 1350-byte file from `files/to_z88/`, started with the menu entry, is received by the Z88 ("Using remote name: W") and, sent back, is the same byte for byte. Not tested: other speeds than 9600, parity, the Terminal program, EazyLink |
| 8 | Test of PipeDream, BBC BASIC, Diary, Calendar, Terminal | passed in simulation and **on the MiSTer** (OZ 4.0, build 20270101, keys sent through a virtual keyboard; picture `img/mister-programs.png`). BBC BASIC: a program with a FOR loop, `SQR` and string functions gives the right numbers (1.41421356 ...). PipeDream: text, the expressions `2+3` and `B1*10` show 5.00 and 50.00, the file is saved with DIAMOND FS and is listed by the Filer. Diary: opens on the date of the MiSTer, takes text, shows its menus. Calendar: December 2026 with the right weekdays, today marked; moving to the next month works (simulation). Terminal: text from the serial port appears, typed keys go out. Not tested: printing, PipeDream and Diary file loading, the Alarm, the Calculator, the other ROM versions, a real keyboard used by a person |
| 9 | Developer set: C (z88dk), assembler, BBC BASIC | `dev/` (see `dev/README.md`): examples, a Makefile that runs z88dk from Docker, `tools/bbcbasic.py`. In simulation (OZ 4.0): a C program sent with Imp-Export and run from BASIC prints the right text; a C application card (`hiapp.epr`, 32 KB, slot 1) appears in the Index and runs. **On the MiSTer** (OZ 4.0): the same C program and the application card (slot 2); the assembler program built with z88dk; a BASIC listing made into a CLI file and executed from the Filer (prime numbers); the assembler inside BBC BASIC (20+22 = 42). The menu entry "Send files to the Z88" now sends a short code on the data line (the earlier signal on a control line fired by itself when the core was loaded); checked on the MiSTer with build 20270102: nothing is sent when the core is loaded, and the menu entry starts the transfer. Not tested: the other z88dk examples (graphics, maths), bigger programs, z88dk without Docker |

## 4. Decisions (26 December 2026)

1. The core requires the SDRAM module.
2. Keys: F1 Help, F2 Index, F3 Menu, Ctrl = Diamond, Alt = Square; F4 shows or hides the key panel.
3. Clock: the date may be set by typed keys or by a write to OZ's variables. The BLINK counters alone cannot do it: they
   hold only 4 years and OZ counts from the date of its ROM.
4. Picture: the LCD and a key panel under it.
5. Main test ROM: OZ 4.0 UK. The other versions get a start test.
6. OZ 4.7 (512 KB in slot 0) is supported from the start. Writing to flash in slot 0 comes with stage 6.
7. File exchange: Imp-Export first.
