/// Szkice ([SongDraft]) w indeksie podobnych — tak, jak trzymają je warsztat
/// na stronie i paczka zgłoszeń w piosenkomacie.
library;

import 'package:harcapp_core/song_book/similarity/similarity.dart';
import 'package:harcapp_core/song_book/song_editor/song_draft.dart';

SongSimilarityProfile profileOf(SongDraft song) => SongSimilarityProfile.of(song.asEntered());

SimilarityEntry<SongDraft> entryOf(SongDraft song) => (song: song, profile: profileOf(song));

SimilarityIndex<SongDraft> draftIndex(Iterable<SongDraft> songs) => SimilarityIndex([for (final s in songs) entryOf(s)]);
