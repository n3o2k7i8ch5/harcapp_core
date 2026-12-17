// Bez Fluttera: z tego liczy błędy części szkic ([SongPart.isError])
// i edytor części (`errors.dart`).

const int MAX_CHORDS_IN_LINE = 8;
const int MAX_TEXT_LINE_LENGTH = 52;

bool isChordMissing(String text, String? chords) => text.length>0 && (chords == null || chords.length==0);

/// Czy któraś linijka [text] nie ma chwytów w [chords].
bool hasMissingChords(String text, String chords){
  final List<String> textLines = text.split('\n');
  final List<String> chordsLines = chords.split('\n');
  for(int i=0; i<textLines.length; i++)
    if(isChordMissing(textLines[i], i<chordsLines.length? chordsLines[i]: null))
      return true;
  return false;
}

/// Czy któraś linijka [text] jest dłuższa niż [MAX_TEXT_LINE_LENGTH].
bool hasTooLongLine(String text) =>
    text.split('\n').any((line) => line.length > MAX_TEXT_LINE_LENGTH);

bool hasAnyErrors(String text, String chords) =>
    hasMissingChords(text, chords) || hasTooLongLine(text);
