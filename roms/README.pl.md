# ROM-y

[In English](README.md) · [Powrót do README](../README.pl.md)

**W tym repozytorium nie ma obrazów ROM i nie będzie.** ROM systemowy Z88 (OZ) jest programem chronionym prawem autorskim. Nie
znaleźliśmy żadnego oświadczenia, że oryginalne ROM-y Cambridge Computer wolno swobodnie rozpowszechniać.

Rdzeń wczytuje ROM systemowy z karty SD jako `games/Z88/boot.rom`. Użyj niezmienionego obrazu ROM-u z własnego komputera.

## Znane obrazy OZ

To nazwy i sumy kontrolne używane przez sterownik MAME
([z88.cpp](https://github.com/mamedev/mame/blob/master/src/mame/sinclair/z88.cpp)). Każdy plik ma 131072 bajty (128 KB).

| Wersja OZ | Język | Plik w MAME | CRC32 | SHA-1 |
|---|---|---|---|---|
| 2.2 | brytyjski | `z88v220.rom` | `0ae7d0fc` | `5d89e8d98d2cc0acb8cd42dbfca601b7bd09c51e` |
| 3.0 | brytyjski | `z88v300.rom` | `802cb9aa` | `ceb688025b79454cf229cae4dbd0449df2747f79` |
| 4.0 | brytyjski | `z88v400.rom` | `1356d440` | `23c63ceced72d0a9031cba08d2ebc72ca336921d` |
| 2.5 | szwedzki | `z88v250sw.rom` | `dad01338` | `3825eee346b692b16215a500250cc0c76d2d8f0b` |
| 2.6 | norweski | `z88v260nr.rom` | `293f35c8` | `b68b8f5bb1f69fe7a24897933b1464dc79e96d80` |
| 3.13 | szwajcarski | `z88v313he.rom` | `a56d732c` | `c2276a12d457f01a8fd2e2ac238aff2b5c3559d8` |
| 3.17 | turecki | `z88v317tk.rom` | `9468d677` | `8d76e94f43846c736bf257d15d531c2df1e20fae` |
| 3.18 | niemiecki | `z88v318de.rom` | `d7eaf937` | `5acbfa324e2a6582ffd1af5f2e28086318d2ed27` |
| 3.19 | hiszpański | `z88v319es.rom` | `7a08af73` | `a99a7581f47a032e1ec3b4f534c06f00f67647df` |
| 3.21 | duński | `z88v321dk.rom` | `baa80408` | `7b0d44af2688d0fe47667e0424860aafa0948dae` |
| 3.23 | włoski | `z88v323it.rom` | `13f54308` | `29bda04ae803f2dff6357d81b3894db669d12dbf` |
| 3.26 | francuski | `z88v326fr.rom` | `218fbb72` | `6e4c590f40f5b14d66e6559807f538fb5fa91474` |
| 4.01 | fiński (nieoficjalny, 2002) | `z88v401fi.rom` | `ecd7f3f6` | `bf8d3e083f1959e5a0d7e9c8d2ad0c14abd46381` |

Polska wersja OZ nie jest znana. Sumy kontrolne zostały przepisane ze źródeł MAME; zestaw ROM-ów MAME dał te same CRC32 dla wszystkich 13 plików.

## Nowsze OZ (4.2 do 4.7.1)

Projekt Cambridge Z88 publikuje nowsze wersje OZ (ostatnia to 4.7.1, maj 2018) i podaje, że są wydane na licencji GNU GPL v2
([informacje o wydaniu](https://cambridgez88.jira.com/wiki/spaces/OZ/pages/104562695/OZ+V4.7+Release+Notes),
[pliki](https://sourceforge.net/projects/z88/files/Z88%20ROM/)). Wymagają 512 KB pamięci flash w slocie 0 lub 1. Ich obsługa jest
w planie, ale tych plików też tu nie przechowujemy.
