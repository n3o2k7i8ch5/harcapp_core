import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/song_book/song_map_keys.dart';
import 'package:harcapp_core/song_book/song_origin.dart';
import 'package:harcapp_core/song_book/published_songs/tooling/published_songs_yaml.dart';

/// Pola robocze piosenkomatu. `review --push` zdejmuje je w `final-*`, zanim
/// trafią do śpiewnika, więc w YAML-ach nie ma ich prawa być — niosą adresy
/// nadawców, rozmowy z autorami i id wątków ze skrzynki. Generator i tak by ich
/// nie przyjął (`songMapLoss`), ale tu widać, skąd się wzięły.
const Set<String> _workFields = <String>{
  SongKeys.PARAM_PIOSENKOMAT,
  SongKeys.PARAM_BASED_ON_SONG_ID,
};

void main() {
  // Jedno wczytanie wszystkich YAML-i dla obu testów (zgodność bazy z YAML-ami
  // pilnuje `published_songs_yaml_test.dart`).
  late final List<YamlSong> songs;

  setUpAll(() {
    final PublishedSongsYaml yaml = PublishedSongsYaml.read('.');
    songs = <YamlSong>[...yaml.official, ...yaml.hidden];
  });

  test('śpiewnik nie niesie pól roboczych piosenkomatu', () {
    final List<String> found = <String>[];
    void walk(Object? node, String path) {
      if (node is Map<Object?, Object?>) {
        for (final MapEntry<Object?, Object?> e in node.entries) {
          final String at = '$path/${e.key}';
          if (_workFields.contains(e.key)) found.add(at);
          walk(e.value, at);
        }
      } else if (node is List<Object?>) {
        for (int i = 0; i < node.length; i++) walk(node[i], '$path[$i]');
      }
    }

    for (final (String id, Map<String, Object?> song) in songs) {
      walk(song, '/$id');
    }

    expect(songs.length, greaterThan(2000));
    expect(
      found,
      isEmpty,
      reason: 'Zaimportowane z reviewed-* zamiast z final-*?',
    );
  });

  test(
    'pochodzenie: każdy wpis da się pokazać, a rodzaj z tagiem ma swój tag',
    () {
      final List<String> problems = <String>[];
      int withOrigins = 0;
      for (final (String id, Map<String, Object?> song) in songs) {
        final Object? raw = song[SongKeys.PARAM_ORIGINS];
        if (raw == null) continue;
        withOrigins++;
        final List<SongOrigin> origins = SongOrigin.listFromJson(raw);
        if (raw is! List<Object?> || raw.isEmpty || origins.length != raw.length) {
          problems.add(
            '$id: pochodzenie nie do odczytania albo pusta lista: $raw',
          );
        }
        // Filtr w apce działa po tagach — piosenka z bajki bez #ZBajek by z niego wypadła.
        final List<Object?> tags = (song[SongKeys.PARAM_TAGS] as List<Object?>?) ?? const <Object?>[];
        for (final SongOrigin origin in origins) {
          if (origin.type.tag case final String tag when !tags.contains(tag)) {
            problems.add('$id: „${origin.text}” bez $tag');
          }
        }
      }

      expect(withOrigins, greaterThan(0));
      expect(problems, isEmpty);
    },
  );
}
