# Project plan

[Po polsku](PLAN.pl.md) · [Back to the README](../README.md)

State on 26 December 2026: **research done, no code yet.** Nothing has been simulated or run on a MiSTer.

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

- the OZ source repository and its licence file; the OZvm sources, licence and file formats (`.epr`, `.z88`);
- the wire format of Imp-Export and EazyLink (needed for stage 7);
- the z88dk Z88 target (needed for stage 9);
- flash card commands and which slots can write flash;
- how the real LCD makes grey; hires codes `100`-`2FF` (the notes and MAME differ);
- which sources raise NMI and not INT; reset values of some registers (MAME sets them to 0).

## 2. Design

- **Framework:** Template_MiSTer `sys/`, structure and tools as in the Elwro 800 Junior core (`rtl/`, `sim/`, `tools/compile.sh`).
- **Processor:** T80 (the same as in the Elwro core).
- **Clock:** PLL 39.3216 MHz = 4 x 9.8304 MHz; processor enable every 12th cycle.
- **BLINK:** new SystemVerilog, written from the Developers' Notes; MAME and OZvm are used to compare behaviour.
- **Memory:** internal ROM 512 KB, internal RAM 512 KB and three slots of 1 MB make 4 MB, more than the FPGA's own memory. Plan:
  the SDRAM module holds everything; without it only a small machine could work (128 KB ROM, 128 KB RAM, no cards).
- **Picture:** 640x64 in a small frame, sent to the MiSTer scaler; x3 fills 1920 pixels exactly. LCD colours and grey as in MAME.
- **Licence:** GPL-3.0 or later (required by `sys/hps_io.sv`).

## 3. Stages

Each stage is simulated first (C++ and Verilator, picture saved to a PNG file), then tried on the real MiSTer.

| Stage | Goal | State |
|---|---|---|
| 1 | Processor, BLINK paging, ROM; the OZ start screen appears | not started |
| 2 | LCD with all attributes, scaled for 1920x1080 | not started |
| 3 | Keyboard: PC keys for Index, Menu, Help, Square, Diamond | not started |
| 4 | Interrupts, clock set from the MiSTer, sleep and wake, speaker | not started |
| 5 | RAM saved to the SD card | not started |
| 6 | Cards in slots 1-3: RAM, EPROM, flash, with writing | not started |
| 7 | Serial port through the MiSTer UART; file exchange with a folder on the card | not started |
| 8 | Test of PipeDream, BBC BASIC, Diary, Calendar, Terminal | not started |
| 9 | Developer set: C (z88dk), assembler, BBC BASIC | not started |

## 4. Open questions

1. **SDRAM:** may the core require the SDRAM module? Without it the full 4 MB does not fit.
2. **Keys:** proposal: F1 Help, F2 Index, F3 Menu, Left Ctrl = Diamond, Left Alt = Square, Esc and Caps Lock as they are. OK?
3. **Clock:** OZ keeps the date in RAM and reads only counters from the BLINK. Setting the date without changing the ROM needs
   either typed keys in the Clock popdown or a write to OZ's variables in RAM. Which is acceptable?
4. **Picture:** only the LCD in the middle of the screen, or also a help panel below it (as F1 in the Elwro core)?
5. **Which ROM first:** OZ 4.0 UK (the MAME default) as the main test ROM? Do you own a Z88 or its ROM image?
6. **Newer OZ (4.7.1, GPL):** support it as a second option (512 KB in slot 0)?
7. **File exchange:** Imp-Export is in every ROM; EazyLink is only in OZ 4.3 and newer. Start with Imp-Export?
