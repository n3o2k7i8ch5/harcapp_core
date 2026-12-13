# akordomat — eksperymenty

Co próbowałem, gdzie to jest w kodzie, ile dało i — dla odrzuconych — dlaczego nie zadziałało.
Stan na 2026-12-13.

## Jak mierzę

- **Próbka**: 36 piosenek z `all_songs.hrcpsng` z `yt_video_id`, dobrze dopasowanym tekstem i chwytami
  (`experiments/eval_ids.json`, losowanie w `akordomat/evaluate.py`).
- **Porównanie**: na triadach (dur/moll), przy najlepszej transpozycji piosenki (śpiewnik bywa w innej tonacji
  niż nagranie). `first` — pierwszy chwyt wersu, `seq` — podobieństwo sekwencji chwytów wersu (1 − odległość
  edycyjna), `exact` — cały wers identyczny.
- **Szum**: 36 piosenek to mało — różnice poniżej ~1–2 pkt traktuję jako brak efektu.
- **Sufit**: śpiewnik ≠ nagranie. W kilku piosenkach śpiewnik ma inną wersję (inne akordy, uproszczenia),
  więc 100% jest nieosiągalne.
- **Uruchamianie**: `experiments/ablations.py` (warianty jako przełączniki `Params`), `experiments/diagnose.py`
  (rozkład błędów), `experiments/compare_song.py` (jedna piosenka wers po wersie).

Odrzucone pomysły zostały w kodzie jako przełączniki domyślnie wyłączone, żeby dało się je odtworzyć.

## Wynik na piosenkach testowych (nieużytych do strojenia)

`experiments/holdout.py`: 30 nowych piosenek (inne losowanie, bez piosenek ze strojenia), 28 z dopasowanym tekstem.

| | first | seq | exact |
|---|---|---|---|
| pierwsza wersja | 0,509 | 0,569 | 0,293 |
| obecna | 0,564 | 0,603 | 0,344 |
| obecna + haiku | 0,573 | 0,606 | 0,348 |

- Poprawa względem pierwszej wersji się utrzymuje (+5 pkt), ale poziom jest niższy niż na próbce strojenia
  (tam 0,714/0,674/0,409) — to przeuczenie ~11 strojonych parametrów na 36 piosenkach i zwykła zmienność próbek.
- Zysk LLM (+3–4 pkt na 12 piosenkach, na których poprawiałem prompt) na nowych piosenkach prawie znika (+0,5–1 pkt),
  dlatego `--llm` jest teraz opcją, a nie domyślnym krokiem.
- Śpiewnik w tonacji nagrania: 50% piosenek testowych (75% na próbce strojenia).

## Rozkład błędów (diagnoza, która ustawiła kierunek)

`experiments/diagnose.py`, wersja przed MMS i uśrednianiem powtórzeń. Dla każdego chwytu ze śpiewnika:

| | udział |
|---|---|
| jest w wyniku dla wersu | 73% |
| model go „słyszy” przy wersie, ale trafił do innego wersu (czas/granice) | 11% |
| słyszany tylko krótko (< 0,6 s, odcinany) | 3% |
| model w ogóle go nie widzi w okolicy wersu | 13% |

Te 13% to głównie: sąsiedni akord progresji (kwarta/kwinta, często przesunięta granica) 28%, „inne” 27%,
pomylenie dur↔równoległa moll (C↔a) 16%, brak akordu (N) 10%, C↔e 10%, ta sama podstawa inna tercja 9%.
Kilka piosenek (np. *Rastaman*, *Mała dziewczynka z AK*) ma ponad połowę takich braków — to raczej inna wersja
w śpiewniku niż błąd modelu.

Wniosek: ~⅓ błędów to czas/granice wersów, ~⅓ typowe pomyłki modelu (akordy dzielące dwa dźwięki), reszta —
różnice wersji.

## Zostawione (domyślnie włączone)

