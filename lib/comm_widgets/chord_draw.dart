import 'package:harcapp_core/comm_classes/text_utils.dart';

import '../chords/model/chord_name.dart';

class ChordDraw{

  int chordCode;
  bool isDur;
  String? additionalNumber; // ex. d7; null -> nothing
  bool hasPlus = false;

  ChordDraw(this.chordCode, this.isDur, this.additionalNumber, this.hasPlus);

  static ChordDraw decode(String chord){

    List<String> chords = chord.split(' ');
    chords = chords[chords.length-1].split('\n');
    chord = chords[chords.length-1];

    String lastChar = chord.substring(chord.length - 1);

    bool hasPlus;
    if(lastChar == '+') {
      hasPlus = true;
      chord = chord.substring(0, chord.length-1);
      lastChar = chord.substring(chord.length - 1);
    }else hasPlus = false;

    String? additionalNumber;
    if(isDigit(lastChar)) {
      additionalNumber = lastChar;
      chord = chord.substring(0, chord.length-1);
    }else additionalNumber = null;

    //Check Dur-Mol
    bool isDur = chord.substring(0, 1) == chord.substring(0, 1).toUpperCase();

    try { return ChordDraw(_chordToInt(chord), isDur, additionalNumber, hasPlus);}
    on Exception{throw Exception();}
  }

  /// The pitch class of [root], spelled exactly as a chord root is (`Cis` or
  /// `cis`, not `CIS` nor the flat `Es`).
  static int _chordToInt(String root) {
    final pitchClass = chordRoots.indexWhere(
      (r) => r == root || r.toLowerCase() == root,
    );
    if (pitchClass < 0) throw Exception();
    return pitchClass;
  }

  String getChordName(int shift) =>
      chordRootName(chordCode + shift, minor: !isDur) +
      (additionalNumber ?? '') +
      (hasPlus ? '+' : '');

}
