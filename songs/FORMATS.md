# Formaty piosenek

Każdy plik piosenki w `official/` i `hidden/` ma pole `format`. Mówi ono, jak czytać tekst i chwyty w `refren` i `parts`:

```yaml
format:
  name: column
  version: 1
```

Cała piosenka jest w jednym formacie. Plik YAML bez pola `format` albo z pustym polem to błąd. To samo pole jest w YAML-ach w pliku `.hrcpsng`.

Apka, która nie zna formatu albo jego wersji, nie pokazuje piosenki. To lepsze niż pokazanie jej źle. Zmiana zasad formatu to nowa wersja i nowa sekcja niżej.

**Zapis sprzed formatów:** JSON piosenek własnych, synchronizacja, kody QR i stary JSON-owy `.hrcpsng` nie mają pola `format`. Brak pola znaczy tam `column`, bo starsze apki innego formatu nie znają. Piosenkę `inline` wysyła się tam zamienioną na `column`.

---

## `column`

Tekst i chwyty w dwóch osobnych polach, linia w linię. Chwyty przypisane są do całego wersu, a nie do sylaby, więc w apce stoją w kolumnie obok tekstu.

```yaml
parts:
  - text: |-
      Wpatrzony w białe snopy światła
      Późną nocą pod prąd
    chords: |-
      B F
      a
    shift: false
```

### Wersja 1 (2026-12-18)

Pierwsza nazwana wersja. To format, w którym śpiewnik był zapisany od zawsze.

- **`text`:** wersy oddzielone nową linią.
- **`chords`:** tyle samo linii co `text`. W linii są chwyty grane przy tym wersie, oddzielone spacją, w kolejności grania.
- **`shift`:** czy część jest wcięta. Refren jest wcięty zawsze.
- **`refren: n`:** wpis w `parts`, który mówi, ile razy w tym miejscu śpiewa się refren z pola `refren`.

Zasady pisania (wielkie litery, długość wersów, układ chwytów) są w `assets/songs/HOW_TO_ADD.md`.

---

## `inline`

Chwyty w nawiasach kwadratowych w samym tekście, w miejscu, w którym wchodzą. Nie ma pola `chords`. Tekst i chwyty w kolumnie apka wylicza sama, więc nic nie jest zapisane dwa razy.

```yaml
format:
  name: inline
  version: 1
parts:
  - text: |-
      Wpatrzony w [B]białe snopy światła [F]
      Bo jeśli [d]to ostatni [B]re[F]_js [a d]
    shift: false
```

### Wersja 1 (2026-12-18)

Pierwsza wersja. Na start w tym formacie jest tylko Pastempomat.

**1. Chwyt wchodzi na znaku, który stoi zaraz za nawiasem.** Pozostałe zasady mówią tylko, co może stać za nawiasem.

| zapis        | znaczenie   |
|--------------|-------------|
| `[B]Proszę`  | B na „Pro”  |
| `o[B]statni` | B na „stat” |

**2. Za nawiasem `_`: chwyt wchodzi w środku przeciąganej głoski**, czyli tej przed nawiasem. `_` pisze się tylko wtedy, gdy w trakcie przedłużenia zmienia się chwyt.

| zapis         | znaczenie                                              |
|---------------|--------------------------------------------------------|
| `[B]re[F]_js` | „e” zaczyna się na B, w jego trakcie wchodzi F         |
| `źle[a]_`     | a wchodzi w środku przeciąganego końcowego „e”         |

**3. Nawias ze spacją przed i po to pauza, kiedy nikt nie śpiewa.** Początek i koniec linii liczą się jak spacja.

| zapis               | znaczenie                                         |
|---------------------|---------------------------------------------------|
| `rejs [a d]`        | po „rejs” gitara gra a, potem d                   |
| `mieście [C2] - co` | pauza w środku linii                              |
| `[G C2 G C2]`       | linia bez tekstu, np. wstęp albo przejście        |

**4. Pauza między dwiema liniami idzie na koniec wcześniejszej linii.** Chwyt przed tekstem (`[a] Czego…`) stoi tylko na początku części. To zasada pisania: odczyt jej nie sprawdza.

Pauza zabiera jedną spację obok siebie: tę za sobą, a na końcu linii tę przed sobą. Spacja na końcu linii za pauzą znika.

**5. Chwyty z jednego miejsca idą do jednego nawiasu**, oddzielone spacjami, w kolejności grania: `[B]re[F C]_js`, `rejs [a d]`.

**Błędy zapisu**, które odrzuca odczyt:
- `źle[a]`: nawias przyklejony do końca słowa. Trzeba napisać `źle[a]_` (zmiana w trakcie „e”) albo `źle [a]` (zmiana po zamilknięciu).
- `[G][C2]`: dwa nawiasy obok siebie. Trzeba napisać `[G C2]`.
- `[F]_[C]_`: dwa nawiasy na jednym przedłużeniu. Trzeba napisać `[F C]_`.
- `[a] [b]`: dwie pauzy w jednym miejscu. Trzeba napisać `[a b]`.
- Nawias pusty, bez `]`, w nawiasie, a także `_` nie zaraz za nawiasem.
- Pole `chords` w części.

**`shift` i `refren: n`** działają tak samo jak w `column`.

**Nazwy chwytów** są takie jak w `column`: polska notacja (`a` moll, `B` to B♭). Transpozycja przesuwa każdy chwyt na swoim miejscu.

**Format `column` z `inline`:** tekst to linie bez nawiasów i bez `_`. Chwyty linii to chwyty z jej nawiasów po kolei, razem z pauzą na końcu linii.

**Tak to wyświetla apka:** chwyt stoi nad sylabą, na której wchodzi, a pauza to mała nutka pod chwytem. Można też przełączyć widok na chwyty w kolumnie.

```
         d          B F   a d
Bo jeśli to ostatni re_js ♪ ♪
```
