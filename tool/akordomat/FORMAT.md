# Chwyty przy sylabach: format `syl`

Zapis to tekst piosenki z chwytami w nawiasach kwadratowych:

```
Bo jeśli [d]to ostatni [B]re[F]_js [a d]
```

## Zasady

**1. Chwyt wchodzi na znaku, który stoi zaraz za nawiasem.** To jest cała reguła. Pozostałe punkty mówią tylko, jakie znaki mogą stać za nawiasem.

**2. Za nawiasem litera: chwyt wchodzi razem z tą głoską.**

| zapis        | znaczenie   |
|--------------|-------------|
| `[B]Proszę`  | B na „Pro”  |
| `o[B]statni` | B na „stat” |
| `re[F]js`    | F na „j”    |

**3. Za nawiasem `_`: chwyt wchodzi w środku przeciąganej głoski.** `_` oznacza przedłużenie głoski stojącej przed nim. Piszemy go tylko wtedy, gdy w trakcie przedłużenia zmienia się chwyt.

| zapis         | znaczenie                                                            |
|---------------|----------------------------------------------------------------------|
| `[B]re[F]_js` | „e” zaczyna się na B, w jego trakcie wchodzi F, a „js” jest już na F |
| `je[a]_st`    | a wchodzi w środku przeciąganego „e”                                 |
| `źle[a]_`     | a wchodzi w środku przeciąganego końcowego „e”                       |

**4. Nawias ze spacją przed i po: pauza, kiedy nikt nie śpiewa.** Początek i koniec linii liczą się jak spacja.

| zapis               | znaczenie                                         |
|---------------------|---------------------------------------------------|
| `rejs [a d]`        | po „rejs” wokal milknie, a gitara gra a, potem d  |
| `mieście [C2] - co` | pauza w środku linii                              |
| `[G C2 G C2]`       | cała linia bez tekstu, czyli wstęp albo przejście |

**5. Pauza między dwiema liniami idzie na koniec wcześniejszej linii.** Tak samo robi dziś śpiewnik w kolumnie chwytów. Chwyt przed tekstem (`[a] Czego…`) jest tylko na początku części, kiedy wcześniej nie ma żadnej linii.

**6. Chwyty wchodzące w tym samym miejscu idą do jednego nawiasu**, oddzielone spacjami i w kolejności grania.

| zapis           | znaczenie                                   |
|-----------------|---------------------------------------------|
| `[B]re[F C]_js` | w trakcie jednego „e” wchodzą kolejno F i C |
| `rejs [a d]`    | w jednej pauzie kolejno a i d               |

**7. Błędy, które zgłasza walidator:**
- `źle[a]`: nawias przyklejony do końca słowa. Trzeba napisać `źle[a]_` (zmiana w trakcie „e”) albo `źle [a]` (zmiana po zamilknięciu).
- `[G][C2]`: dwa nawiasy obok siebie. Trzeba napisać `[G C2]`.
- `[F]_[C]_`: dwa nawiasy na jednym przedłużeniu. Trzeba napisać `[F C]_`.
- `ż[G]ono`: nawias między spółgłoską a samogłoską tej samej sylaby. To tylko ostrzeżenie, bo to częsty błąd z Wywroty.

## Ściąga

| za nawiasem stoi                  | chwyt wchodzi                          |
|-----------------------------------|----------------------------------------|
| litera                            | razem z tą głoską                      |
| `_`                               | w środku przeciąganej głoski przed `_` |
| spacja, przed nawiasem też spacja | w pauzie                               |

## Przykład: Pastempomat (Dawid Podsiadło)

Cała piosenka jest w [`gt_syllables/o!_pastempomat.chordpro`](gt_syllables/o!_pastempomat.chordpro). Zapis pochodzi z Wywroty i został sprawdzony na nagraniu c9B4Z_HRAcI.

```
Bo jeśli [d]to ostatni [B]re[F]_js [a d]
Mijam o[B]statni promień słońca [F]
Wiesz, że tak bardzo lubię [a]dzień
[F]Czemu jest mi tutaj [d]aż tak źle[a]_
```

Tak to wyświetla apka: `_` to przeciągnięcie, a `·` to pauza.

```
         d          B F   a d
Bo jeśli to ostatni re_js · ·

       B                     F
Mijam ostatni promień słońca ·

                           a
Wiesz, że tak bardzo lubię dzień

F                   d         a
Czemu jest mi tutaj aż tak źle_
```

## Zapis w `.hrcpsng`

Piosenka ma pole `format` z nazwą i wersją formatu. Cała piosenka jest zapisana w jednym formacie.

| `format`                          | części piosenki                                                |
|-----------------------------------|----------------------------------------------------------------|
| brak pola                         | dzisiejszy zapis: `text` + `chords` (chwyty przy linijkach)    |
| `{"name": "syl", "version": 1}`   | tylko `syl`: tekst z chwytami w nawiasach według zasad powyżej |

```json
{
  "title": "Pastempomat",
  "format": {"name": "syl", "version": 1},
  "parts": [
    { "syl": "Wpatrzony w [B]białe snopy światła [F]\nPóźną nocą pod [a]prąd\nBo jeśli [d]to ostatni [B]re[F]_js [a d]", "shift": false }
  ]
}
```

