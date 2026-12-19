import 'package:harcapp_core/song_book/song.dart';
import 'package:harcapp_core/values/people/contributor_ref.dart';

/// Wszystko, co wie piosenka, w porównywalnej postaci — niezależnie od
/// [Song.toMap], żeby testy zapisu nie sprawdzały samych siebie.
List<Object?> songFingerprint(Song song){
  final Song(:SongHeader header, :SongContent content) = song;
  return <Object?>[
    header.id, header.title, header.performers, header.tags, header.youtubeVideoId, header.hasChords,
    content.body.refren, content.body.parts, content.parts, content.text, content.chords,
    content.hidTitles, content.origins, content.authors, content.composers,
    content.releaseDate, content.showRelDateMonth, content.showRelDateDay,
    <Object?>[for(final ContributorRef ref in content.contribRefs) <Object?>[ref.person?.toApiJsonMap(), ref.emailRef, ref.userKeyRef]],
    content.contributorData?.toJsonMap(),
    content.basedOnSongId,
  ];
}
