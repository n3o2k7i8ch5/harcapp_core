import 'chord.dart';
import 'instrument_type.dart';

/// The endings of chord names the ukulele has no diagrams for (it has the
/// plain chords only), and those the mandolin has none for (it has `6` and `7`).
final RegExp _ukuleleLacks = RegExp(r'[0-9+]');
final RegExp _mandolinLacks = RegExp(r'[1234589+]');

/// The name under which [instrument] has a diagram of the chord [name]: the
/// ukulele and mandolin lack some extensions, so those are dropped (`C7` is
/// `C` on a ukulele).
String chordNameOn(String name, InstrumentType instrument) => switch (instrument) {
  InstrumentType.GUITAR => name,
  InstrumentType.UKULELE => name.replaceAll(_ukuleleLacks, ''),
  InstrumentType.MANDOLIN => name.replaceAll(_mandolinLacks, ''),
};

/// The diagrams (fingerings) of the chord called [name] on [instrument], the
/// usual one first; empty when there is none.
List<Chord> chordVariants(String name, InstrumentType instrument) {
  final key = chordNameOn(name, instrument);
  return switch (instrument) {
    InstrumentType.GUITAR => <Chord>[...(GChord.chordDrawableMap[key] ?? const <GChord>[])],
    InstrumentType.UKULELE => [if (UChord.chordDrawableMap[key] case final chord?) chord],
    InstrumentType.MANDOLIN => [if (MChord.chordDrawableMap[key] case final chord?) chord],
  };
}

/// The chord names written in [text] (separated by spaces and lines), in order.
List<String> chordNamesInText(String text) => [
  for (final name in text.split(RegExp(r'\s+')))
    if (name.isNotEmpty) name,
];

/// The diagrams of the chords written in [text], in order, for [instrument];
/// a name with no diagram is skipped.
List<Chord> chordsInText(String text, InstrumentType instrument) => [
  for (final name in chordNamesInText(text))
    ...chordVariants(name, instrument).take(1),
];
