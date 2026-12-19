/// Podobieństwo piosenek: jeden moduł dla piosenkomatu, edytora na stronie
/// i apki — inaczej każde z nich ma własną definicję „ta sama piosenka”
/// i ta sama para wychodzi duplikatem w jednym miejscu, a nie w drugim.
/// To jedyny import; środek (`src/`) jest szczegółem implementacji.
///
/// Jak to działa:
/// 1. [SongSimilarityProfile] — odcisk piosenki z nagłówka i treści:
///    znormalizowane wersy (trigramy znaków), słowa, pary akordów niezależne
///    od tonacji, metrum, tytuły, film YouTube, metadane.
/// 2. [compare] — dowody ([Similarity]) między dwiema piosenkami. Główny to
///    [SharedLines]: które wersy jednej mają odpowiednik w drugiej, w obie
///    strony. Literówki, kolejność zwrotek, powtórzenia refrenu i sklejone
///    wersy go nie ruszają; dopisane i ucięte zwrotki widać po asymetrii.
/// 3. [levelOf] — wniosek ([MatchLevel]) jako jedna tabela reguł nad
///    dowodami. Tekst rozstrzyga, tytuł tylko opisuje: ta sama treść pod
///    innym tytułem to ta sama piosenka, a ten sam tytuł nad inną treścią —
///    nie.
/// 4. [SimilarityIndex] — tanio wybiera kandydatów, dokładnie porównuje tylko ich.
///    Trzyma piosenki dowolnego typu, każdą z odciskiem policzonym przez
///    budującego ([SimilarityEntry]).
library;

export 'src/evidence.dart'
    show
        Similarity,
        SameId,
        SameTitle,
        SameText,
        SharedLines,
        SameChords,
        ChordsMatch,
        MeterMatch,
        SameRecording,
        LayoutDiff,
        MetadataDiff,
        MetadataField,
        SimilarityList,
        compare,
        similaritiesText;
export 'src/similarity_index.dart'
    show SimilarityIndex, SimilarityEntry, SongMatch, MatchSource, compareSongMatches, SongIdIndex, SongIdLookup, IdLookup, IdHit;
export 'src/level.dart' show MatchLevel, levelOf, similarityScore, similaritiesToShow, sameChordsUpToOrder;
export 'src/normalize.dart' show textWords, pct;
export 'src/profile.dart' show SongSimilarityProfile;
