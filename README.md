# Cambridge Z88 for MiSTer FPGA

[Wersja polska](README.pl.md)

A MiSTer FPGA core for the Cambridge Z88, the portable computer by Sir Clive Sinclair's Cambridge Computer (1987-88): Z80 CMOS
processor, the BLINK gate array, a 640x64 LCD, the OZ operating system with PipeDream and BBC BASIC.

**State: early, but it runs.** On a real MiSTer (with an SDRAM module) OZ 4.0 starts, shows the Index and runs BBC BASIC,
PipeDream and the Clock from a PC keyboard. In simulation all 13 original ROMs and OZ 4.7 reach the Index, and the
clock follows the MiSTer (seen on a real MiSTer with OZ 4.0). No saved RAM, cards or serial port yet.

![The Index on a MiSTer](docs/img/mister-index.png)
 See the [plan](docs/PLAN.md) and the [user guide](docs/USER_GUIDE.md).

## Folders

| Folder | Contents |
|---|---|
| `rtl/` | the core (SystemVerilog; T80 processor in VHDL) |
| `sim/` | simulator in C++ (Verilator): `test_start` saves the picture as PNG, `test_sdram` checks the SDRAM controller |
| `help/`, `tools/` | text and font of the key panel, build script |
| `sys/` | MiSTer framework |

Build: `tools/compile.sh [YYYYMMDD]` (needs Docker). Simulator: `cd sim && make`, then
`obj_dir/test_start boot.rom picture.png 4000`.

## ROMs

This repository contains no ROM images. The core will load the system ROM from the SD card as `games/Z88/boot.rom`:
[roms/README.md](roms/README.md).

## License

GPL-3.0 or later ([LICENSE](LICENSE)). The Z88 ROMs and programs are not covered and are not part of this project.
