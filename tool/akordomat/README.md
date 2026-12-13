# akordomat

Chwyty do piosenki z jej nagrania na YouTube (albo z pliku audio), w układzie śpiewnika HarcApp:
jedna linia chwytów na wers, a dodatkowo chwyty przy konkretnych sylabach (ChordPro).

```bash
./akordomat "https://www.youtube.com/watch?v=jwVOG7y0HEM" --text tekst.txt
./akordomat jwVOG7y0HEM --song 'o!_a_droga_wiedzie_w_przod_i_w_przod'   # tekst z all_songs
./akordomat <link>                     # bez tekstu: tekst z transkrypcji
./akordomat <link> --text t.txt --inline --out wynik.hrcpsng   # + wynik.chordpro
./akordomat <link> --text t.txt --llm      # + dopracowanie przez Claude (claude CLI, haiku); zysk na nowych piosenkach ~1 pkt
```

Pierwsze uruchomienie stawia środowisko (`uv`, Python 3.12), klonuje ChordMini do `vendor/` i pobiera modele
(Whisper ~1,6 GB, Demucs, Beat This!). Jedna piosenka: ~1,5 min (+ ~1 min z `--llm`); powtórka z cache — sekundy.
Wymaga `ffmpeg` i `deno` (`brew install ffmpeg deno`) — deno jest potrzebne yt-dlp do części filmów.

**Tekst (`--text`)**: części oddzielone pustą linią; refren zaczyna się linią `Ref:`, samotne `Ref:` dalej
powtarza refren. Części o tej samej liczbie wersów są traktowane jak zwrotki o tej samej muzyce
(dostają ten sam układ chwytów).

**Tonacja (`--transpose`)**: `easy` (domyślnie) — tonacja nagrania, chyba że inna jest wyraźnie łatwiejsza
na gitarę (wtedy z informacją o kapodastrze, który daje tonację nagrania); `orig` — tonacja nagrania; liczba — przesunięcie w półtonach.

## Jak to działa

1. **Audio**: `yt-dlp` → WAV; Mel-Band RoFormer (`audio-separator`, osobne `.venv-sep`, bo wymaga numpy 2)
   oddziela wokal; bez niego — Demucs (`--separator htdemucs`).
2. **Akordy**: modele ChordMini (BTC + ChordNet 2E1D, Phan i in. 2026, arXiv:2602.19778; MIT) dają
   prawdopodobieństwa 170 akordów co ~93 ms; Viterbi po półbeatach (beaty z Beat This!, ISMIR 2024)
   wygładza je do dur/moll/zmniejszonych, z lekkim przyciąganiem do akordów typowych dla tonacji.
3. **Tekst**: Whisper large-v3-turbo (MLX) transkrybuje wokal ze znacznikami słów; znany tekst jest
   dopasowywany do transkrypcji (Needleman–Wunsch na słowach, tolerancyjny na powtórzenia i różnice wersji);
   wersy, których Whisper nie usłyszał, są dopasowywane wymuszenie (stable-ts `align`) w luce między sąsiadami;
   potem każdy wers jest precyzyjnie przeliczony wymuszonym wyrównaniem znakowym MMS (wav2vec2, torchaudio).
4. **Wersy**: chwyty z okna czasowego wersu (z przesunięciem na przedtakt, bez akordu trzymanego z poprzedniego
   wersu, bez krótkich wtrąceń). Wersy o tej samej muzyce (ten sam wers kolejnych zwrotek/refrenów) mają
   uśredniane prawdopodobieństwa akordów ze wszystkich wystąpień i są dekodowane raz.
5. **Sylaby**: zmiana akordu → sylaba śpiewana w tym momencie (prosta sylabizacja polska).
6. **LLM (opcjonalnie, `--llm`)**: Claude (haiku przez `claude -p`) dostaje oś czasu akordów przy każdym wersie i propozycję automatu,
   poprawia oczywiste błędy rozpoznania i ujednolica układ. Brak `claude` albo błąd → zostaje wynik automatu.

Cache (audio, separacja, transkrypcja, prawdopodobieństwa) w `cache/<id filmu>/`.

## Ewaluacja na `all_songs.hrcpsng`

```bash
cd tool/akordomat
PYTHONPATH=. .venv/bin/python -m akordomat.evaluate prepare --n 40   # losowa próbka piosenek z yt_video_id
PYTHONPATH=. .venv/bin/python -m akordomat.evaluate score -v
PYTHONPATH=. .venv/bin/python -m akordomat.evaluate tune             # strojenie parametrów
```

Śpiewnik często zapisuje piosenkę w innej tonacji niż nagranie, więc wynik liczony jest przy najlepszej
transpozycji (kolumna `t`; `t=+0` = śpiewnik w tonacji nagrania). Porównanie na triadach (dur/moll):
`first` — trafiony pierwszy chwyt wersu, `seq` — podobieństwo sekwencji chwytów wersu, `exact` — cały wers identyczny.

### Wyniki (2026-12-13)

Parametry były strojone na 36 piosenkach (`eval_sample.json`), więc liczby na nich są zawyżone. Uczciwy wynik
to próbka testowa: 28 innych piosenek, nieużytych do strojenia (`experiments/holdout.py`).

| | pierwszy chwyt wersu | podobieństwo wersu | cały wers bezbłędnie |
|---|---|---|---|
| pierwsza wersja — test | 51% | 57% | 29% |
| **obecna — test** | **56%** | **60%** | **34%** |
| obecna + haiku — test | 57% | 61% | 35% |
| obecna — próbka strojenia (zawyżone) | 71% | 67% | 41% |

Pełna lista pomysłów, wyników i powodów odrzucenia: [EXPERIMENTS.md](EXPERIMENTS.md); skrypty w `experiments/`.

Sprawdzone i odrzucone (bez zysku lub gorzej): TTA przez przesuwanie widma o ±1–2 półtony, łączenie miksu z podkładem,
korekta strojenia (nagrania odstrojone najwyżej ~16 centów), sam BTC lub sam ChordNet, bigramowy prior akordów
wyuczony ze śpiewnika (+0,4 pkt), Viterbi tylko po beatach. Sonnet w kroku LLM nie był lepszy od haiku.

Rozkład błędów (pierwsza wersja): z akordów śpiewnika 73% trafia do wersu, 13% model w ogóle nie widzi w okolicy wersu
(głównie pomyłki C↔a, C↔e, sąsiedni akord progresji; kilka piosenek ma w śpiewniku inną wersję niż nagranie),
11% widzi, ale przypisuje do złego wersu, 3% to za krótkie wtrącenia. Śpiewnik jest w tonacji nagrania w ~70–75% piosenek.
