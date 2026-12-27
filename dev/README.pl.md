# Zestaw dla programistów do rdzenia Cambridge Z88

[English](README.md)

Pisz programy dla Z88 na PC i uruchamiaj je w rdzeniu. Trzy sposoby, w tej kolejności: C, asembler, BBC BASIC.

## Co jest potrzebne

- Docker (kompilator z88dk działa z obrazu `z88dk/z88dk`) albo własny z88dk: `make ZCC=zcc`.
- Python 3 i `make`.
- Do przesyłania: wymiana plików rdzenia (patrz [instrukcja](../docs/USER_GUIDE.pl.md), rozdział „Port szeregowy
  i wymiana plików z kartą SD”).

`make` w tym folderze buduje wszystko do `build/`. `make send` kopiuje wyniki na MiSTera (`ssh mister`), do
`games/Z88/files/to_z88/`. Na Z88 uruchom Imp-Export (SQUARE X), naciśnij B i ENTER, potem wybierz „Send files to the Z88”
w menu rdzenia (F12).

## 1. C (z88dk)

| Źródło | Wynik | Jak uruchomić na Z88 |
|---|---|---|
| `c/hello.c` | `build/hello.bas` | w BBC BASIC-u (SQUARE B): `RUN "HELLO.BAS"` |
| `c/hiapp.c` | `build/hiapp.epr` | obraz karty z aplikacją: skopiuj go na kartę SD, zamontuj w menu „Cards in slots 1-3” (układ: EPROM); „HiApp” pojawi się w Indeksie (SQUARE H) |

Program uruchamiany z BASIC-a to szybka droga: nie potrzebuje karty. Karta z aplikacją to prawdziwa aplikacja Z88,
z własną nazwą w Indeksie. Oba robi ten sam kompilator:

    zcc +z88 hello.c -o hello.bas
    zcc +z88 -subtype=app -create-app hiapp.c -o hiapp.bin

Więcej przykładów jest w z88dk (`examples/z88`).

## 2. Asembler

- `asm/hello.asm` jest budowany asemblerem z z88dk do `build/helloasm.bas`; uruchom go przez `RUN "HELLOASM.BAS"`.
  Wypisuje tekst wywołaniami systemu OZ.
- BBC BASIC na Z88 ma własny asembler Z80: patrz `basic/asmdemo.txt`.

## 3. BBC BASIC

Napisz program jako plik tekstowy z numerami linii (`basic/primes.txt`). `tools/bbcbasic.py cli` zamienia go w „plik CLI”
Z88: plik z naciśnięciami klawiszy. Na Z88 otwórz Filer (SQUARE F), naciśnij strzałkę w prawo, żeby przejść do listy
plików, ustaw kursor na pliku, naciśnij ENTER, żeby go zaznaczyć, potem DIAMOND E X (Execute). Z88 przejdzie do BBC
BASIC-a, wpisze `NEW`, a potem program, linia po linii (około 10 znaków na sekundę); potem wpisz `RUN`.

Uwaga: program, który był wcześniej w BASIC-u, przepada (`NEW`). Wykonuj tylko pliki CLI: każdy inny plik Z88 też
potraktowałby jak naciśnięcia klawiszy.

W drugą stronę: `SAVE "PROG.BAS"` na Z88, wyślij plik przez Imp-Export, a na PC

    python3 tools/bbcbasic.py list PROG.BAS

pokaże program jako tekst.

## Co było testowane

Patrz wiersz etapu 9 w [planie](../docs/PLAN.pl.md).
