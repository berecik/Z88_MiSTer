#!/usr/bin/env python3
# Cambridge Z88 core for MiSTer: file exchange with a folder on the SD card.
#
# Runs on the MiSTer (Linux side) and talks to the serial port of the Z88 core through /dev/ttyS1,
# in the format of the Z88's own Imp-Export program (key SQUARE X):
#
#   ESC N name ESC F data ESC E      one file; ESC Z ends a batch
#   ESC B h h                        a byte as two hex digits
#
# Folders (made when missing), by default in /media/fat/games/Z88/files:
#   from_z88   files sent by the Z88 (Imp-Export: S, or several files and then E)
#   to_z88     files to send to the Z88 (Imp-Export: B, then "Send files to the Z88" in the core menu)
#
# Usage:
#   z88link.py            serve: save what the Z88 sends; send to_z88 when the core menu asks
#   z88link.py --send     send the files in to_z88 now, then serve
#   z88link.py --check    test the coder and the decoder, without a serial port
#
# The Z88 must use its standard settings (Panel, SQUARE S): 9600 baud, parity None, Xon/Xoff Yes.
# Only the Python standard library is used (Python 3.9 on the MiSTer).
#
# SPDX-License-Identifier: GPL-3.0-or-later

import argparse
import os
import sys
import time

ESC, XON, XOFF = 0x1B, 0x11, 0x13


def encode(name, data):
    """One file in Imp-Export format. Every byte that is not a plain printable character is sent as ESC B hh."""
    out = bytearray(b"\x1bN" + name.encode("ascii", "replace") + b"\x1bF")
    for c in data:
        if 0x20 <= c < 0x7F:
            out.append(c)
        else:
            out += b"\x1bB%02X" % c
    return bytes(out + b"\x1bE")


def z88_name(path):
    """A file name the Z88 accepts: 12 characters, a dot, 3 characters; letters, digits and '-'."""
    def clean(s, n):
        return "".join(c if c.isalnum() and c.isascii() or c == "-" else "-" for c in s)[:n]
    base, _, ext = os.path.basename(path).rpartition(".")
    if not base:
        base, ext = ext, ""
    return clean(base, 12) + ("." + clean(ext, 3) if ext else "")


class Decoder:
    """Takes the bytes from the Z88 one by one; calls done(name, data) for each complete file."""

    def __init__(self, done):
        self.done = done
        self.state = "idle"      # idle, name, data
        self.esc = 0             # 0 no, 1 after ESC, 2 and 3: hex digits of ESC B
        self.hex = b""
        self.name = bytearray()
        self.data = bytearray()

    def put(self, c):
        if c in (XON, XOFF):
            return
        if self.esc == 1:
            self.esc = 0
            if c == ord("N"):
                self.state, self.name, self.data = "name", bytearray(), bytearray()
            elif c == ord("F"):
                self.state = "data"
            elif c == ord("E"):
                if self.state == "data":
                    self.done(self.name.decode("ascii", "replace"), bytes(self.data))
                self.state = "idle"
            elif c == ord("Z"):
                self.state = "idle"
            elif c == ord("B"):
                self.esc, self.hex = 2, b""
        elif self.esc >= 2:
            self.hex += bytes([c])
            self.esc += 1
            if self.esc == 4:
                self.esc = 0
                try:
                    self.byte(int(self.hex, 16))
                except ValueError:
                    pass
        elif c == ESC:
            self.esc = 1
        else:
            self.byte(c)

    def byte(self, c):
        if self.state == "name":
            self.name.append(c)
        elif self.state == "data":
            self.data.append(c)


def host_name(name):
    """The Z88 sends names like :RAM.0/letters/a.txt; keep the last part, with safe characters only."""
    name = name.replace("\\", "/").split("/")[-1]
    name = "".join(c if c.isalnum() or c in "-_." else "_" for c in name).lstrip(".")
    return name or "noname"


