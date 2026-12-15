import 'package:youtube_player_iframe/youtube_player_iframe.dart';

/// Id filmu z linku do YouTube (albo samo id, gdy już nim jest). `null`, gdy
/// z napisu nie da się go wyciągnąć.
String? youtubeVideoIdFromLink(String? ytLink){
  if(ytLink == null)
    return null;

  ytLink = ytLink.trim();

  if (!ytLink.contains("http") && (ytLink.length == 11))
    // Already is video id.
    return ytLink;

  if(!ytLink.startsWith("https://"))
    ytLink = "https://$ytLink";

  return YoutubePlayerController.convertUrlToId(ytLink);
}

/// Pełny link do filmu, ze schematem. `null`, gdy filmu nie ma. Jedno
/// miejsce na ten napis — apka miała wersję bez `https://`, edytor z, i
/// obie znaczyły to samo.
String? youtubeUrlOf(String? videoId) =>
    videoId == null || videoId.isEmpty? null: 'https://www.youtube.com/watch?v=$videoId';
