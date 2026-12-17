// Bez Fluttera: z tego liczy treść piosenki także generator śpiewnika.

import 'dart:math';

import 'song_map_keys.dart';

/// Część piosenki tak, jak ją zapisano ([SongKeys.PARAM_PARTS]): zwrotka
/// ([SongStanza]) albo powtórzenie refrenu ([SongRefrenRepeat]).
sealed class SongBodyPart{}

/// Strofa — zwrotka albo refren — tak, jak ją zapisano: tekst, chwyty i czy
/// przesunięta. Wcięcie i dopełnienie liniami dokłada dopiero [songPartsOf].
final class SongStanza implements SongBodyPart{

  final String text;
  final String chords;
  final bool shift;

  const SongStanza(this.text, this.chords, {this.shift = false});

  @override
  bool operator ==(Object other) =>
      other is SongStanza && other.text == text && other.chords == chords && other.shift == shift;

  @override
  int get hashCode => Object.hash(text, chords, shift);

}

/// Refren śpiewany w tym miejscu [times] razy.
final class SongRefrenRepeat implements SongBodyPart{

  final int times;

  const SongRefrenRepeat(this.times);

  @override
  bool operator ==(Object other) => other is SongRefrenRepeat && other.times == times;

  @override
  int get hashCode => times.hashCode;

}

/// Tekst piosenki tak, jak go zapisano: refren raz, części po kolei. Z tego
/// [SongText] liczy części do śpiewania, a `Song.toMap` — zapis piosenki, więc
/// edytor i udostępnianie dostają piosenkę w tej postaci, w jakiej ją wpisano.
final class SongBody{

  /// `null` — piosenka bez refrenu. Refren jest zawsze wcięty (`shift == true`); jego
  /// [SongStanza.shift] jest tylko przenoszony przy zapisie.
  final SongStanza? refren;
  final List<SongBodyPart> parts;

  const SongBody({this.refren, this.parts = const []});

  static const SongBody empty = SongBody();

  /// Z mapy piosenki (jak w `.hrcpsng`). Część bez tekstu albo chwytów — błąd.
  factory SongBody.fromSongMap(Map songMap) => SongBody(
    refren: switch(songMap[SongKeys.PARAM_REFREN]){
      null => null,
      final Map refren => _stanzaOf(refren),
      final other => throw FormatException('refren to nie mapa: $other'),
    },
    parts: [
      for(final Map part in (songMap[SongKeys.PARAM_PARTS]??const []) as List)
        if(part.containsKey(SongKeys.PARAM_PART_REFREN))
          SongRefrenRepeat(part[SongKeys.PARAM_PART_REFREN] as int)
        else
          _stanzaOf(part),
    ],
  );

  static SongStanza _stanzaOf(Map map) => SongStanza(
    map[SongKeys.PARAM_PART_TEXT] as String,
    map[SongKeys.PARAM_PART_CHORDS] as String,
    shift: map[SongKeys.PARAM_PART_SHIFT] == true,
  );

  @override
  bool operator ==(Object other) =>
      other is SongBody && other.refren == refren && _listEquals(other.parts, parts);

  @override
  int get hashCode => Object.hash(refren, Object.hashAll(parts));

}

bool _listEquals(List a, List b){
  if(a.length != b.length) return false;
  for(int i=0; i<a.length; i++)
    if(a[i] != b[i]) return false;
  return true;
}

/// Część piosenki `(tekst, chwyty, czy refren)`, tekst i chwyty dopełnione
/// pustymi liniami do tej samej liczby linii — chwyty stoją linia w linię
/// z tekstem.
(String, String, bool) paddedSongPart(String text, String chords, bool isRefren){
  final int textLines = '\n'.allMatches(text).length;
  final int chordsLines = '\n'.allMatches(chords).length;
  return (
    text + '\n'*max(0, chordsLines - textLines),
    chords + '\n'*max(0, textLines - chordsLines),
    isRefren,
  );
}

/// Tekst z wcięciem [kSongTabChar] na początku każdej linii.
String _tabbed(String text) => kSongTabChar + text.replaceAll('\n', '\n$kSongTabChar');

/// Części piosenki w kolejności śpiewania ([paddedSongPart]). Refren wcięty
/// i wstawiony tyle razy, ile razy go śpiewa się w danym miejscu; odwołanie
/// do refrenu, którego nie ma — [FormatException].
List<(String, String, bool)> songPartsOf(SongBody body) => [
  for(final SongBodyPart part in body.parts)
    ...switch(part){
      SongRefrenRepeat(:final times) => switch(body.refren){
        final refren? => [
          for(int i=0; i<times; i++)
            paddedSongPart(_tabbed(refren.text), refren.chords, true),
        ],
        null => throw const FormatException('powtórzenie refrenu bez refrenu'),
      },
      SongStanza(:final text, :final chords, :final shift) => [
        paddedSongPart(shift? _tabbed(text): text, chords, false),
      ],
    },
];

/// Tekst piosenki: części i całość tak, jak pokazuje ją apka — części
/// rozdzielone pustą linią, chwyty linia w linię z tekstem (bez transpozycji).
/// Sam tekst, bez metadanych — pełna treść to `SongContent`.
class SongText{

  /// Tekst tak, jak go zapisano — z niego [parts].
  final SongBody body;
  /// Części w kolejności śpiewania ([songPartsOf]).
  final List<(String, String, bool)> parts;
  final String text;
  final String chords;

  SongText(SongBody body): this._(body, songPartsOf(body));

  SongText._(this.body, this.parts):
    text = parts.map((part) => part.$1).join('\n\n').replaceAll('\t', kSongTabChar),
    chords = parts.map((part) => part.$2).join('\n\n');

  /// Tekst z mapy piosenki (jak w `.hrcpsng`).
  SongText.fromSongMap(Map songMap): this(SongBody.fromSongMap(songMap));

  /// Chwyty bez samych odstępów i pustych linii. Z tego generator zapisuje
  /// „czy ma chwyty” w bazie śpiewnika (`SongIndex.hasChords`).
  late final bool hasChords = chords.trim().isNotEmpty;

}
