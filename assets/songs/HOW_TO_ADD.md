# Dodaj piosenkę — instrukcja dla Claude'a

Jedno polecenie „dodaj piosenki: …” znaczy cały poniższy przebieg. Odpowiedź dla użytkownika: po polsku, zwięźle.

1. **Czy już jest?** Szukaj w plikach `songs/official/*.yaml` i `songs/hidden/*.yaml` po tytule, `hid_titles`, pierwszym wersie i wykonawcy. Jest → nie dodawaj, napisz tylko id. Wątpliwy przypadek (inna wersja tekstu) → wymień go i zapytaj.
2. **Research w necie, nie z pamięci.** Tekst, chwyty, autor tekstu, kompozytor, wykonawca, rok, YouTube. Każdą daną potwierdź w ≥2 źródłach; źródło jedno albo sprzeczne → `null`/pusto i napisz to w odpowiedzi. Tekst bierz z transkrypcji, popraw literówki. Zgodę na używanie piosenek użytkownik ma.
3. **Zapis do `new_songs.hrcpsng` w korzeniu `harcapp_core`** (nie do śpiewnika). Plik istnieje → dopisz wpisy, nie nadpisuj; dopisz `index` kolejny. Wartość `index` wystarczy rosnąca.
4. **Odpowiedź:** co dodane, co niepotwierdzone, co pominięte jako duplikat. Źródła tylko, gdy pytam.
5. **Do śpiewnika — dopiero na prośbę użytkownika:** `dart run tool/published_songs.dart import new_songs.hrcpsng` w korzeniu `harcapp_core`. Piosenki trafiają jako pliki YAML do `songs/official/` (`oc!_…` do `songs/hidden/`), a plik bazy `published_songs.db` generuje się od nowa.

**Źródło śpiewnika to pliki `songs/official/*.yaml` i `songs/hidden/*.yaml`** (jeden plik na piosenkę, id w polu `id`, kolejność liczona z tytułu). Plik bazy `published_songs.db` (w git LFS) i `published_songs.version` są z nich generowane — nigdy nie edytuj ich ręcznie. Po ręcznej zmianie YAML-a: `dart run tool/published_songs.dart build`. Generator odrzuca piosenkę z polem, którego baza nie trzyma (np. `piosenkomat`, `based_on_song_id`, literówka w kluczu) — błąd wskazuje plik i pole.

## Format

Plik to JSON: `{"official": {<id>: {"song": {...}, "index": n}}, "conf": {}}`.

