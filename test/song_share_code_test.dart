import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/song_book/published_songs/tooling/published_songs_yaml.dart';
import 'package:harcapp_core/song_book/song.dart';
import 'package:harcapp_core/song_book/song_share_code/qr_alphanumeric.dart';
import 'package:harcapp_core/song_book/song_share_code/song_share_code.dart';

const Map<String, dynamic> _song = {
  'title': 'Piosenka testowa',
  'hid_titles': [],
  'text_authors': ['Jan Kowalski'],
  'composers': [],
  'performers': [],
  'release_date': null,
  'show_rel_date_month': true,
  'show_rel_date_day': true,
  'yt_video_id': null,
  'add_pers': [],
  'contributor_data': null,
  'tags': ['#Turystyczne'],
  'refren': {'text': 'Hej, idziemy w góry\nGdzie szumią lasy', 'chords': 'a C\nG E', 'shift': true},
  'parts': [{'text': 'Rano wstajemy, plecak na plecy\nI w drogę ruszamy', 'chords': 'a d\nE a', 'shift': false}, {'refren': 2}],
};

/// Kod [_song] w formacie H1. Jeśli ten test pada, zmienił się model, słownik
/// albo normalizacja — kody z wydanych aplikacji przestałyby się dekodować.
/// Taka zmiana wymaga nowej wersji formatu, nie poprawienia tej stałej.
const String _songCodeH1 = 'H12MM.UX*-4T+TLGSAZCQ2G\$KWNWUAM4HH9C6KPR9*8O61*1H-.F9+BMD6\$9P\$S0D4TNCOPV*04JT605AYS%KVUC*D5DU7-EJCES8IQ6';

void main(){

  test('format H1 jest zamrożony', (){
    expect(SongShareCode.encode(_song), _songCodeH1);
    expect(SongShareCode.decode(_songCodeH1), _song);
  });

  test('piosenki ze śpiewnika (najdłuższe i przekrój) wracają bez zmian', (){
    final List<File> files = Directory(PublishedSongsYaml.officialDir)
        .listSync()
        .whereType<File>()
        .where((File f) => f.path.endsWith(kSongYamlExtension))
        .toList()
      ..sort((File a, File b) => a.path.compareTo(b.path));
    // Najdłuższe pliki YAML jako kandydaci na najdłuższy JSON Song.toMap —
    // to one sprawdzają, czy piosenka mieści się w kodzie QR.
    final List<File> bySize = List<File>.of(files)
      ..sort((File a, File b) => b.lengthSync().compareTo(a.lengthSync()));
    final List<({File file, String id, Map<String, Object?> song, int jsonLength})> candidates =
        <({File file, String id, Map<String, Object?> song, int jsonLength})>[
      for(final File file in bySize.take(20))
        (){
          final (String id, Map<String, Object?> map) = songFromYaml(file.readAsStringSync());
          final String encoded = jsonEncode(Song.fromMap(id, map).toMap());
          final Map<String, Object?> song = (jsonDecode(encoded) as Map<Object?, Object?>).cast<String, Object?>();
          return (file: file, id: id, song: song, jsonLength: encoded.length);
        }(),
    ]..sort((
        ({File file, String id, Map<String, Object?> song, int jsonLength}) a,
        ({File file, String id, Map<String, Object?> song, int jsonLength}) b,
      ) => b.jsonLength.compareTo(a.jsonLength));

    final Set<String> seen = <String>{};
    final List<Map<String, Object?>> sample = <Map<String, Object?>>[
      for(final ({File file, String id, Map<String, Object?> song, int jsonLength}) c in candidates.take(3))
        if(seen.add(c.file.path)) c.song,
      for(final File file in <File>[files.first, files[files.length ~/ 2], files.last])
        if(seen.add(file.path))
          (){
            final (String id, Map<String, Object?> map) = songFromYaml(file.readAsStringSync());
            return (jsonDecode(jsonEncode(Song.fromMap(id, map).toMap())) as Map<Object?, Object?>).cast<String, Object?>();
          }(),
    ];
    // Najdłuższe piosenki: decode zawsze odtwarza oryginał; w QR v40 (poziom L,
    // tryb alfanumeryczny) mieści się do 4296 znaków — sprawdzamy i próg, i
    // piosenki mieszczące się blisko limitu.
    int fittingLongest = 0;
    for(final Map<String, Object?> song in sample){
      final String code = SongShareCode.encode(song);
      expect(SongShareCode.decode(code), song, reason: '${song['title']}');
      if(code.length <= 4296){
        expect(SongShareCode.qrCode(code), isNotNull, reason: '${song['title']} (${code.length} znaków)');
        fittingLongest++;
      } else {
        expect(SongShareCode.qrCode(code), isNull, reason: '${song['title']} (${code.length} znaków)');
      }
    }
    expect(fittingLongest, greaterThanOrEqualTo(4));
    expect(SongShareCode.qrCode('A' * 5000), isNull);
  });

  test('stary format (base64 JSON-a) dalej się dekoduje', (){
    final String legacy = base64.encode(utf8.encode(jsonEncode(_song)));
    expect(SongShareCode.decode(legacy), _song);
  });

  test('śmieci dają FormatException', (){
    for(final String code in <String>['', 'H1', 'H1ABC', 'https://example.com', 'H1${_songCodeH1.substring(2, 40)}', 'ąę'])
      expect(() => SongShareCode.decode(code), throwsFormatException, reason: code);
  });

  test('QrAlphanumeric: zera z przodu i z tyłu przeżywają', (){
    for(final List<int> bytes in <List<int>>[<int>[], [0], [0, 0, 1], [255, 0, 0], List<int>.generate(300, (int i) => (i*37) % 256)]){
      final Uint8List data = Uint8List.fromList(bytes);
      final String text = QrAlphanumeric.encode(data);
      expect(text.contains(' '), isFalse);
      expect(QrAlphanumeric.decode(text), data);
    }
  });

}
