# Key panel

- `keys.txt`: the text of the panel, 80 x 16 characters; `{0}`-`{5}` choose the colour.
- `terminus-8x16.txt`: the font, characters 32-126 of Terminus Font 8x16, Copyright (C) Dimitar Toshkov Zhekov,
  licensed under the SIL Open Font License, Version 1.1 (https://scripts.sil.org/OFL). Taken from the Linux console
  font `Lat2-Terminus16`. The core draws it bold.
- `tools/make_help.py` makes `rtl/help_text.hex` and `rtl/help_font.hex` from these two files.

PL: `keys.txt` to tekst panelu klawiszy (80 x 16 znaków), `terminus-8x16.txt` to czcionka Terminus 8x16 na licencji
SIL OFL 1.1. `tools/make_help.py` robi z nich pliki `rtl/help_text.hex` i `rtl/help_font.hex`.
