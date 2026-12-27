# Developer set for the Cambridge Z88 core

[Polski](README.pl.md)

Write programs for the Z88 on a PC and run them in the core. Three ways, in this order: C, assembler, BBC BASIC.

## What you need

- Docker (the z88dk compiler runs from the image `z88dk/z88dk`), or your own z88dk: `make ZCC=zcc`.
- Python 3 and `make`.
- For the transfer: the file exchange of the core (see the [user guide](../docs/USER_GUIDE.md), chapter "The serial
  port and file exchange with the SD card").

`make` in this folder builds everything into `build/`. `make send` copies the results to the MiSTer (`ssh mister`), into
`games/Z88/files/to_z88/`. On the Z88 start Imp-Export (SQUARE X), press B and ENTER, then choose "Send files to the Z88"
in the menu of the core (F12).

## 1. C (z88dk)

| Source | Result | How to run it on the Z88 |
|---|---|---|
| `c/hello.c` | `build/hello.bas` | in BBC BASIC (SQUARE B): `RUN "HELLO.BAS"` |
| `c/hiapp.c` | `build/hiapp.epr` | a card image with an application: copy it to the SD card, mount it in the menu "Cards in slots 1-3" (chip: EPROM); "HiApp" appears in the Index (SQUARE H) |

A program that runs from BASIC is the quick way: it needs no card. An application card is a real Z88 application, with
its own name in the Index. Both are made by the same compiler:

    zcc +z88 hello.c -o hello.bas
    zcc +z88 -subtype=app -create-app hiapp.c -o hiapp.bin

More examples come with z88dk (`examples/z88`).

## 2. Assembler

- `asm/hello.asm` is built by the assembler of z88dk into `build/helloasm.bas`; run it as `RUN "HELLOASM.BAS"`. It calls
  the OZ operating system to write text.
- BBC BASIC on the Z88 has its own Z80 assembler: see `basic/asmdemo.txt`.

## 3. BBC BASIC

Write the program as a text file with line numbers (`basic/primes.txt`). `tools/bbcbasic.py cli` turns it into a Z88
"CLI file": a file of key presses. On the Z88 open the Filer (SQUARE F), press the right arrow to go to the list of
files, put the cursor on the file, press ENTER to mark it, then DIAMOND E X (Execute). The Z88 goes to BBC BASIC, types
`NEW` and then the program, line by line (about 10 characters a second); then type `RUN`.

Take care: a program that was in BASIC before is lost (`NEW`). And execute only CLI files: the Z88 would take any
other file as key presses too.

The other direction: `SAVE "PROG.BAS"` on the Z88, send the file with Imp-Export, then on the PC

    python3 tools/bbcbasic.py list PROG.BAS

shows the program as text.

## What was tested

See the row of stage 9 in the [plan](../docs/PLAN.md).
