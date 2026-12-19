// Bez Fluttera: id filmu z mapy piosenki czyta też generator śpiewnika.

/// Id filmu z linku do YouTube (albo samo id, gdy już nim jest). `null`, gdy
/// z napisu nie da się go wyciągnąć. Link bez schematu dostaje `https://`.
String? youtubeVideoIdFromLink(String? ytLink){
  if(ytLink == null)
    return null;

  ytLink = ytLink.trim();

  if(!ytLink.contains('http') && ytLink.length == 11)
    return ytLink;

  if(!ytLink.startsWith('https://'))
    ytLink = 'https://$ytLink';

  for(final RegExp pattern in _videoIdPatterns)
    if(pattern.firstMatch(ytLink) case final match?)
      return match.group(1);

  return null;
}

const String _videoId = r'([_\-a-zA-Z0-9]{11}).*$';

/// `watch?v=`, `/embed/` (też `youtube-nocookie.com`), `youtu.be/`,
/// `/shorts/`, `music.youtube.com/watch?v=`.
final List<RegExp> _videoIdPatterns = [
  RegExp(r'^https://(?:www\.|m\.)?youtube\.com/watch\?v=' + _videoId),
  RegExp(r'^https://(?:www\.|m\.)?youtube(?:-nocookie)?\.com/embed/' + _videoId),
  RegExp(r'^https://youtu\.be/' + _videoId),
  RegExp(r'^https://(?:www\.|m\.)?youtube\.com/shorts/' + _videoId),
  RegExp(r'^https://(?:music\.)?youtube\.com/watch\??v=' + _videoId),
];

/// Pełny link do filmu, ze schematem. `null`, gdy filmu nie ma. Jedyne
/// miejsce, które ten link składa.
String? youtubeUrlOf(String? videoId) =>
    videoId == null || videoId.isEmpty? null: 'https://www.youtube.com/watch?v=$videoId';