- **Nic nie jest zapisane dwa razy.** W formacie `syl` tekst to `syl` bez nawiasów i bez `_`, a chwyty przy linijkach to chwyty z `syl` po kolei.
- **Numer wersji** pozwala później zmienić zasady (`version: 2`) i porównywać wersje liczbowo, bez parsowania napisu, bez zgadywania, według których reguł zapisano starą piosenkę.
- **Brak pola** oznacza dzisiejszy format, więc istniejących piosenek nie trzeba ruszać.
- **Przyszła apka, która nie zna formatu z pola `format`** (np. `syl` w wersji 2), pokazuje piosenkę jako niedostępną w tej wersji, zamiast wyświetlać ją błędnie.

Model piosenki w `harcapp_core` daje `text` i `chords` dla obu formatów. Moduł podobieństwa, wyszukiwarka, piosenkomat i kody udostępniania korzystają z nich bez zmian.

**Dzisiejsze wersje apki** nie znają ani pola `format`, ani `syl`. Jeśli dostają `all_songs` w tym samym pliku co nowe, to przy publikacji trzeba im wygenerować `text` i `chords`, osobną kopią pliku albo dopisaniem obu pól w wersji do wysyłki. W repo źródłem prawdy zostaje `syl`.

Nazwy chwytów są takie same jak w `chords`: polska notacja, a transpozycja działa bez zmian.

## Edytor

Każda linia to rząd klocków sylab, a między słowami i na końcach linii są sloty na pauzy (`▫`):

```
 ▫ [Bo] ▫ [jeś][li] ▫ [to] ▫ [o][stat][ni] ▫ [rejs] ▫
                      d              B    F    a d
```

- **Kliknięcie klocka** ustawia chwyt na początku sylaby. Rozwinięcie klocka pokazuje jego głoski i przedłużenie `_`, więc chwyt można postawić na konkretnej głosce albo w trakcie przedłużenia.
- **Kliknięcie slotu** to chwyt w pauzie.
- **Każde miejsce trzyma listę chwytów**, którą można dopisywać, zmieniać i przestawiać.
- **Przeciągnięcie chwytu** przenosi go w inne miejsce.
- **Akordomat** wypełnia linię propozycją, a człowiek tylko ją poprawia.

Sylabizator służy edytorowi tylko do podpowiadania podziału. Gdy podzieli źle, np. `mieś·cie` zamiast `mie·ście`, decyduje miejsce nawiasu.

## Eksport i import

- **Eksport do ChordPro:** `[F C]` staje się `[F][C]`, a `_` znika.
- **Import:** zamienia `[F][C]` na `[F C]`. Nawiasy przyklejone do końca słowa trzeba rozstrzygnąć ręcznie jako `_` albo pauzę.
- **Import „chords over lyrics”** (Ultimate Guitar): kolumny chwytów zamieniają się na nawiasy.

## GT do ewaluacji akordomatu

Ręcznie sprawdzone piosenki leżą w `tool/akordomat/gt_syllables/<id>.chordpro`. Do `all_songs` trafią jako piosenki z formatem `syl`, gdy apka zacznie je obsługiwać.

---

## Dodatek: inne formaty

| format / apka                                   | jak zapisuje                                                 | czego brakuje                                          |
|-------------------------------------------------|--------------------------------------------------------------|--------------------------------------------------------|
| ChordPro (OnSong, SongbookPro, Planning Center) | `[C]` przed sylabą, `chari[D]ot`                             | zapisu pauzy i przedłużenia                            |
| OpenLyrics 0.9 (OpenLP)                         | `<chord>` w tekście; pusty znacznik po tekście oznacza pauzę | czytelności (XML)                                      |
| Wywrota                                         | znacznik przed sylabą w HTML; pauza to spacje                | precyzji: chwyty bywają w środku sylaby (`t[d]ęsknię`) |
| Ultimate Guitar i większość stron               | linia chwytów nad tekstem, wyrównana spacjami                | precyzji, bo zależy od czcionki                        |
| MusicXML                                        | sylaby przy nutach (`<syllabic>`)                            | czytelności (zapis nutowy)                             |

Nasz zapis to ChordPro uzupełniony o pauzę (spacje wokół nawiasu, pomysł z OpenLyrics) i przedłużenie (`_`, jak linia przedłużenia sylaby w nutach).

Źródła: [ChordPro](https://www.chordpro.org/chordpro/chordpro-introduction/), [OpenLyrics](https://docs.openlyrics.org/en/latest/dataformat.html), [OnSong](https://www.onsongapp.com/docs/chords-over-lyrics), [MusicXML syllabic](https://www.w3.org/2021/06/musicxml40/musicxml-reference/elements/syllabic).

## Dodatek: dlaczego tak

- **Pole `format` z wersją zamiast dodatkowego pola obok `text` i `chords`.** `syl` zawiera wszystko, co mają `text` i `chords`, więc trzymanie obu prowadziłoby do rozjazdów, a jawna wersja pozwala bezpiecznie zmieniać zasady.
- **Nawiasy w tekście zamiast liczbowych pozycji.** Pozycje typu `"0 9 17 28"` są równie dokładne, ale człowiek nie przeczyta ich ani nie poprawi ręcznie.
- **Brak sylabizatora w danych.** Podział na sylaby bywa sporny, a miejsce nawiasu jest jednoznaczne.
