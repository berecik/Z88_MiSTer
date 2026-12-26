# Cambridge Z88 for MiSTer FPGA

[Wersja polska](README.pl.md)

A MiSTer FPGA core for the Cambridge Z88, the portable computer by Sir Clive Sinclair's Cambridge Computer (1987-88): Z80 CMOS
processor, the BLINK gate array, a 640x64 LCD, the OZ operating system with PipeDream and BBC BASIC.

**State: planning. There is no working core yet.** Nothing has been simulated or tested on a MiSTer. See the
[plan](docs/PLAN.md) for the research results, the design, the stages and the open questions.

## ROMs

This repository contains no ROM images. The core will load the system ROM from the SD card as `games/Z88/boot.rom`:
[roms/README.md](roms/README.md).

## License

GPL-3.0 or later ([LICENSE](LICENSE)). The Z88 ROMs and programs are not covered and are not part of this project.
