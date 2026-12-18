// Bez Fluttera: z tego liczy treść piosenki także generator śpiewnika.

import 'dart:math';

import 'song_format.dart';
import 'song_map_keys.dart';
import 'inline_chords.dart';

export 'song_format.dart';
export 'inline_chords.dart';

/// Część piosenki tak, jak ją zapisano ([SongKeys.PARAM_PARTS]): zwrotka
/// ([SongStanza]) albo powtórzenie refrenu ([SongRefrenRepeat]).
sealed class SongBodyPart{}

/// Strofa — zwrotka albo refren — tak, jak ją zapisano: tekst, chwyty i czy
/// przesunięta. Wcięcie i dopełnienie liniami dokłada dopiero [songPartsOf].
///
/// W formacie [SongFormat.inline] strofę niesie [inline], a [text]
/// i [chords] są z niego wyliczone ([InlineText.text], [InlineText.chords]) —
/// tak czytają ją wszyscy, którzy znają tylko format [SongFormat.column].
final class SongStanza implements SongBodyPart{

  final String text;
  final String chords;
  final bool shift;
  /// Tekst z chwytami przy sylabach; `null` — format [SongFormat.column].
  final InlineText? inline;

  const SongStanza(this.text, this.chords, {this.shift = false}): inline = null;

  SongStanza.inline(InlineText this.inline, {this.shift = false}):
    text = inline.text,
    chords = inline.chords;

  /// Ta strofa w formacie [SongFormat.column]: [text] i [chords] bez [inline].
  SongStanza get asColumn => inline == null? this: SongStanza(text, chords, shift: shift);

  @override
  bool operator ==(Object other) =>
      other is SongStanza && other.text == text && other.chords == chords && other.shift == shift && other.inline == inline;

  @override
  int get hashCode => Object.hash(text, chords, shift, inline);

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

  /// Format strof: w [SongFormat.inline] każda strofa ma [SongStanza.inline],
  /// w [SongFormat.column] — żadna.
  final SongFormat format;
  /// `null` — piosenka bez refrenu. Refren jest zawsze wcięty (`shift == true`); jego
  /// [SongStanza.shift] jest tylko przenoszony przy zapisie.
  final SongStanza? refren;
  final List<SongBodyPart> parts;

  /// Strofy ([refren], [parts]) w formacie [format]: z [SongStanza.inline]
  /// tylko w [SongFormat.inline], i odwrotnie.
  SongBody({this.format = SongFormat.column, this.refren, this.parts = const []}):
    assert(
      [if(refren != null) refren, ...parts.whereType<SongStanza>()].every((s) => (s.inline != null) == (format == SongFormat.inline)),
      'SongBody: strofy niezgodne z formatem ${format.formatName}',
    );

  static final SongBody empty = SongBody();

  /// Z mapy piosenki (jak w `.hrcpsng`). Format z pola `format`
  /// ([SongFormat.fromMap]; bez pola — [SongFormat.column]). Część bez tekstu albo chwytów (w [SongFormat.inline]
  /// — bez tekstu albo z chwytami obok) albo ze złym zapisem chwytów
  /// w tekście — błąd.
  factory SongBody.fromSongMap(Map songMap){
    // Brak pola — zapis sprzed formatów; pole bez wartości — błąd.
    final SongFormat format = songMap.containsKey(SongKeys.PARAM_FORMAT)?
      SongFormat.fromMap(songMap[SongKeys.PARAM_FORMAT]):
      SongFormat.column;
    return SongBody(
      format: format,
      refren: switch(songMap[SongKeys.PARAM_REFREN]){
        null => null,
        final Map refren => _stanzaOf(refren, format),
        final other => throw FormatException('SongBody.fromSongMap: refren to nie mapa: $other'),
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
      case SongFormat.column:
        return SongStanza(
          map[SongKeys.PARAM_PART_TEXT] as String,
          map[SongKeys.PARAM_PART_CHORDS] as String,
          shift: shift,
        );
      case SongFormat.inline:
        // Chwyty są w tekście — kolumna obok byłaby drugim, sprzecznym zapisem.
        if(map.containsKey(SongKeys.PARAM_PART_CHORDS))
          throw const FormatException('SongBody.fromSongMap: część z „${SongKeys.PARAM_PART_CHORDS}” w piosence w formacie inline');
        return switch(map[SongKeys.PARAM_PART_TEXT]){
          final String text => SongStanza.inline(InlineText.parse(text), shift: shift),
          final other => throw FormatException('SongBody.fromSongMap: część bez „${SongKeys.PARAM_PART_TEXT}” w piosence w formacie inline: $other'),
        };
    }
  }

  /// Ten sam tekst w formacie [SongFormat.column]: chwyty z tekstu przeniesione
  /// do kolumny obok, linia w linię. Dla tych, którzy znają tylko ten format
  /// (starsze apki, edytor, piosenki własne).
  SongBody get asColumn => format == SongFormat.column? this: SongBody(
    refren: refren?.asColumn,
    parts: [
      for(final part in parts)
        switch(part){
          SongStanza() => part.asColumn,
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

/// Część piosenki w formacie [SongFormat.inline] do pokazania: tekst
/// z chwytami, czy wcięta (refren zawsze) i czy to refren.
typedef InlineSongPart = ({InlineText text, bool shifted, bool isRefren});

/// Części piosenki w formacie [SongFormat.inline] w kolejności śpiewania — te
/// same, co [songPartsOf], ale z chwytami w tekście. Piosenka w innym
/// formacie — `null`.
List<InlineSongPart>? inlinePartsOf(SongBody body){
  if(body.format != SongFormat.inline) return null;
  return [
    for(final SongBodyPart part in body.parts)
      ...switch(part){
        SongRefrenRepeat(:final times) => [
          for(int i=0; i<times; i++)
            (text: _inlineOf(body.refren), shifted: true, isRefren: true),
        ],
        SongStanza(:final shift) => [
          (text: _inlineOf(part), shifted: shift, isRefren: false),
        ],
      },
  ];
}

InlineText _inlineOf(SongStanza? stanza) => switch(stanza){
  SongStanza(:final inline?) => inline,
  null => throw const FormatException('inlinePartsOf: powtórzenie refrenu bez refrenu'),
  _ => throw const FormatException('inlinePartsOf: strofa bez chwytów w tekście w piosence w formacie inline'),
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

  /// Części w formacie [SongFormat.inline] ([inlinePartsOf]); `null` w innym.
  late final List<InlineSongPart>? inlineParts = inlinePartsOf(body);

  /// Chwyty bez samych odstępów i pustych linii. Z tego generator zapisuje
  /// „czy ma chwyty” w bazie śpiewnika (`SongIndex.hasChords`).
  late final bool hasChords = chords.trim().isNotEmpty;

}
