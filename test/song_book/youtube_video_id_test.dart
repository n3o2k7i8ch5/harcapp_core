import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/song_book/youtube_video_id.dart';

void main(){

  const id = 'dQw4w9WgXcQ';

  group('youtubeVideoIdFromLink', (){

    test('samo id — też z odstępami wokół', (){
      expect(youtubeVideoIdFromLink(id), id);
      expect(youtubeVideoIdFromLink('  $id '), id);
    });

    for(final link in [
      'https://www.youtube.com/watch?v=$id',
      'https://youtube.com/watch?v=$id&t=42',
      'https://m.youtube.com/watch?v=$id',
      'https://music.youtube.com/watch?v=$id&list=x',
      'https://youtu.be/$id',
      'https://youtu.be/$id?si=abc',
      'https://www.youtube.com/embed/$id',
      'https://www.youtube-nocookie.com/embed/$id',
      'https://youtube.com/shorts/$id?feature=share',
      'https://m.youtube.com/shorts/$id',
      // Bez schematu.
      'youtube.com/watch?v=$id',
      'www.youtube.com/watch?v=$id',
      'youtu.be/$id',
      ' https://youtu.be/$id ',
    ])
      test(link, () => expect(youtubeVideoIdFromLink(link), id));

    for(final link in [
      null,
      '',
      'abc',
      'https://vimeo.com/123456',
      'https://www.youtube.com/watch?v=krotkie',
      // `v` nie jako pierwszy parametr.
      'https://www.youtube.com/watch?feature=x&v=$id',
      'https://www.youtube.com/live/$id',
    ])
      test('$link → null', () => expect(youtubeVideoIdFromLink(link), isNull));

  });

  test('youtubeUrlOf', (){
    expect(youtubeUrlOf(id), 'https://www.youtube.com/watch?v=$id');
    expect(youtubeUrlOf(null), isNull);
    expect(youtubeUrlOf(''), isNull);
  });

}
