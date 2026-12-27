#!/bin/bash
# z88_setup.sh: prepares games/Z88 on the MiSTer card for the Cambridge Z88 core.
# It makes the folder and an empty RAM file (boot.vhd, 512 KB) when they are missing. Existing files are never changed.
# The ROM is not downloaded: put your own Z88 ROM image there as boot.rom (see roms/README.md in the repository).
# Usage: z88_setup.sh [target directory]        (run it once from the MiSTer Scripts menu)
DIR="${1:-/media/fat/games/Z88}"
mkdir -p "$DIR" || { echo "ERROR: cannot make $DIR"; exit 1; }
if [ -e "$DIR/boot.vhd" ]; then
	echo "boot.vhd: already there, not changed"
else
	dd if=/dev/zero of="$DIR/boot.vhd.new" bs=1024 count=512 2>/dev/null && mv "$DIR/boot.vhd.new" "$DIR/boot.vhd" || { echo "ERROR: cannot write $DIR/boot.vhd"; exit 1; }
	echo "boot.vhd: empty RAM file made (512 KB)"
fi
if [ -e "$DIR/boot.rom" ]; then
	echo "boot.rom: found"
else
	echo "boot.rom: MISSING. Copy your Z88 ROM image (128 KB or 512 KB) to $DIR/boot.rom"
fi
echo "Done: $DIR"
