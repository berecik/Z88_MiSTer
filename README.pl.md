# Cambridge Z88 dla MiSTer FPGA

[English version](README.md)

Rdzeń MiSTer FPGA komputera Cambridge Z88, przenośnego komputera firmy Cambridge Computer sir Clive'a Sinclaira (1987-88): procesor
Z80 CMOS, układ BLINK, ekran LCD 640x64, system operacyjny OZ z programami PipeDream i BBC BASIC.

**Stan: da się używać, nie jest kompletny.** Na prawdziwym MiSTerze (z modułem SDRAM) OZ 4.0 startuje, pokazuje Index
i uruchamia BBC BASIC, PipeDream i Clock z klawiatury PC. Zegar idzie za MiSTerem, a RAM jest trzymany w pliku na karcie SD,
więc pliki przetrwają wyłączenie. W symulacji wszystkie 13 oryginalnych ROM-ów oraz OZ 4.3.1 i 4.7 dochodzą do Indexu.
Karty w slotach 1-3 działają (karty RAM i ROM sprawdzone
na prawdziwym MiSTerze; zapis flash i EPROM tylko w symulacji). Port szeregowy działa przez UART MiSTera, z wymianą plików między Z88 a folderem na karcie SD (sprawdzone na prawdziwym MiSTerze). Co i gdzie było testowane: [plan](docs/PLAN.pl.md).

## Instalacja

**Automatycznie, z aktualizacjami.** Skopiuj [downloader_Z88_MiSTer.ini](downloader_Z88_MiSTer.ini) do głównego katalogu
karty SD (`/media/fat`) i uruchom `downloader` albo `update_all` z menu Scripts. Instaluje rdzeń w `_Computer` i skrypt
`z88_setup.sh`. Uruchom raz `z88_setup` z menu Scripts: robi `games/Z88` i pusty plik RAM `boot.vhd`.

**Ręcznie.** Skopiuj najnowszy `releases/Z88_RRRRMMDD.rbf` do `_Computer` i zrób pusty plik 512 KB jako
`games/Z88/boot.vhd`.

**W obu przypadkach** skopiuj własny obraz ROM-u Z88 jako `games/Z88/boot.rom` ([roms/README.pl.md](roms/README.pl.md)).
Rdzeń wymaga modułu SDRAM dowolnej wielkości.

![Index na MiSTerze](docs/img/mister-index.png)
 Zobacz [plan](docs/PLAN.pl.md) i
[instrukcję](docs/USER_GUIDE.pl.md).

Jak pisać własne programy (C z z88dk, asembler, BBC BASIC): [zestaw dla programistów](dev/README.pl.md).

## Foldery

| Folder | Zawartość |
|---|---|
| `rtl/` | rdzeń (SystemVerilog; procesor T80 w VHDL) |
| `sim/` | symulator w C++ (Verilator): `test_start` zapisuje obraz jako PNG, `test_sdram` sprawdza sterownik SDRAM |
| `help/`, `tools/` | tekst i czcionka panelu klawiszy, skrypt budowania, `make_db.py` dla downloadera |
| `releases/` | skompilowane rdzenie |
| `sys/` | szkielet MiSTera |

Budowanie: `tools/compile.sh [RRRRMMDD]` (wymaga Dockera). Symulator: `cd sim && make`, potem
`obj_dir/test_start boot.rom obraz.png 4000`.

## ROM-y

W tym repozytorium nie ma obrazów ROM. Rdzeń wczytuje ROM systemowy z karty SD jako `games/Z88/boot.rom`:
[roms/README.pl.md](roms/README.pl.md).

## Licencja

GPL-3.0 lub nowsza ([LICENSE](LICENSE)). ROM-y i programy Z88 nie są nią objęte i nie są częścią tego projektu.
