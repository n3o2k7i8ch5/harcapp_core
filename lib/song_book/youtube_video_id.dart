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
