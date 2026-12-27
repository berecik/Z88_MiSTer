# Cambridge Z88 dla MiSTer FPGA

[English version](README.md)

Rdzeń MiSTer FPGA komputera Cambridge Z88, przenośnego komputera firmy Cambridge Computer sir Clive'a Sinclaira (1987-88): procesor
Z80 CMOS, układ BLINK, ekran LCD 640x64, system operacyjny OZ z programami PipeDream i BBC BASIC.

**Stan: wczesny, ale działa.** Na prawdziwym MiSTerze (z modułem SDRAM) OZ 4.0 startuje, pokazuje Index i uruchamia BBC
BASIC, PipeDream i Clock z klawiatury PC. W symulacji wszystkie 13 oryginalnych ROM-ów i OZ 4.7 dochodzą do Indexu, a zegar
idzie za MiSTerem (sprawdzone na prawdziwym MiSTerze z OZ 4.0). Nie ma jeszcze zapisu RAM, kart ani portu szeregowego.

![Index na MiSTerze](docs/img/mister-index.png)
 Zobacz [plan](docs/PLAN.pl.md) i
[instrukcję](docs/USER_GUIDE.pl.md).

## Foldery

| Folder | Zawartość |
|---|---|
| `rtl/` | rdzeń (SystemVerilog; procesor T80 w VHDL) |
| `sim/` | symulator w C++ (Verilator): `test_start` zapisuje obraz jako PNG, `test_sdram` sprawdza sterownik SDRAM |
| `help/`, `tools/` | tekst i czcionka panelu klawiszy, skrypt budowania |
| `sys/` | szkielet MiSTera |

Budowanie: `tools/compile.sh [RRRRMMDD]` (wymaga Dockera). Symulator: `cd sim && make`, potem
`obj_dir/test_start boot.rom obraz.png 4000`.

## ROM-y

W tym repozytorium nie ma obrazów ROM. Rdzeń będzie wczytywał ROM systemowy z karty SD jako `games/Z88/boot.rom`:
[roms/README.pl.md](roms/README.pl.md).

## Licencja

GPL-3.0 lub nowsza ([LICENSE](LICENSE)). ROM-y i programy Z88 nie są nią objęte i nie są częścią tego projektu.
