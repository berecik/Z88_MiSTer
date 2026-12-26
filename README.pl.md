# Cambridge Z88 dla MiSTer FPGA

[English version](README.md)

Rdzeń MiSTer FPGA komputera Cambridge Z88, przenośnego komputera firmy Cambridge Computer sir Clive'a Sinclaira (1987-88): procesor
Z80 CMOS, układ BLINK, ekran LCD 640x64, system operacyjny OZ z programami PipeDream i BBC BASIC.

**Stan: wczesny.** W symulacji rdzeń uruchamia OZ (wszystkie 13 oryginalnych ROM-ów i OZ 4.7), pokazuje Index i wykonuje BBC
BASIC z klawiatury. Kompiluje się dla MiSTera ze spełnionymi czasami, ale **nie był jeszcze uruchomiony na prawdziwym
MiSTerze**. Nie ma jeszcze ustawiania zegara, zapisu RAM, kart ani portu szeregowego. Zobacz [plan](docs/PLAN.pl.md) i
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
