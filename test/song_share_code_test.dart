import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/song_book/song_share_code/qr_alphanumeric.dart';
import 'package:harcapp_core/song_book/song_pool.dart';
import 'package:harcapp_core/song_book/song_share_code/song_share_code.dart';

import 'song_book/published_songs_fixture.dart';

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

  test('piosenki ze śpiewnika wracają bez zmian', () async {
    final songs = [for(final e in await publishedSongEntries()) if(SongPool.ofId(e.id) == SongPool.official) e.song];
    for(int i = 0; i < songs.length; i += songs.length ~/ 25){
      final song = jsonDecode(jsonEncode(songs[i])) as Map;
      final code = SongShareCode.encode(song);
      expect(SongShareCode.decode(code), song, reason: song['title']);
      expect(SongShareCode.qrCode(code), isNotNull, reason: song['title']);
    }
  });

  test('stary format (base64 JSON-a) dalej się dekoduje', (){
    final legacy = base64.encode(utf8.encode(jsonEncode(_song)));
    expect(SongShareCode.decode(legacy), _song);
  });

  test('śmieci dają FormatException', (){
    for(final code in ['', 'H1', 'H1ABC', 'https://example.com', 'H1${_songCodeH1.substring(2, 40)}', 'ąę'])
      expect(() => SongShareCode.decode(code), throwsFormatException, reason: code);
  });

  test('QrAlphanumeric: zera z przodu i z tyłu przeżywają', (){
    for(final bytes in [<int>[], [0], [0, 0, 1], [255, 0, 0], List.generate(300, (i) => (i*37) % 256)]){
      final data = Uint8List.fromList(bytes);
      final text = QrAlphanumeric.encode(data);
      expect(text.contains(' '), isFalse);
      expect(QrAlphanumeric.decode(text), data);
    }
  });

}
