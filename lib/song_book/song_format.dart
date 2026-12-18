// Bez Fluttera: z tego liczy treść piosenki także generator śpiewnika.

import 'song_map_keys.dart';

/// Format zapisu tekstu i chwytów piosenki ([SongKeys.PARAM_FORMAT]). Cała
/// piosenka jest w jednym formacie. Opis formatów i ich wersji:
/// `songs/FORMATS.md`.
enum SongFormat{

  /// `{name: column, version: 1}`: części mają `text` i `chords` — chwyty
  /// w kolumnie obok tekstu, linia w linię.
  column('column', 1),

  /// `{name: inline, version: 1}`: części mają tylko `text`, z chwytami
  /// w nawiasach przy sylabach, na których wchodzą (`inline_chords.dart`).
  inline('inline', 1);

  /// Nazwa i wersja w polu `format`.
  final String formatName;
  final int version;

  const SongFormat(this.formatName, this.version);

  /// Pole `format` piosenki.
  Map<String, Object?> toMap() => {
    SongKeys.PARAM_FORMAT_NAME: formatName,
    SongKeys.PARAM_FORMAT_VERSION: version,
  };

  /// Format z wartości [map] pola `format` piosenki. Bez pola piosenka jest
  /// w [column] — tak zapisywały je wszystkie apki sprzed formatów (JSON
  /// piosenek własnych, kody QR, stary `.hrcpsng`; `SongBody.fromSongMap`);
  /// YAML pola wymaga (`songFromYaml`). Pole bez mapy, nieznana nazwa albo
  /// wersja — [FormatException]: piosenki w formacie, którego ta wersja apki
  /// nie zna, nie da się pokazać dobrze.
  static SongFormat fromMap(Object? map){
    if(map is! Map) throw FormatException('SongFormat.fromMap: pole „${SongKeys.PARAM_FORMAT}” to nie mapa: $map');
    final Object? name = map[SongKeys.PARAM_FORMAT_NAME];
    final Object? version = map[SongKeys.PARAM_FORMAT_VERSION];
    for(final SongFormat format in values)
      if(format.formatName == name){
        if(format.version != version)
          throw FormatException('SongFormat.fromMap: format „$name” w wersji $version nieobsługiwany (obsługiwana: ${format.version})');
        return format;
      }
    throw FormatException('SongFormat.fromMap: nieznany format „$name” (wersja $version)');
  }

}
