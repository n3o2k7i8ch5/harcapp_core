// Bez Fluttera: z tego liczy treść piosenki także generator śpiewnika.

import 'dart:math';

import 'song_format.dart';
import 'song_map_keys.dart';
import 'syl.dart';

export 'song_format.dart';
export 'syl.dart';

/// Część piosenki tak, jak ją zapisano ([SongKeys.PARAM_PARTS]): zwrotka
/// ([SongStanza]) albo powtórzenie refrenu ([SongRefrenRepeat]).
sealed class SongBodyPart{}

/// Strofa — zwrotka albo refren — tak, jak ją zapisano: tekst, chwyty i czy
/// przesunięta. Wcięcie i dopełnienie liniami dokłada dopiero [songPartsOf].
///
/// W formacie `syl` ([SongFormat.syl]) strofę niesie [syl], a [text]
/// i [chords] są z niego wyliczone ([SylText.text], [SylText.chords]) — tak
/// czytają ją wszyscy, którzy znają tylko stary format.
final class SongStanza implements SongBodyPart{

  final String text;
  final String chords;
  final bool shift;
  /// Zapis `syl`; `null` — stary format.
  final SylText? syl;

  const SongStanza(this.text, this.chords, {this.shift = false}): syl = null;

  SongStanza.syl(SylText this.syl, {this.shift = false}):
    text = syl.text,
    chords = syl.chords;

  /// Ta strofa w starym formacie: [text] i [chords] bez [syl].
  SongStanza get inLines => syl == null? this: SongStanza(text, chords, shift: shift);

  @override
  bool operator ==(Object other) =>
      other is SongStanza && other.text == text && other.chords == chords && other.shift == shift && other.syl == syl;

  @override
  int get hashCode => Object.hash(text, chords, shift, syl);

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

  /// Format strof: w [SongFormat.syl] każda strofa ma [SongStanza.syl],
  /// w [SongFormat.lines] — żadna ([SongBody.fromSongMap] tego pilnuje).
  final SongFormat format;
  /// `null` — piosenka bez refrenu. Refren jest zawsze wcięty (`shift == true`); jego
  /// [SongStanza.shift] jest tylko przenoszony przy zapisie.
  final SongStanza? refren;
  final List<SongBodyPart> parts;

  const SongBody({this.format = SongFormat.lines, this.refren, this.parts = const []});

  static const SongBody empty = SongBody();

  /// Z mapy piosenki (jak w `.hrcpsng`). Format z pola `format`
  /// ([SongFormat.fromMap]). Część bez tekstu albo chwytów (w `syl` — bez
  /// `syl`), z kluczami drugiego formatu albo ze złym zapisem `syl` — błąd.
  factory SongBody.fromSongMap(Map songMap){
    final SongFormat format = SongFormat.fromMap(songMap[SongKeys.PARAM_FORMAT]);
    return SongBody(
      format: format,
      refren: switch(songMap[SongKeys.PARAM_REFREN]){
        null => null,
        final Map refren => _stanzaOf(refren, format),
        final other => throw FormatException('refren to nie mapa: $other'),
      },
      parts: [
        for(final Map part in (songMap[SongKeys.PARAM_PARTS]??const []) as List)
          if(part.containsKey(SongKeys.PARAM_PART_REFREN))
            SongRefrenRepeat(part[SongKeys.PARAM_PART_REFREN] as int)
          else
            _stanzaOf(part, format),
      ],
    );
  }

  static SongStanza _stanzaOf(Map map, SongFormat format){
    final bool shift = map[SongKeys.PARAM_PART_SHIFT] == true;
    switch(format){
      case SongFormat.lines:
        if(map.containsKey(SongKeys.PARAM_PART_SYL))
          throw const FormatException('SongBody.fromSongMap: część z „${SongKeys.PARAM_PART_SYL}” w piosence bez formatu syl');
        return SongStanza(
          map[SongKeys.PARAM_PART_TEXT] as String,
          map[SongKeys.PARAM_PART_CHORDS] as String,
          shift: shift,
        );
      case SongFormat.syl:
        if(map.containsKey(SongKeys.PARAM_PART_TEXT) || map.containsKey(SongKeys.PARAM_PART_CHORDS))
          throw const FormatException('SongBody.fromSongMap: część z „${SongKeys.PARAM_PART_TEXT}” albo „${SongKeys.PARAM_PART_CHORDS}” w piosence w formacie syl');
        return switch(map[SongKeys.PARAM_PART_SYL]){
          final String syl => SongStanza.syl(SylText.parse(syl), shift: shift),
          final other => throw FormatException('SongBody.fromSongMap: część bez „${SongKeys.PARAM_PART_SYL}” w piosence w formacie syl: $other'),
        };
    }
  }

  /// Ten sam tekst w starym formacie ([SongFormat.lines]): strofy `syl`
  /// zamienione na tekst i chwyty przy linijkach. Dla tych, którzy znają
  /// tylko stary format (starsze apki, edytor, piosenki własne).
  SongBody get inLines => format == SongFormat.lines? this: SongBody(
    refren: refren?.inLines,
    parts: [
      for(final part in parts)
        switch(part){
          SongStanza() => part.inLines,
          SongRefrenRepeat() => part,
        },
    ],
  );

  @override
  bool operator ==(Object other) =>
      other is SongBody && other.format == format && other.refren == refren && _listEquals(other.parts, parts);

  @override
  int get hashCode => Object.hash(format, refren, Object.hashAll(parts));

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

/// Część piosenki w formacie `syl` do pokazania: linie, czy wcięta (refren
/// zawsze) i czy to refren.
typedef SylSongPart = ({SylText syl, bool shifted, bool isRefren});

/// Części piosenki w formacie `syl` w kolejności śpiewania — te same, co
/// [songPartsOf], ale z liniami `syl`. Piosenka w starym formacie — `null`.
List<SylSongPart>? sylPartsOf(SongBody body){
  if(body.format != SongFormat.syl) return null;
  return [
    for(final SongBodyPart part in body.parts)
      ...switch(part){
        SongRefrenRepeat(:final times) => [
          for(int i=0; i<times; i++)
            (syl: _sylOf(body.refren), shifted: true, isRefren: true),
        ],
        SongStanza(:final shift) => [
          (syl: _sylOf(part), shifted: shift, isRefren: false),
        ],
      },
  ];
}

SylText _sylOf(SongStanza? stanza) => switch(stanza){
  SongStanza(:final syl?) => syl,
  null => throw const FormatException('sylPartsOf: powtórzenie refrenu bez refrenu'),
  _ => throw const FormatException('sylPartsOf: strofa bez syl w piosence w formacie syl'),
};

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

  /// Części w formacie `syl` ([sylPartsOf]); `null` w starym formacie.
  late final List<SylSongPart>? sylParts = sylPartsOf(body);

  /// Chwyty bez samych odstępów i pustych linii. Z tego generator zapisuje
  /// „czy ma chwyty” w bazie śpiewnika (`SongIndex.hasChords`).
  late final bool hasChords = chords.trim().isNotEmpty;

}
