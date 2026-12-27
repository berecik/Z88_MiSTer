# Cambridge Z88 for MiSTer FPGA

[Wersja polska](README.pl.md)

A MiSTer FPGA core for the Cambridge Z88, the portable computer by Sir Clive Sinclair's Cambridge Computer (1987-88): Z80 CMOS
processor, the BLINK gate array, a 640x64 LCD, the OZ operating system with PipeDream and BBC BASIC.

**State: usable, not complete.** On a real MiSTer (with an SDRAM module) OZ 4.0 starts, shows the Index and runs BBC BASIC,
PipeDream and the Clock from a PC keyboard. The clock follows the MiSTer, and the RAM is kept in a file on the SD card, so
your files survive switching off. In simulation all 13 original ROMs and OZ 4.3.1 and 4.7 reach the Index. Cards in slots 1-3 work (RAM and ROM
cards seen on a real MiSTer; flash and EPROM writing only in simulation). The serial port works through the MiSTer UART, with file exchange between the Z88 and a folder on the SD card (checked on a real MiSTer). What was tested where: [plan](docs/PLAN.md).

## Installation

**Automatic, with updates.** Copy [downloader_Z88_MiSTer.ini](downloader_Z88_MiSTer.ini) to the root of the SD card
(`/media/fat`) and run `downloader` or `update_all` from the Scripts menu. It installs the core in `_Computer` and the script
`z88_setup.sh`. Run `z88_setup` once from the Scripts menu: it makes `games/Z88` and an empty RAM file `boot.vhd`.

**By hand.** Copy the newest `releases/Z88_YYYYMMDD.rbf` to `_Computer`, and make an empty file of 512 KB as
`games/Z88/boot.vhd`.

**In both cases** copy your own Z88 ROM image to `games/Z88/boot.rom` ([roms/README.md](roms/README.md)). The core needs an
SDRAM module of any size.

![The Index on a MiSTer](docs/img/mister-index.png)
 See the [plan](docs/PLAN.md) and the [user guide](docs/USER_GUIDE.md).

To write your own programs (C with z88dk, assembler, BBC BASIC) see the [developer set](dev/README.md).

## Folders

| Folder | Contents |
|---|---|
| `rtl/` | the core (SystemVerilog; T80 processor in VHDL) |
| `sim/` | simulator in C++ (Verilator): `test_start` saves the picture as PNG, `test_sdram` checks the SDRAM controller |
| `help/`, `tools/` | text and font of the key panel, build script, `make_db.py` for the downloader |
| `releases/` | compiled cores |
| `sys/` | MiSTer framework |

Build: `tools/compile.sh [YYYYMMDD]` (needs Docker). Simulator: `cd sim && make`, then
`obj_dir/test_start boot.rom picture.png 4000`.

## ROMs

This repository contains no ROM images. The core loads the system ROM from the SD card as `games/Z88/boot.rom`:
[roms/README.md](roms/README.md).

## License

GPL-3.0 or later ([LICENSE](LICENSE)). The Z88 ROMs and programs are not covered and are not part of this project.
