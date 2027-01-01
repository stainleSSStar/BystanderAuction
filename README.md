# BystanderAuction

## Wspolne pryzmatyczne motywy okien

Trzy identyczne motywy sa dostepne we wszystkich osmiu dodatkach Bystander: **Pryzmat: Aurora**, **Pryzmat: Orbity**, **Pryzmat: Fala**. Maja zaokraglone wielokolorowe ramki, gladkie ciemne tlo i pasujace panele konfiguracji, menu, przyciski, pola oraz przelaczniki.

Wybor: `okno dodatku -> ikona opcji -> Motyw`. Pierwsze trzy klikniecia po klasycznym motywie wybieraja Aurore, Orbity i Fale. Lacznie jest 49 motywow; poprzednie pozostaly dostepne. Kazdy addon zapisuje wybor osobno: ustaw te sama nazwe w pozostalych, aby ujednolicic UI. Po podmianie folderow uruchom klienta gry od nowa, aby wczytal nowe tekstury.

[Podglad trzech motywow okien](docs/prism-windows.png), renderowany poza gra z prawdziwych ramek dodatku. Testy funkcjonalne i `python tests/test_prism_windows.py` sprawdzaja implementacje; wyglad w kliencie gry wymaga jeszcze oceny. `python tools/preview_prism_windows.py` odswieza podglad.

Dodatek do **World of Warcraft Wrath of the Lich King 3.3.5a** (build 12340). Zastepuje okno domu aukcyjnego zwiezla lista: sam wczytuje wszystkie strony, laczy powtarzajace sie aukcje w jeden wiersz i pokazuje cene za sztuke i za stack.

**[Pobierz dodatek z najnowszego wydania](https://github.com/stainleSSStar/BystanderAuction/releases/latest)** / [Instrukcja](BystanderAuction/README.txt) / [Kod Lua](BystanderAuction)

![Widok przedmiotow](docs/przedmioty.png)
![Zakup w widoku ofert](docs/oferty.png)
![Sprzedaz](docs/sprzedaz.png)

*Podglad wygenerowany poza gra z danych testowych, z polami zamiast ikon.*

> **Stan:** dodatek przechodzi testy na atrapie klienta 3.3.5a i serwera aukcji, ale nie byl jeszcze sprawdzony w prawdziwym kliencie. Bledy zglaszaj w [Issues](https://github.com/stainleSSStar/BystanderAuction/issues), najlepiej z trescia bledu Lua (`/console scriptErrors 1`).

Do gry kopiuje sie tylko wewnetrzny folder [BystanderAuction](BystanderAuction).

## Zmiany w 1.1.0

- Nowy wyglad okien: ciemna stal z czerwona krawedzia, wspolny dla wszystkich dodatkow Bystander. Dzialanie bez zmian.
- Nazwa na liscie AddOns jest czerwono-zlota.

## Testy

```
pip install lupa pillow numpy
python tests/run.py
python tools/preview.py
```

## Motywy okien

W opcjach dodatku jest pozycja **Motyw**. Klikniecie przechodzi miedzy 49 motywami okien:
klasyczna stal z czerwienia, 25 neonowych (m.in. Cyjan, Roz, Limonka, Fiolet, Bursztyn, Lod,
Magneta, Szmaragd, Turkus, Lawenda, Slonce, Plomien) oraz 20 cyberowych (Matrix, Terminal,
Glitch, Hologram, VHS, Laser, Chrom, Neon Noir, Firewall, Darknet, Binarny, Arcade, Synteza,
Netrunner, Kwant, Wirus, Protokol, Implant, Nadzor, Piksel). Motyw zmienia tlo okien, ramki,
belke tytulowa, przyciski, pola wyboru i kolor prefiksu czatu; wybor zapisuje sie w ustawieniach.
