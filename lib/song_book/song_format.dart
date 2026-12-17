// Bez Fluttera: z tego liczy treść piosenki także generator śpiewnika.

import 'song_map_keys.dart';

/// Format zapisu tekstu i chwytów piosenki ([SongKeys.PARAM_FORMAT]). Cała
/// piosenka jest w jednym formacie.
enum SongFormat{

  /// Bez pola `format`: części mają `text` i `chords` — chwyty przy linijkach.
  lines(null, null),

  /// `{name: syl, version: 1}`: części mają tylko `syl` — tekst z chwytami
  /// przy sylabach (`syl.dart`).
  syl(SongFormat.sylName, 1);

  static const String sylName = 'syl';

  /// Nazwa i wersja w polu `format`; `null` — stary format, bez pola.
  final String? key;
  final int? version;

  const SongFormat(this.key, this.version);

  /// Pole `format` piosenki; `null` — bez pola.
  Map<String, Object?>? toMap() => switch(this){
    lines => null,
    _ => {SongKeys.PARAM_FORMAT_NAME: key, SongKeys.PARAM_FORMAT_VERSION: version},
  };

  /// Format z pola `format` piosenki ([map] — jego wartość). Brak pola —
  /// [lines]. Nieznana nazwa albo wersja — [FormatException]: piosenki
  /// w formacie, którego ta wersja apki nie zna, nie da się pokazać dobrze.
  static SongFormat fromMap(Object? map){
    if(map == null) return lines;
    if(map is! Map) throw FormatException('SongFormat.fromMap: pole „${SongKeys.PARAM_FORMAT}” to nie mapa: $map');
    final Object? name = map[SongKeys.PARAM_FORMAT_NAME];
    final Object? version = map[SongKeys.PARAM_FORMAT_VERSION];
    for(final SongFormat format in values)
      if(format.key != null && format.key == name){
        if(format.version != version)
          throw FormatException('SongFormat.fromMap: format „$name” w wersji $version nieobsługiwany (obsługiwana: ${format.version})');
        return format;
      }
    throw FormatException('SongFormat.fromMap: nieznany format „$name” (wersja $version)');
  }

}
