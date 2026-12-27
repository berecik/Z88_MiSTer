# Instrukcja użytkownika

[In English](USER_GUIDE.md) · [Powrót do README](../README.pl.md)

## Co jest potrzebne

- MiSTer z **modułem SDRAM** (dowolnej wielkości). Z88 ma przestrzeń adresową 4 MB i rdzeń trzyma ją całą w SDRAM.
- Własny obraz ROM-u Z88: [roms/README.pl.md](../roms/README.pl.md).

## Instalacja

1. Skopiuj `Z88_RRRRMMDD.rbf` do `_Computer` na karcie SD (albo użyj pliku downloadera, patrz README).
2. Skopiuj swój obraz ROM-u jako `games/Z88/boot.rom`. Plik 128 KB to oryginalny ROM (OZ 2.2 do 4.0); plik 512 KB to nowszy OZ
   (4.2 do 4.7.1).
3. Zrób plik RAM `games/Z88/boot.vhd`: uruchom `z88_setup` z menu Scripts albo sam zrób pusty plik 512 KB.
4. Uruchom rdzeń z menu MiSTera. Z88 pokaże Index.

## Twoje pliki: plik RAM

Prawdziwy Z88 trzyma pliki w pamięci RAM podtrzymywanej bateriami. Rdzeń trzyma tę pamięć w pliku `games/Z88/boot.vhd`:

- Przy starcie rdzeń wczytuje plik do RAM i Z88 robi miękki reset. Pliki są na miejscu; otwarte programy są zamknięte,
  tak jak po przycisku reset w prawdziwym Z88.
- **RAM jest zapisywany do pliku przy każdym otwarciu menu (F12)** oraz pozycją menu „Save RAM to the file now”. Z88 stoi
  wtedy przez około sekundę. Czyli: otwórz menu, zanim wyłączysz MiSTera albo wczytasz inny rdzeń.
- Bez tego pliku rdzeń działa, ale wszystko ginie po jego zamknięciu.
- „Mount RAM file” w menu wybiera inny plik. Kopia `boot.vhd` to kopia zapasowa całego Z88.

## Karty w slotach 1-3

Karta to plik z zawartością jej układu, od pierwszego do ostatniego bajtu, bez nagłówka (tak samo jak pliki `.epr`
emulatora OZvm). Rozmiar: od 32 KB do 1 MB (potęga dwójki); mniejsza karta powtarza się w całym slocie, jak w prawdziwym
Z88.

1. W menu otwórz **Cards in slots 1-3**.
2. Najpierw wybierz **układ** (chip) slotu, potem zamontuj plik pozycją **Card in slot N**.
3. Żeby wyjąć kartę, stań na tej samej pozycji i naciśnij Backspace.

| Układ | Co to jest | Zapis |
|---|---|---|
| EPROM | karty z programami i karty plików EPROM | tylko w slocie 3, poleceniami EPROM Filera (jak w prawdziwym Z88); bity można tylko kasować do zera, kasownika nie ma |
| RAM | karta RAM; nowa to plik wypełniony zerami | tak; Z88 jest resetowany przy wkładaniu i wyjmowaniu, bo OZ przyjmuje karty RAM tylko przy resecie |
| Flash AMD | AMD 29F010B (128 KB), 29F040B (512 KB), 29F080B (1 MB); nowa to plik wypełniony FF | tak, w każdym slocie |
| Flash Intel | Intel 28F004S5 (512 KB), 28F008SA (1 MB); nowa to plik wypełniony FF | tylko w slocie 3 (potrzebuje napięcia programującego, jak w prawdziwym Z88) |

Przy pozostałych kartach rdzeń otwiera klapkę kart, zmienia kartę i zamyka klapkę, więc OZ zauważa zmianę.

Pliki `games/Z88/boot1.vhd`, `boot2.vhd` i `boot3.vhd` trafiają do slotów 1, 2 i 3 przy starcie rdzenia. Typy układów są
pamiętane razem z innymi ustawieniami (zapisz je w menu MiSTera).

**Zmienione karty są zapisywane do swoich plików przy otwarciu menu (F12)**, tak jak wewnętrzny RAM. Plik, który na karcie
SD jest tylko do odczytu, nigdy nie jest zapisywany.

## Ekran

Rdzeń wysyła obraz 640x360, który ekran 1920x1080 pokazuje powiększony dokładnie 3 razy. LCD komputera Z88 (640x64) to pasek
u góry. Pod nim jest panel z opisem klawiszy dużymi literami. **F4** chowa panel (LCD przechodzi wtedy na środek)
i pokazuje go znowu.

## Klawisze

| Klawisz Z88 | Klawisz PC |
|---|---|
| INDEX | F2 |
| MENU | F3 |
| HELP | F1 |
| DIAMOND (◇) | Ctrl |
| SQUARE (□) | Alt |
| DEL | Backspace albo Delete |
| ESC, TAB, CAPS LOCK, ENTER, strzałki | te same klawisze |
| £ | ` (na lewo od 1) |
| oba klawisze SHIFT | wyłączają i włączają Z88 |

Pozostałe klawisze są w tych samych miejscach co na klawiaturze PC w układzie US (na przykład Shift+2 daje `@`).

## Menu (F12)

| Pozycja | Znaczenie |
|---|---|
| Load ROM | wczytuje inny obraz ROM-u i uruchamia Z88 od nowa |
| Cards in slots 1-3 | strona z plikiem karty i typem układu każdego slotu (patrz wyżej) |
| Mount RAM file | wybiera plik, który trzyma RAM; jest od razu wczytywany |
| Save RAM to the file now | zapisuje RAM do pliku (otwarcie menu robi to samo) |
| Internal RAM | 512 KB, 128 KB albo 32 KB; działa po resecie |
| Clock | From MiSTer: zegar Z88 pokazuje datę i czas MiSTera i nie da się go ustawić ręcznie. Z88 only: zegar startuje od daty ROM-u i ustawia się go w programie Clock |
| Key panel (F4) | pokazuje albo chowa panel klawiszy |
| Reset | przycisk reset komputera Z88: miękki reset, pliki w RAM zostają |
| Hard reset | reset z otwartą klapką kart: OZ kasuje RAM |
| Debug strip | dla programistów: rząd kwadratów u góry ze stanem rdzenia (reset, SDRAM, licznik rozkazów) |

## Czego jeszcze nie ma

Zobacz [plan](PLAN.pl.md): nie ma jeszcze portu szeregowego ani wymiany plików z kartą SD.
