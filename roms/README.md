# ROMs

[Po polsku](README.pl.md) · [Back to the README](../README.md)

**There are no ROM images in this repository, and there will be none.** The Z88 system ROM (OZ) is copyrighted software. We found
no statement that the original Cambridge Computer ROMs may be distributed freely.

The core loads the system ROM from the SD card as `games/Z88/boot.rom`. Use an image of your own machine's ROM, unchanged.

## Known OZ images

These are the names and checksums used by the MAME driver
([z88.cpp](https://github.com/mamedev/mame/blob/master/src/mame/sinclair/z88.cpp)). Each file is 131072 bytes (128 KB).

| OZ version | Language | MAME file | CRC32 | SHA-1 |
|---|---|---|---|---|
| 2.2 | British | `z88v220.rom` | `0ae7d0fc` | `5d89e8d98d2cc0acb8cd42dbfca601b7bd09c51e` |
| 3.0 | British | `z88v300.rom` | `802cb9aa` | `ceb688025b79454cf229cae4dbd0449df2747f79` |
| 4.0 | British | `z88v400.rom` | `1356d440` | `23c63ceced72d0a9031cba08d2ebc72ca336921d` |
| 2.5 | Swedish | `z88v250sw.rom` | `dad01338` | `3825eee346b692b16215a500250cc0c76d2d8f0b` |
| 2.6 | Norwegian | `z88v260nr.rom` | `293f35c8` | `b68b8f5bb1f69fe7a24897933b1464dc79e96d80` |
| 3.13 | Swiss | `z88v313he.rom` | `a56d732c` | `c2276a12d457f01a8fd2e2ac238aff2b5c3559d8` |
| 3.17 | Turkish | `z88v317tk.rom` | `9468d677` | `8d76e94f43846c736bf257d15d531c2df1e20fae` |
| 3.18 | German | `z88v318de.rom` | `d7eaf937` | `5acbfa324e2a6582ffd1af5f2e28086318d2ed27` |
| 3.19 | Spanish | `z88v319es.rom` | `7a08af73` | `a99a7581f47a032e1ec3b4f534c06f00f67647df` |
| 3.21 | Danish | `z88v321dk.rom` | `baa80408` | `7b0d44af2688d0fe47667e0424860aafa0948dae` |
| 3.23 | Italian | `z88v323it.rom` | `13f54308` | `29bda04ae803f2dff6357d81b3894db669d12dbf` |
| 3.26 | French | `z88v326fr.rom` | `218fbb72` | `6e4c590f40f5b14d66e6559807f538fb5fa91474` |
| 4.01 | Finnish (unofficial, 2002) | `z88v401fi.rom` | `ecd7f3f6` | `bf8d3e083f1959e5a0d7e9c8d2ad0c14abd46381` |

No Polish version of OZ is known. The checksums were copied from the MAME source; a MAME ROM set gave the same CRC32 for all 13 files.

## Newer OZ (4.2 to 4.7.1)

The Cambridge Z88 project publishes newer OZ versions (the last is 4.7.1, May 2018) and says they are released under the GNU GPL v2
([release notes](https://cambridgez88.jira.com/wiki/spaces/OZ/pages/104562695/OZ+V4.7+Release+Notes),
[downloads](https://sourceforge.net/projects/z88/files/Z88%20ROM/)). They need 512 KB of flash memory in slot 0 or 1. Support for
them is planned, but these files are not stored here either.