class Link:
    def __init__(self, port, baud, folder, rtscts):
        import termios
        self.termios = termios
        self.fd = os.open(port, os.O_RDWR | os.O_NOCTTY | os.O_NONBLOCK)
        a = termios.tcgetattr(self.fd)
        a[0] = 0                                             # input: raw, we handle XON and XOFF ourselves
        a[1] = 0                                             # output: raw
        a[2] = termios.CS8 | termios.CREAD | termios.CLOCAL | (termios.CRTSCTS if rtscts else 0)
        a[3] = 0
        a[4] = a[5] = getattr(termios, "B%d" % baud)
        a[6][termios.VMIN], a[6][termios.VTIME] = 0, 0
        termios.tcsetattr(self.fd, termios.TCSANOW, a)
        self.baud = baud
        self.stopped = False                                 # the Z88 sent XOFF
        self.inbox = os.path.join(folder, "from_z88")
        self.outbox = os.path.join(folder, "to_z88")
        os.makedirs(self.inbox, exist_ok=True)
        os.makedirs(self.outbox, exist_ok=True)
        self.decoder = Decoder(self.save)
        self.dsr = self.read_dsr()

    def read_dsr(self):
        import fcntl
        import struct
        try:
            bits = struct.unpack("I", fcntl.ioctl(self.fd, self.termios.TIOCMGET, b"\0\0\0\0"))[0]
            return bool(bits & self.termios.TIOCM_DSR)
        except OSError:
            return None

    def save(self, name, data):
        path = os.path.join(self.inbox, host_name(name))
        with open(path + ".part", "wb") as f:
            f.write(data)
        os.replace(path + ".part", path)
        log("received %s: %d bytes -> %s" % (name, len(data), path))

    def poll(self):
        """Read what has arrived. Returns the number of bytes."""
        try:
            got = os.read(self.fd, 4096)
        except BlockingIOError:
            return 0
        for c in got:
            if c == XOFF:
                self.stopped = True
            elif c == XON:
                self.stopped = False
            self.decoder.put(c)
        return len(got)

    def write(self, data):
        """Send with a pause after every byte, so that an XOFF from the Z88 stops us in time."""
        gap = 11.0 / self.baud
        for i in range(len(data)):
            self.poll()
            waited = 0.0
            while self.stopped:
                time.sleep(0.005)
                waited += 0.005
                self.poll()
                if waited > 60:
                    raise TimeoutError("the Z88 did not send XON for 60 seconds")
            while True:
                try:
                    os.write(self.fd, data[i:i + 1])
                    break
                except BlockingIOError:
                    time.sleep(0.002)
            time.sleep(gap)

    def send_all(self):
        names = sorted(n for n in os.listdir(self.outbox) if os.path.isfile(os.path.join(self.outbox, n)) and not n.startswith("."))
        if not names:
            log("nothing to send: %s is empty" % self.outbox)
            return
        try:
            for n in names:
                with open(os.path.join(self.outbox, n), "rb") as f:
                    data = f.read()
                log("sending %s as %s: %d bytes" % (n, z88_name(n), len(data)))
                self.write(encode(z88_name(n), data))
            self.write(b"\x1bZ")
            log("sent %d file(s)" % len(names))
        except TimeoutError as e:
            log("stopped: %s" % e)

    def serve(self):
        log("waiting; files from the Z88 go to %s" % self.inbox)
        while True:
            if not self.poll():
                time.sleep(0.05)
            dsr = self.read_dsr()
            if dsr is not None and self.dsr is not None and dsr != self.dsr:
                log("the core menu asks for the files")
                self.send_all()
            self.dsr = dsr


def log(text):
    print(time.strftime("%H:%M:%S ") + text, flush=True)


def check():
    import random
    random.seed(88)
    data = bytes(random.randrange(256) for _ in range(5000)) + b"plain text\r\n"
    got = []
    d = Decoder(lambda n, b: got.append((n, b)))
    for c in b"\x11" + encode("TEST.BIN", data) + encode("B", b"") + b"\x1bZ":
        d.put(c)
    assert got == [("TEST.BIN", data), ("B", b"")], "decoder"
    assert encode("A", b"a\x1b\r~\x7f") == b"\x1bNA\x1bFa\x1bB1B\x1bB0D~\x1bB7F\x1bE", "encoder"
    assert z88_name("/x/My long file name.text") == "My-long-file.tex" and z88_name("readme") == "readme"
    assert host_name(":RAM.0/letters/a.txt") == "a.txt" and host_name("../..") == "noname"
    print("check passed")


def main():
    p = argparse.ArgumentParser(description="File exchange between the Z88 core (Imp-Export) and a folder on the SD card")
    p.add_argument("--port", default="/dev/ttyS1")
    p.add_argument("--baud", type=int, default=9600, choices=[300, 600, 1200, 2400, 9600, 19200, 38400])
    p.add_argument("--dir", default="/media/fat/games/Z88/files")
    p.add_argument("--no-rtscts", dest="rtscts", action="store_false", help="do not use the RTS and CTS lines")
    p.add_argument("--send", action="store_true", help="send the files in to_z88 now")
    p.add_argument("--check", action="store_true", help="test the coder and decoder and stop")
    a = p.parse_args()
    if a.check:
        return check()
    link = Link(a.port, a.baud, a.dir, a.rtscts)
    if a.send:
        link.send_all()
    try:
        link.serve()
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    sys.exit(main())
