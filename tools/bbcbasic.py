#!/usr/bin/env python3
# Cambridge Z88 core for MiSTer: helper for BBC BASIC programs.
#
#   bbcbasic.py list PROG.BAS             shows a program saved by the Z88 (SAVE "PROG.BAS") as text
#   bbcbasic.py cli prog.txt -o PROG.CLI  makes a Z88 "CLI file" from a text listing: when the Z88 executes it
#                                         (Filer: mark the file with ENTER, then DIAMOND EX), it starts BBC BASIC
#                                         and types the program in, so the Z88 itself turns it into a program
#
# SPDX-License-Identifier: GPL-3.0-or-later

import argparse
import sys

TOKENS = """AND DIV EOR MOD OR ERROR LINE OFF STEP SPC TAB( ELSE THEN ? OPENIN PTR
PAGE TIME LOMEM HIMEM ABS ACS ADVAL ASC ASN ATN BGET COS COUNT DEG ERL ERR
EVAL EXP EXT FALSE FN GET INKEY INSTR( INT LEN LN LOG NOT OPENUP OPENOUT PI
POINT( POS RAD RND SGN SIN SQR TAN TO TRUE USR VAL VPOS CHR$ GET$ INKEY$
LEFT$( MID$( RIGHT$( STR$ STRING$( EOF AUTO DELETE LOAD LIST NEW OLD RENUMBER SAVE PUT PTR
PAGE TIME LOMEM HIMEM SOUND BPUT CALL CHAIN CLEAR CLOSE CLG CLS DATA DEF DIM DRAW
END ENDPROC ENVELOPE FOR GOSUB GOTO GCOL IF INPUT LET LOCAL MODE MOVE NEXT ON VDU
PLOT PRINT PROC READ REM REPEAT REPORT RESTORE RETURN RUN STOP COLOUR TRACE UNTIL WIDTH OSCLI""".split()
assert len(TOKENS) == 128


def listing(data):
    """Text of a tokenised program: length, line number (2 bytes), tokens, CR; a length of 0 ends the program."""
    out, i = [], 0
    while i < len(data) and data[i] != 0:
        n, number = data[i], data[i + 1] | data[i + 2] << 8
        body, text, quote, raw, j = data[i + 3:i + n - 1], "", False, False, 0
        while j < len(body):
            c = body[j]
            if c == 0x8D and not quote and not raw and j + 3 < len(body) + 1:      # a line number after GOTO, GOSUB ...
                b = body[j + 1] ^ 0x54
                text += str((body[j + 2] & 0x3F | (b & 0x30) << 2) | (body[j + 3] & 0x3F | (b & 0x0C) << 4) << 8)
                j += 4
                continue
            if c >= 0x80 and not quote and not raw:
                text += TOKENS[c - 0x80]
                raw = c == 0xF4                                                    # REM: the rest is plain text
            else:
                text += chr(c)
                if c == 0x22:
                    quote = not quote
            j += 1
        out.append("%5d %s" % (number, text))
        i += n
    return "\n".join(out) + "\n"


def cli(text):
    """A CLI file: #B is SQUARE B (BASIC), ~E is ENTER; NEW clears an old program, then every line is typed.
    '#', '|' and '~' in the program are doubled, because alone they mean keys. Line ends in the file are ignored."""
    lines = [l.rstrip() for l in text.replace("\r\n", "\n").replace("\r", "\n").split("\n") if l.strip()]
    for l in lines:
        if not l.lstrip()[0].isdigit():
            raise SystemExit("every line needs a line number: %r" % l)
    esc = lambda s: s.replace("#", "##").replace("|", "||").replace("~", "~~")
    return ("#B\rNEW~E\r" + "".join(esc(l) + "~E\r" for l in lines)).encode("latin-1")


def main():
    p = argparse.ArgumentParser(description="BBC BASIC (Z88) helper")
    p.add_argument("command", choices=["list", "cli"])
    p.add_argument("file")
    p.add_argument("-o", "--output")
    a = p.parse_args()
    if a.command == "list":
        sys.stdout.write(listing(open(a.file, "rb").read()))
    else:
        data = cli(open(a.file, encoding="latin-1").read())
        with open(a.output or a.file.rsplit(".", 1)[0] + ".CLI", "wb") as f:
            f.write(data)


if __name__ == "__main__":
    main()
