import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/song_book/legacy_song_map.dart';
import 'package:harcapp_core/song_book/song_map_keys.dart';

void main(){
  group('upgradeLegacySongMap', (){
    test('link zamieniony na id', (){
      expect(
        upgradeLegacySongMap({'title': 'A', 'yt_link': 'https://www.youtube.com/watch?v=dQw4w9WgXcQ'}),
        {'title': 'A', SongKeys.PARAM_YT_VIDEO_ID: 'dQw4w9WgXcQ'},
      );
    });

    test('id ma pierwszeństwo przed linkiem', (){
      expect(
        upgradeLegacySongMap({SongKeys.PARAM_YT_VIDEO_ID: 'abcdefghijk', 'yt_link': 'https://youtu.be/dQw4w9WgXcQ'}),
        {SongKeys.PARAM_YT_VIDEO_ID: 'abcdefghijk'},
      );
    });

    test('pusty albo zły link znika', (){
      expect(upgradeLegacySongMap({'title': 'A', 'yt_link': null}), {'title': 'A'});
      expect(upgradeLegacySongMap({'title': 'A', 'yt_link': 'nie link'}), {'title': 'A'});
    });

    test('mapa bez starych kluczy — ta sama mapa', (){
      final Map map = {'title': 'A'};
      expect(identical(upgradeLegacySongMap(map), map), isTrue);
      const String code = '{"title":"A"}';
      expect(identical(upgradeLegacySongCode(code), code), isTrue);
    });
  });
}