| pomysł | gdzie | wynik (first / seq / exact) |
|---|---|---|
| Okno wersu z przesunięciem na przedtakt, odcinanie krótkich wtrąceń, akord „trzymany” z poprzedniego wersu | `pipeline.chords_in_window`, `Params.shift/min_dur/head_skip/post` | strojenie: seq 0,56 → 0,61 (32 piosenki) |
| Wymuszone dopasowanie (stable-ts `align`) wersów, których Whisper nie usłyszał (np. pierwsza zwrotka po intro) | `lyrics.fill_gaps` | naprawia piosenki z „halucynacją” Whispera na początku |
| Dekodowanie po półbeatach (Beat This!) | `chords.decode_beats`, `beats.py` | 0,625/0,630/0,343 → 0,656/0,632/0,345 (marginalnie, ale stabilniej) |
| Lekki prior tonacji (akordy typowe dla tonacji) | `chords.key_prior`, `Params.key_weight` | neutralny (±0,5 pkt), zostawiony |
| Średnia dwóch modeli ChordMini (BTC + 2E1D) | `chordrec`, `Params.models` | lepsza niż każdy osobno (patrz niżej) |
| **MMS forced alignment** (wav2vec2, znakowo) na wokalu | `lyrics.mms_refine`, `Params.mms` | sam: 0,656/0,641/0,374 |
| **Uśrednianie powtórzeń**: ten sam wers kolejnych zwrotek/refrenów → średnia prawdopodobieństw na wspólnej osi czasu wersu, jedno dekodowanie | `pipeline.repeat_average`, `Params.rep_avg` | samo: 0,670/0,639/0,352 |
| MMS + uśrednianie razem | — | **0,693 / 0,670 / 0,408** (oba potrzebują siebie nawzajem: uśrednianie wymaga dokładnych okien) |
| Głosowanie spójności zwrotek, kompresja powtarzanego cyklu w wersie | `pipeline.make_consistent`, `compress_cycles` | część bazowego strojenia |
| **Wokal z Mel-Band RoFormera** (`audio-separator`, SDR wokalu 12,6 vs ~9 Demucs) dla Whisper/MMS; osobne środowisko `.venv-sep` (wymaga numpy 2) | `audio._separate_roformer`, `Params.separator` | 0,693/0,670/0,408 → **0,714/0,674/0,409**; dopasowanie tekstu 83% → 86% słów |
| LLM (haiku, `claude -p`) z promptem v2 — **opcja `--llm`** | `llm.py` | 12 piosenek (te, na których poprawiany był prompt): 0,67/0,73/0,49 → 0,72/0,75/0,53; na piosenkach testowych tylko +0,5–1 pkt |

## Odrzucone

