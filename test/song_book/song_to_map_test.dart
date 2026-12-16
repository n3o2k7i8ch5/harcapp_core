import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/song_book/parse_song.dart';
import 'package:harcapp_core/song_book/published_songs/tooling/published_songs_yaml.dart';
import 'package:harcapp_core/song_book/song_text.dart';

/// Wszystko, co wie piosenka, w porównywalnej postaci — niezależnie od
/// [songToMap], żeby test zapisu nie sprawdzał sam siebie.
List<Object?> _fingerprint(ParsedSong song){
  final (:header, :content) = song;
  return [
    header.id, header.title, header.performers, header.tags, header.youtubeVideoId, header.hasChords,
    content.body.refren, content.body.parts, content.parts, content.text, content.chords,
    content.hidTitles, content.origins, content.authors, content.composers,
    content.releaseDate, content.showRelDateMonth, content.showRelDateDay,
    [for(final ref in content.contribRefs) [ref.person?.toApiJsonMap(), ref.emailRef, ref.userKeyRef]],
    content.contributorData?.toJsonMap(),
  ];
}

void main(){

  final PublishedSongsYaml yaml = PublishedSongsYaml.read('.');
  final List<(String, Map<String, Object?>)> yamlSongs = [...yaml.official, ...yaml.hidden];

  group('zapis piosenki (songToMap)', (){
    test('cały śpiewnik: zapis to plik YAML, a odczyt zapisu to ta sama piosenka', (){
      for(final (id, map) in yamlSongs){
        final ParsedSong song = parseSong(id, map);
        final Map<String, Object?> written = songToMap(song);
        expect(written, equals(map), reason: id);
        expect(_fingerprint(parseSong(id, written)), equals(_fingerprint(song)), reason: id);
        // Kod piosenki to JSON.
        final Map decoded = jsonDecode(jsonEncode(written)) as Map;
        expect(_fingerprint(parseSong(id, decoded)), equals(_fingerprint(song)), reason: id);
      }
    });

    test('refren, powtórzenia i wcięcie przechodzą bez zmian', (){
      final Map<String, Object?> map = {
        ...songToMap(parseSong('o!_x', {'title': 'X'})),
        'refren': {'text': 'Ref', 'chords': 'C', 'shift': true},
        'parts': [
          {'text': 'Raz', 'chords': 'a', 'shift': true},
          {'refren': 2},
          {'text': 'Dwa', 'chords': '', 'shift': false},
          {'refren': 0},
        ],
      };
      final ParsedSong song = parseSong('o!_x', map);
      expect(song.content.body, SongBody(
        refren: SongStanza('Ref', 'C', shift: true),
        parts: [SongStanza('Raz', 'a', shift: true), SongRefrenRepeat(2), SongStanza('Dwa', ''), SongRefrenRepeat(0)],
      ));
      expect(song.content.parts.map((p) => p.$3), [false, true, true, false]);
      expect(songToMap(song), map);
    });
  });
}
