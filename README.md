# BystanderAuction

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

W opcjach dodatku jest teraz pozycja **Motyw**. Klikniecie przechodzi miedzy klasyczna
stalowo-czerwona oprawa a piecioma neonowymi motywami: Cyjan, Roz, Limonka, Fiolet i Bursztyn.
Motyw zmienia tlo okien, ramki, belke tytulowa, przyciski, pola wyboru i kolor podpowiedzi;
wybor zapisuje sie w ustawieniach dodatku.
