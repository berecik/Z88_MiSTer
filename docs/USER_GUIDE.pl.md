# Instrukcja użytkownika

[In English](USER_GUIDE.md) · [Powrót do README](../README.pl.md)

## Co jest potrzebne

- MiSTer z **modułem SDRAM** (dowolnej wielkości). Z88 ma przestrzeń adresową 4 MB i rdzeń trzyma ją całą w SDRAM.
- Własny obraz ROM-u Z88: [roms/README.pl.md](../roms/README.pl.md).

## Instalacja

1. Skopiuj `Z88_RRRRMMDD.rbf` do `_Computer` na karcie SD.
2. Skopiuj swój obraz ROM-u jako `games/Z88/boot.rom`. Plik 128 KB to oryginalny ROM (OZ 2.2 do 4.0); plik 512 KB to nowszy OZ
   (4.2 do 4.7.1).
3. Uruchom rdzeń z menu MiSTera. Z88 wykona twardy reset i pokaże Index.

## Ekran

Rdzeń wysyła obraz 640x360, który ekran 1920x1080 pokazuje powiększony dokładnie 3 razy. LCD komputera Z88 (640x64) to pasek
na środku. Pod nim jest panel z opisem klawiszy. **F4** chowa panel i pokazuje go znowu.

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
| Internal RAM | 512 KB, 128 KB albo 32 KB; działa po resecie |
| Clock | From MiSTer: zegar Z88 pokazuje datę i czas MiSTera i nie da się go ustawić ręcznie. Z88 only: zegar startuje od daty ROM-u i ustawia się go w programie Clock |
| Key panel (F4) | pokazuje albo chowa panel klawiszy |
| Reset | przycisk reset komputera Z88: miękki reset, pliki w RAM zostają |
| Hard reset | reset z otwartą klapką kart: OZ kasuje RAM |
| Debug strip | dla programistów: rząd kwadratów u góry ze stanem rdzenia (reset, SDRAM, licznik rozkazów) |

## Czego jeszcze nie ma

Zobacz [plan](PLAN.pl.md): pamięć ginie po zamknięciu rdzenia, nie ma kart w slotach ani
portu szeregowego.