- **id:** `o!_tytul_bez_polskich_znakow@wykonawca` (małe litery, `_`).
- **title** — tytuł; **hid_titles** — inne, realnie używane nazwy utworu (np. pierwszy wers, gdy piosenkę tak nazywają: „Przetańczyć z Tobą…”). To **nie jest pole do domyślnego wypełniania**: zostaw puste, chyba że alternatywna nazwa jest naprawdę powszechna. Nie wpisuj: tytułów będących fragmentem (substringiem) głównego tytułu, ani fraz, które i tak występują w treści piosenki (wyszukiwarka znajdzie je po tekście).
- **origins** — pole zaraz po `hid_titles`, tylko gdy piosenka jest z bajki/filmu/serialu/musicalu albo jest przeróbką: `"origins": [{"type": "animation", "value": "Tarzan"}]`. Typy: `animation` („Z bajki”, ⇒ obowiązkowy tag `#ZBajek`), `film`, `series`, `musical`, `rewrite` („Przeróbka”, ⇒ tag `#Przeróbki`). Bez klucza, gdy puste. Dla piosenek z bajek: tytuł, autorzy i wykonawca dotyczą wersji polskiej (dubbing), o ile użytkownik nie poda inaczej; ustal polskiego tłumacza tekstu i polskiego wykonawcę.
- **text_authors**, **composers**, **performers** — listy imion i nazwisk.
- **release_date** — `"RRRR-01-01T00:00:00.000"` + `show_rel_date_month`/`_day` = `false`, gdy znany tylko rok; nieznany → `null`.
- **yt_video_id** — id oficjalnego nagrania. Brak oficjalnego → szukaj nieoficjalnego (upload fana, koncert, wykonanie innego wykonawcy), które naprawdę jest tą piosenką (sprawdź oEmbed: tytuł i autor kanału, najlepiej też odsłuch opisu/komentarzy), i wpisz je; w odpowiedzi zaznacz, że nieoficjalne. `null` tylko gdy nie znaleziono żadnego. **Wykonawca:** zawsze powiąż piosenkę z wykonawcą — `performers` to wykonawca nagrania z `yt_video_id` (także nieoficjalnego; ustal go z opisu wideo, albumu, Wikipedii). **Nazwy konta/kanału YouTube nigdy nie są wykonawcą — nigdzie** (ani w `performers`, ani w id, ani w notatkach jako ustalenie): ani kanał fana, ani wytwórnia, ani „Topic”. Wykonawca może tylko przypadkiem nazywać się tak jak kanał, a jego slug trafia do id po `@`. Wykonawcy nie da się ustalić albo to pieśń ludowa/kolęda/pieśń tradycyjna (bez przypisanego wykonawcy) → puste, id bez `@`.
- **add_pers** — `[{"email_ref": "daniel.iwanicki@zhp.net.pl", "user_key_ref": null}]` (osoba dodająca, o ile użytkownik nie poda innej).
- **tags** — z listy: `#Popularne #Żywe #Spokojne #Refleksyjne #OMiłości #PoezjaŚpiewana #Harcerskie #Turystyczne #Ballady #Historyczne #Patriotyczne #Religijne #Szanty #Angielski #DlaDzieci` (i inne istniejące w śpiewniku). Wybór własny — zaznacz to w odpowiedzi.
- **parts** — lista: `{"text": "...", "chords": "...", "shift": false}` albo `{"refren": 1}` (odwołanie do `refren`). Powtarzający się refren → pole `refren` obok `parts`, nie kopiowanie.
- **text** i **chords**: jedna linia chwytów na jeden wers (`\n`), chwyty w linii oddzielone spacją, **każdy wers musi mieć chwyty** — nie zostawiaj pustych linii chwytów. Gdy źródło nie podaje chwytu przy wersie (chwyt trwa dalej, wers jest powtórką poprzedniego), wpisz ostatni chwyt poprzedniego wersu; gdy pierwszy wers nie ma chwytu, wpisz pierwszy chwyt z następnego. Pusta linia chwytów jest dozwolona tylko dla pustej linii tekstu (odstęp między zwrotkami). Liczba linii obu pól musi być równa. Brak chwytów w źródłach → zgłoś użytkownikowi, nie zgaduj.
- **Zapis wersów (jak `correctPartText` w edytorze zwrotek):** każdy wers zaczyna się wielką literą; na końcu wersu nie ma spacji, kropki, przecinka, dwukropka ani średnika (`!` i `?` zostają); bez podwójnych spacji i spacji na początku wersu; bez pustych linii na końcu tekstu części. Stosuj to do `text` każdej części i refrenu.
- **Długość wersu:** krótkie, typowo 20–35 znaków (mediana w śpiewniku to 27, ponad 40 to wyjątek). Długi wers z źródła łam na przecinku lub granicy frazy, a nie zostawiaj dwóch zdań w jednej linii. Po złamaniu rozdziel też chwyty: każda część dostaje chwyty, które w źródle wypadały nad jej słowami.
- **Spójny układ chwytów:** kolejne zwrotki (i refreny) o tej samej muzyce mają mieć **identyczny układ chwytów** — tyle samo wersów i te same chwyty w tych samych wersach. Podział wersów dobierz tak, by to się udało, nawet kosztem bardzo krótkich linijek. Wyjątek tylko, gdy muzyka zwrotek naprawdę się różni.
- **Chwyty po polsku:** durowe wielką (`A`, `Dis`, `H`), molowe małą (`fis`, `h`), septymy `H7`, `h7`, `Fis7`, `cis7`, `A4`. Modulację zapisz kolejnymi częściami z nowymi chwytami.
- **shift** — `true` tylko gdy tak jest w podobnych piosenkach (por. w śpiewniku); domyślnie `false`.
- Zapisuj z `ensure_ascii=False`, jedna linia JSON.
