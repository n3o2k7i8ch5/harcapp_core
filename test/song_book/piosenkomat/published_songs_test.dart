import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/song_book/song_map_keys.dart';
import 'package:harcapp_core/song_book/song_origin.dart';

import '../published_songs_fixture.dart';

/// Pola robocze piosenkomatu. `review --push` zdejmuje je w `final-*`, zanim
/// trafią do śpiewnika, więc w bazie nie ma ich prawa być — niosą adresy nadawców,
/// rozmowy z autorami i id wątków ze skrzynki.
const _workFields = {
  SongKeys.PARAM_PIOSENKOMAT,
  SongKeys.PARAM_BASED_ON_SONG_ID,
};

void main() {
  test('śpiewnik nie niesie pól roboczych piosenkomatu', () {
    final db = {for (final e in publishedSongEntries()) e.id: e.song};

    final found = <String>[];
    void walk(Object? node, String path) {
      if (node is Map) {
        for (final e in node.entries) {
          final at = '$path/${e.key}';
          if (_workFields.contains(e.key)) found.add(at);
          walk(e.value, at);
        }
      } else if (node is List) {
        for (var i = 0; i < node.length; i++) walk(node[i], '$path[$i]');
      }
    }

    walk(db, '');

    expect(
      found,
      isEmpty,
      reason: 'Zaimportowane z reviewed-* zamiast z final-*?',
    );
  });

  test(
    'pochodzenie: każdy wpis da się pokazać, a rodzaj z tagiem ma swój tag',
    () {
      final problems = <String>[];
      for (final (pool: _, :id, :song) in publishedSongEntries()) {
        final raw = song[SongKeys.PARAM_ORIGINS];
        if (raw == null) continue;
        final origins = SongOrigin.listFromJson(raw);
        if (raw is! List || raw.isEmpty || origins.length != raw.length) {
          problems.add(
            '$id: pochodzenie nie do odczytania albo pusta lista: $raw',
          );
        }
        // Filtr w apce działa po tagach — piosenka z bajki bez #ZBajek by z niego wypadła.
        final tags = song[SongKeys.PARAM_TAGS] as List? ?? const [];
        for (final origin in origins) {
          if (origin.type.tag case final tag? when !tags.contains(tag))
            problems.add('$id: „${origin.text}” bez $tag');
        }
      }

      expect(problems, isEmpty);
    },
  );
}
