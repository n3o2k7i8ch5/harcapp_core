/// Szkice ([SongRaw]) w indeksie podobnych — tak, jak trzymają je warsztat
/// na stronie i paczka zgłoszeń w piosenkomacie.
library;

import 'package:harcapp_core/song_book/similarity/similarity.dart';
import 'package:harcapp_core/song_book/song_editor/song_raw.dart';

SongSimilarityProfile profileOf(SongRaw song) => SongSimilarityProfile.ofParsed(song.parsed);

SimilarityEntry<SongRaw> entryOf(SongRaw song) => (song: song, profile: profileOf(song));

SimilarityIndex<SongRaw> draftIndex(Iterable<SongRaw> songs) => SimilarityIndex([for (final s in songs) entryOf(s)]);