| pomysł | gdzie | wynik vs baza | dlaczego nie zadziałało |
|---|---|---|---|
| **TTA przez transpozycję** (przesunięcie CQT o ±1–2 półtony, odwrócenie etykiet, średnia) | `chordrec.shift_features/unshift_probs`, `Params.tta` | ±1: 0,616/0,600/0,313; ±2: 0,597/0,580/0,306 (baza 0,656/0,632/0,345) | Modele normalizują wejście statystykami per pasmo częstotliwości, więc przesunięte widmo jest dla nich „inną” dystrybucją, nie tym samym utworem w innej tonacji. Prawdziwe TTA wymagałoby resamplingu audio (×3–5 czasu), a zysk w literaturze dla akordów nie jest udokumentowany. |
| **Akordy z podkładu** (Demucs `no_vocals`) zamiast / obok miksu | `Params.chord_source='accomp'/'mix+accomp'` | accomp: nie wygrał w strojeniu; mix+accomp: 0,638/0,614/0,338 | Modele były trenowane na pełnych miksach; podkład po separacji ma artefakty i brak głosu, który niesie część informacji o harmonii (melodia na dźwiękach akordu). |
| **Korekta strojenia** (librosa `estimate_tuning` → CQT) | `chordrec.estimate_tuning`, `Params.tuning` | 0,628/0,623/0,346 | Nagrania są odstrojone najwyżej o ~16 centów, a CQT ma 2 pasma na półton — taka odchyłka nie przenosi energii do sąsiedniego pasma. Nie było czego naprawiać. |
| **Jeden model** zamiast średniej | `Params.models` | BTC: 0,644/0,633/0,338; 2E1D: 0,628/0,615/0,318 | Średnia jest lepsza lub równa; zostaje. |
| **Bigramowy „model językowy” akordów ze śpiewnika** (przejścia względem tonacji, uczone bez piosenek testowych) jako macierz przejść Viterbiego | `chordlm.py`, `Params.lm_weight` | 0,699/0,669/0,412 vs 0,693/0,670/0,408 | Efekt w granicach szumu — zgodnie z literaturą (Korzeniowski 2017/2018: priory sekwencji dają mało). Model akustyczny już „zna” typowe przejścia, a błędy są w miejscach, gdzie dźwięk jest niejednoznaczny, nie gdzie przejście jest nietypowe. |
| **Bas jako dowód na podstawę akordu** (Demucs 4-stem, chroma basu → premia dla akordów o tej podstawie) | `harmony.bass_root_evidence`, `Params.bass_weight` | 0,6: 0,696/0,667/0,400; 1,0: 0,692/0,660/0,391 | Bas zgadza się z podstawą rozpoznanego akordu w 75% segmentów — model już go „słyszy” w miksie (dolne pasma CQT), więc dodatkowy dowód dubluje informację. Głośny bas jest tylko w 38% klatek (dużo nagrań to gitara + głos), a w muzyce ludowej bas naprzemiennie gra podstawę i kwintę, co miesza przy C↔a / C↔e. |
| **Analiza przez syntezę**: dla każdego akordu syntetyczne szarpnięcie gitary (Karplus–Strong, typowy układ chwytu), korelacja widma z podkładem klatka po klatce | `harmony.synth_evidence`, `Params.synth_weight/synth_margin` | w=1: 0,667/0,661/0,394; w=3: 0,669/0,650/0,392; tylko przy niepewności modelu: 0,666/0,652/0,378 | Dopasowanie szablonów samo w sobie jest dużo słabsze od sieci (zgodność z modelem 46% klatek, ta sama podstawa 71%): prawdziwe brzmienie (inne układy chwytów, rytm bicia, przesłuchy głosu, reverb) daleko odbiega od syntezy. Tam, gdzie sieć się waha (C↔a), synteza myli się równie często — oba akordy dzielą dwa dźwięki i ich widma są do siebie podobne. |
| **Viterbi tylko po beatach** bez podziału (subdiv=1) | `Params.subdiv` | gorzej o 1–3 pkt | Akordy zmieniają się też na półtaktach / w szybkich przejściach; półbeaty są złotym środkiem. |
| **LLM sonnet / prompt v1** | `llm.py` | prompt v1: haiku seq 0,70 → 0,68, sonnet → 0,64 | Prompt v1 pokazywał oś czasu od 1 s przed wersem, więc model dopisywał akord trzymany z poprzedniego wersu. Po zmianie promptu (okno wersu, „~” = akord trzymany, „zmieniaj propozycję tylko przy wyraźnych dowodach”) haiku pomaga; sonnet z v2 nie testowany — haiku jest tańszy i wystarcza. |
| `carry_max`, `min_frac`, `head_skip=0` | `Params` | bez zysku w strojeniu | Pokryte przez `shift` + `min_dur`. |
| **Podkład z RoFormera** jako wejście do akordów | `Params.separator='roformer'` + `chord_source='accomp'` | 0,686/0,662/0,406 vs 0,714/0,674/0,409 (RoFormer tylko dla wokalu) | Jak przy Demucsie: modele akordów są trenowane na miksach, czystszy podkład nie pomaga. RoFormer został tylko do wokalu. |

## Nie próbowane / otwarte

- **Tryb „mam chwyty z sieci”**: znane chwyty + nagranie → tonacja względem nagrania, rozmieszczenie przy
  sylabach, flagi niezgodności. Według researchu największy możliwy zysk (omija błędy rozpoznania); por. ChordSync
  (arXiv 2408.00674).
- **Douczenie modelu akordów na śpiewniku** (~2300 piosenek z nagraniem; czasy wersów z MMS + chwyty → słabe
  etykiety klatek). Najmocniejsza dźwignia długoterminowo; ~25 h przetwarzania + trening.
- **ACR_seq2seq** (ICASSP 2026, lepszy na septymach) — brak wag, tylko z treningiem.
- **MuScriptor** (2026, transkrypcja wieloinstrumentowa do nut, wagi CC BY-NC) — nuty gitary/basu jako dowód.
- **All-In-One** (struktura utworu, `all-in-one-mps`) — tylko jeśli uśrednianie powtórzeń po tekście okaże się za
  słabe (np. dla instrumentalnych fragmentów).
- Audio-LLM-y do akordów: według PitchBench 2026 / Carone 2025 dużo słabsze od dedykowanych modeli — pomijam.
