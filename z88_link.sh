#!/bin/bash
# z88_link.sh: starts the file exchange for the Cambridge Z88 core (tools/z88link.py) in the background.
# Run it from the MiSTer Scripts menu, then load the Z88 core. It runs until the MiSTer is switched off.
# Files: /media/fat/games/Z88/files/from_z88 and to_z88. Log: /tmp/z88link.log
PROG=/media/fat/games/Z88/z88link.py
[ -f "$PROG" ] || { echo "ERROR: $PROG is missing. Copy tools/z88link.py from the repository there."; exit 1; }
pkill -f "$PROG" 2>/dev/null
nohup python3 "$PROG" > /tmp/z88link.log 2>&1 &
sleep 1
cat /tmp/z88link.log
echo "Z88 file exchange is running."
