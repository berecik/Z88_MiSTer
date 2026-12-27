# Plan projektu

[In English](PLAN.md) · [Powrót do README](../README.pl.md)

Stan na 27 grudnia 2026: **etapy 1 do 3 działają w symulacji oraz, z OZ 4.0 UK, na prawdziwym MiSTerze.** Tabela w punkcie 3 mówi, co i jak było testowane.

## 1. Wyniki rozpoznania

### 1.1 Istniejące projekty FPGA

| Projekt | Co to jest | Stan | Licencja |
|---|---|---|---|
| [Torlus/z88fpga](https://github.com/Torlus/z88fpga) | Z88 w Verilogu na płytkę Altera DE1 (procesor TV80, `z88_blink.v`, ekran, VGA, klawiatura PS/2, test w Verilatorze). To jest projekt "Z88 on DE1"; zob. wpisy [Z88 FPGA](https://cambridgez88.jira.com/wiki/spaces/welcome/blog/2016/04/10/81789314/Z88+FPGA) i "Z88 FPGA running!" (październik 2016). | 155 commitów, ostatni 18 października 2016. README nie podaje stanu. Według nazw plików nie ma portu szeregowego ani zapisu kart. | **Brak pliku licencji** (GitHub nie podaje żadnej), więc wszystkie prawa są zastrzeżone. Zawiera też dwa obrazy ROM. |
| [jimconner/Z88_FPGA_Display](https://github.com/jimconner/Z88_FPGA_Display) | Pokazuje obraz prawdziwego Z88 na innym LCD (Tang Nano 20K). To nie jest rdzeń komputera. | 1 commit | MIT |
| MiSTer, MiST, ZX-Uno, ZX Spectrum Next | Nie znaleziono rdzenia Z88 (wyszukiwanie w GitHubie, organizacja MiSTer-devel). | | |

**Decyzja: piszemy nowy rdzeń.** Projektu na DE1 nie można przenieść, bo nie ma licencji; nikomu nie wolno kopiować ani zmieniać
jego kodu. Jest też niepełny i zrobiony na inną płytkę. Nie kopiujemy z niego kodu.

### 1.2 Sprzęt (sprawdzone w źródłach z punktu 1.4)

- **Procesor:** Z80 CMOS (Z84C00). Kwarc 9,8304 MHz, dzielony przez 3 w układzie BLINK: **3,2768 MHz**. (W notatkach z 1988 r.
  wydrukowano "3.2876"; to błąd druku.)
- **BLINK** (matryca bramek NEC uPD65031) robi całą resztę. Porty:

  | Port | Zapis | Odczyt |
  |---|---|---|
  | `70`-`73` | PB0-PB3: adresy czterech czcionek | |
  | `74` | SBR: adres pliku ekranu | |
  | `B0` | COM: głośnik (SRUN, SBIT), OVERP, RESTIM, PROGRAM, RAMS, VPPON, LCDON | |
  | `B1` | INT: KWAIT, A19, FLAP, UART, BTL, KEY, TIME, GINT | STA: stan przerwań |
  | `B2` | | KBD: klawiatura (wiersz wybierają linie adresowe A8-A15) |
  | `B3` | EPR: czasy programowania EPROM | |
  | `B4`, `B5`, `B6` | TACK, TMK, ACK | TSTA (`B5`) |
  | `D0`-`D4` | SR0-SR3: bank dla każdego segmentu | TIM0-TIM4: liczniki zegara |
  | `E0`-`E6` | RXC, TXD, TXC, UMK, UAK | RXD, RXE, UIT |

- **Pamięć:** 4 MB = 256 banków po 16 KB. Banki `00`-`1F` wewnętrzny ROM, `20`-`3F` wewnętrzny RAM, `40`-`7F` slot 1, `80`-`BF`
  slot 2, `C0`-`FF` slot 3. Cztery segmenty po 16 KB. Segment 0 jest podzielony: dolne 8 KB to bank 0 ROM albo bank `20` RAM
  (COM.RAMS), górne 8 KB to połowa banku z SR0. Małe karty powtarzają się w całym slocie.
- **LCD:** 640x64. Plik ekranu ma 2 KB: 8 wierszy po 256 bajtów, 2 bajty na znak, w wierszu czytanych jest 108 znaków. Atrybuty:
  hires, odwrócenie, miganie (okres 1 s), szarość, podkreślenie. Znaki lores mają 6 pikseli szerokości, hires 8. Cztery czcionki: LORES0
  (RAM, 64 znaki użytkownika), LORES1 (ROM), HIRES0 (RAM, mapa), HIRES1 (ROM). Kody specjalne: kursor, znak pusty.
- **Klawiatura:** matryca 8x8; cała tabela zgadza się między Developers' Notes a MAME.
- **Zegar:** TIM0 liczy jednostki 5 ms (0-199), TIM1 sekundy, TIM2-TIM4 minuty (21 bitów). Przerwania TICK, SEC, MIN.
- **Uśpienie:** drzemka (zegar Z80 staje przy odczycie klawiatury z KWAIT) i śpiączka (HALT; rejestr I wybiera klawisze
  budzące; oba klawisze Shift budzą komputer).
- **Port szeregowy:** 75 do 38400 bodów, osobna prędkość nadawania i odbioru, linie RTS/CTS/DCD/DTR, gniazdo 9-stykowe.
- **Głośnik:** sterowany bitem COM.SBIT, tonem 3200 Hz albo linią TxD.
- **Karty:** RAM (32 KB do 1 MB), EPROM (32, 128, 256 KB; zapis tylko w slocie 3 z VPP), flash (Intel 28F008S5, 1 MB).

### 1.3 ROM-y i prawa

- Oficjalne wersje OZ: 2.2 i 3.0 (brytyjskie, identyczne poza numerem), 4.0 (brytyjska) oraz 2.5 szwedzka, 2.6 duńska/norweska,
  3.12 i 3.26 francuska, 3.13 szwajcarska, 3.17 turecka, 3.18 niemiecka, 3.19 hiszpańska, 3.21 duńska, 3.23 włoska. Nieoficjalne:
  4.01 fińska, islandzka. **Polskiej wersji nie ma** na żadnej znalezionej liście. Nazwy i sumy kontrolne:
  [roms/README.pl.md](../roms/README.pl.md).
- Prawa: oryginalne ROM-y są objęte prawami Cambridge Computer. **Nie znaleźliśmy zgody** na ich rozpowszechnianie ani informacji,
  kto dziś ma te prawa. Dlatego: żadnych ROM-ów w repozytorium; rdzeń czyta `boot.rom` z karty SD.
- OZ 4.2 do 4.7.1 (2012-2018) napisano od nowa na podstawie deasemblacji wersji 4.0. Projekt podaje licencję GPL v2. Wymaga
  512 KB pamięci flash w slocie 0 lub 1.

### 1.4 Źródła

- Z88 Developers' Notes v3.27: [sprzęt](https://worldofspectrum.org/z88forever/dn327/hardware.htm),
  [płyta główna](https://worldofspectrum.org/z88forever/dn327/motherbd.htm),
  [pliki ekranu](https://worldofspectrum.org/z88forever/dn327/scrfiles.htm),
  [port szeregowy](https://worldofspectrum.org/z88forever/dn327/serintfc.htm),
  [spis treści](https://worldofspectrum.org/z88forever/dn327/index.htm);
  [wydanie z 1988 r.](https://www.cl.cam.ac.uk/~jrh13/devnotes/all.html); aktualne wydanie jest na
  [wiki Cambridge Z88](https://cambridgez88.jira.com/wiki/spaces/DN/)
- MAME (BSD-3-Clause): [z88.cpp](https://github.com/mamedev/mame/blob/master/src/mame/sinclair/z88.cpp),
  [z88_v.cpp](https://github.com/mamedev/mame/blob/master/src/mame/sinclair/z88_v.cpp),
  [upd65031.cpp](https://github.com/mamedev/mame/blob/master/src/mame/sinclair/upd65031.cpp),
  [karty](https://github.com/mamedev/mame/tree/master/src/devices/bus/z88)
- OZ: [lista wydań](https://cambridgez88.jira.com/wiki/spaces/OZ/pages/12746769/Release+summary),
  [źródła](https://bitbucket.org/cambridge/oz), [pliki ROM](https://sourceforge.net/projects/z88/files/Z88%20ROM/)
- Emulator OZvm: [wiki](https://cambridgez88.jira.com/wiki/spaces/OZVM/), [SourceForge](https://sourceforge.net/projects/z88/)
- Listy wersji OZ: [z88vers](http://privat.bahnhof.se/wb782177/z88/z88vers.htm),
  [Retro Isle](http://retroisle.com/sinclair/z88/Technical/Hardware/Z88-OZversions.php)
- [z88dk](https://github.com/z88dk/z88dk), [Wikipedia](https://en.wikipedia.org/wiki/Cambridge_Z88)

### 1.5 Jeszcze niesprawdzone

Tych stron nasze narzędzia nie mogły otworzyć (wymagają przeglądarki), więc poniższe fakty są nadal otwarte:

- formaty plików OZvm (`.epr`, `.z88`). Sprawdzone po pierwszej wersji planu: [źródła OZ](https://bitbucket.org/cambridge/oz)
  mają nagłówki GPL v2 lub nowszej i podają, że powstały z deasemblacji OZ 4.0 UK; OZvm 1.3.1 jest na GPL v2. Oba służą do
  porównania zachowania;
- format transmisji EazyLink. (Imp-Export jest już znany z symulacji: `ESC N` nazwa `ESC F` dane `ESC E` dla każdego pliku, `ESC Z` na końcu wsadu, `ESC B` i dwie cyfry szesnastkowe dla bajtu, który nie jest zwykłym tekstem);
- cel Z88 w z88dk (potrzebny w etapie 9);
- polecenia kart flash i sloty, w których flash można zapisywać;
- jak prawdziwy LCD robi szarość; kody hires `100`-`2FF` (notatki i MAME się różnią);
- wartości niektórych rejestrów po resecie (MAME i OZvm się różnią; rdzeń idzie za OZvm). NMI: według źródeł OZ zgłasza je
  zanik zasilania, otwarcie klapki albo włożenie karty; rdzeń jeszcze go nie zgłasza.

## 2. Projekt

- **Szkielet:** `sys/` z Template_MiSTer, układ i narzędzia jak w rdzeniu Elwro 800 Junior (`rtl/`, `sim/`, `tools/compile.sh`).
- **Procesor:** T80 (ten sam co w rdzeniu Elwro).
- **Zegar:** PLL 39,3216 MHz = 4 x 9,8304 MHz; procesor dostaje co 12. cykl. Każdy takt procesora ma dwa okna dostępu do
  pamięci po 6 cykli: jedno dla procesora, jedno dla LCD (tak jak BLINK dzieli pamięć).
- **BLINK:** nowy kod w SystemVerilogu, pisany według Developers' Notes; MAME i OZvm służą do porównania zachowania.
- **Pamięć:** wewnętrzny ROM 512 KB, wewnętrzny RAM 512 KB i trzy sloty po 1 MB dają 4 MB, więcej niż własna pamięć FPGA. Plan:
  wszystko trzyma moduł SDRAM; bez niego działałaby tylko mała maszyna (128 KB ROM, 128 KB RAM, bez kart).
- **Obraz:** LCD jest rysowany do bufora 640x64, czytany z pliku ekranu i czcionek tak, jak robi to BLINK. Wyjście to 640x360
  przy 60 Hz (x3 = 1920x1080): pasek LCD na środku i panel klawiszy pod nim (F4). Kolory jak w OZvm.
- **Licencja:** GPL-3.0 lub nowsza (wymaga tego `sys/hps_io.sv`).

## 3. Etapy

Każdy etap najpierw w symulacji (C++ i Verilator, obraz zapisany do pliku PNG), potem na prawdziwym MiSTerze.

| Etap | Cel | Stan |
|---|---|---|
| 1 | Procesor, stronicowanie BLINK, ROM; pojawia się ekran startowy OZ | symulacja: wszystkie 13 oryginalnych ROM-ów, OZ 4.3.1 i OZ 4.7 dochodzą do Indexu; skompilowane, czasy spełnione; **na MiSTerze: OZ 4.0 UK dochodzi do Indexu, miękki reset działa** (inne ROM-y tam nie próbowane) |
| 2 | LCD ze wszystkimi atrybutami, skalowany na 1920x1080 | symulacja: obraz 640x360 z LCD i panelem klawiszy; widziane: szarość, odwrócenie, podkreślenie i kursor; miganie jeszcze nie; **na MiSTerze: ten sam obraz, z mapą PipeDreama** (widziane na zrzutach ekranu rdzenia, nie na monitorze) |
| 3 | Klawiatura: klawisze PC dla Index, Menu, Help, Square, Diamond | symulacja na poziomie matrycy: BBC BASIC uruchomiony przez □B i wpisane polecenie; oba SHIFT-y wyłączają i włączają; **na MiSTerze** (klawisze wysyłane przez wirtualną klawiaturę): litery, cyfry, SHIFT, ENTER, ESC, F1-F4, Alt jako SQUARE, oba SHIFT-y; używane BBC BASIC, PipeDream i Clock; DIAMOND, strzałki i pozostałe znaki jeszcze nie próbowane |
| 4 | Przerwania, zegar ustawiany z MiSTera, uśpienie i budzenie, głośnik | działa w symulacji: przerwania, drzemka i śpiączka; Clock pokazuje czas MiSTera (OZ 2.2, 4.0, 4.3.1, 4.7); głośnik daje 3200 Hz przez 200 ms po `VDU 7`. Na prawdziwym MiSTerze Clock pokazuje czas MiSTera (OZ 4.0); dźwięku tam jeszcze nikt nie słyszał. NMI nie testowane |
| 5 | RAM zapisywany na karcie SD | działa: RAM to plik `games/Z88/boot.vhd`, wczytywany przy starcie i zapisywany przy otwarciu menu. Symulacja z OZ 4.0 (128 KB) i OZ 4.7 (512 KB). **Na MiSTerze** (OZ 4.0): program w BASIC-u zapisany przez `SAVE`, otwarte menu, rdzeń wczytany od nowa, program wczytany i uruchomiony (także z wydaną wersją 20261230). Nie testowane: plik tylko do odczytu, pliki innych rozmiarów na MiSTerze |
| 6 | Karty w slotach 1-3: RAM, EPROM, flash, z zapisem | działa w symulacji. Poziom układu (ROM testowy `tools/selftest/make_cardtest.py`): flash AMD 128 KB i 512 KB (identyfikacja, programowanie, kasowanie sektora), flash Intel 512 KB (z napięciem programującym i bez), programowanie EPROM, karta RAM; zmieniona karta wraca do swojego pliku. Z OZ: OZ 4.0 pokazuje kartę RAM 512 KB (przy starcie i włożoną w czasie pracy) oraz kartę ROM 128 KB; OZ 4.7 tworzy i kataloguje obszar plików na karcie flash AMD 1 MB w slocie 3, a zapisany plik ma nagłówek obszaru plików. **Na MiSTerze** (OZ 4.0, wersja 20261231): OZ pokazuje kartę RAM 512 KB w slocie 1 i kartę ROM 128 KB w slocie 2; program zapisany w `:RAM.1` i program w `:RAM.0` wczytują się po ponownym wczytaniu rdzenia. Flash i EPROM nie były tam próbowane. Nie testowane: prawdziwe karty z programami, zapis plików na kartę, flash Intel i EPROM pod OZ, wyjmowanie kart |
| 7 | Port szeregowy przez UART MiSTera; wymiana plików z folderem na karcie | działa w symulacji (OZ 4.0, 9600 bodów, model drugiego końca kabla): Imp-Export wysyła program w BASIC-u, bajt w bajt dobrze; plik 1350 bajtów z danymi binarnymi jest odbierany w trybie wsadowym („End of file”, „End of batch”) z użyciem XOFF/XON i linii RTS, a potem odesłany bez zmian. `tools/z88link.py` (program na MiSTerze) jest sprawdzony na PC z pseudoterminalem i bajtami przechwyconymi z symulacji. **Na MiSTerze** (OZ 4.0, wersja 20270101): program w BASIC-u wysłany przez Imp-Export trafia do `files/from_z88/`; plik 1350 bajtów z `files/to_z88/`, wysłany pozycją menu, jest odebrany przez Z88 („Using remote name: W”) i odesłany wraca bajt w bajt taki sam. Nie testowane: prędkości inne niż 9600, parzystość, program Terminal, EazyLink |
| 8 | Test programów: PipeDream, BBC BASIC, Diary, Calendar, Terminal | zaliczony w symulacji i **na MiSTerze** (OZ 4.0, wersja 20270101, klawisze wysyłane przez wirtualną klawiaturę; obraz `img/mister-programs.png`). BBC BASIC: program z pętlą FOR, `SQR` i funkcjami tekstowymi daje dobre liczby (1.41421356 ...). PipeDream: tekst, wyrażenia `2+3` i `B1*10` pokazują 5.00 i 50.00, plik zapisuje się przez DIAMOND FS i widać go w Filerze. Diary: otwiera się na dacie MiSTera, przyjmuje tekst, pokazuje menu. Calendar: grudzień 2026 z dobrymi dniami tygodnia, dzisiejszy dzień zaznaczony; przejście do następnego miesiąca działa (symulacja). Terminal: tekst z portu szeregowego pojawia się na ekranie, wpisane klawisze wychodzą na port. Nie testowane: drukowanie, wczytywanie plików w PipeDream i Diary, Alarm, Kalkulator, inne wersje ROM-u, prawdziwa klawiatura obsługiwana przez człowieka |
| 9 | Zestaw dla programistów: C (z88dk), asembler, BBC BASIC | `dev/` (patrz `dev/README.pl.md`): przykłady, Makefile uruchamiający z88dk z Dockera, `tools/bbcbasic.py`. W symulacji (OZ 4.0): program w C wysłany przez Imp-Export i uruchomiony z BASIC-a wypisuje dobry tekst; karta z aplikacją w C (`hiapp.epr`, 32 KB, slot 1) pojawia się w Indeksie i działa. **Na MiSTerze** (OZ 4.0): ten sam program w C i karta z aplikacją (slot 2); program w asemblerze zbudowany przez z88dk; listing w BASIC-u zamieniony w plik CLI i wykonany z Filera (liczby pierwsze); asembler wbudowany w BBC BASIC (20+22 = 42). Pozycja menu „Send files to the Z88” wysyła teraz krótki kod linią danych (wcześniejszy sygnał na linii sterującej włączał się sam przy wczytywaniu rdzenia); sprawdzone na MiSTerze z wersją 20270102: przy wczytaniu rdzenia nic nie jest wysyłane, a pozycja menu rozpoczyna transmisję. Nie testowane: inne przykłady z88dk (grafika, matematyka), większe programy, z88dk bez Dockera |

## 4. Decyzje (26 grudnia 2026)

1. Rdzeń wymaga modułu SDRAM.
2. Klawisze: F1 Help, F2 Index, F3 Menu, Ctrl = Diamond, Alt = Square; F4 pokazuje albo chowa panel klawiszy.
3. Zegar: datę można ustawić wpisywanymi klawiszami albo zapisem do zmiennych OZ. Same liczniki BLINK nie wystarczą: mieszczą
   tylko 4 lata, a OZ liczy od daty swojego ROM-u.
4. Obraz: LCD i panel klawiszy pod nim.
5. Główny ROM do testów: OZ 4.0 UK. Pozostałe wersje mają test startu.
6. OZ 4.7 (512 KB w slocie 0) jest obsługiwany od początku. Zapis do flash w slocie 0 przyjdzie z etapem 6.
7. Wymiana plików: najpierw Imp-Export.
