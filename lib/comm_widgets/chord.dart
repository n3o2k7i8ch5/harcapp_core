import 'dart:math';

import 'package:flutter/foundation.dart';

/// A chord diagram: where to put the fingers on a fretted instrument.
abstract class Chord{

  final String name;

  /// The fret the index finger lies across all the strings at, 0 for none.
  final int bar;

  /// Per string, from the lowest sounding one: the fret pressed, 0 for a string
  /// that is not pressed (open, muted, or under the barre).
  final List<int> strings;

  /// Per string, in the same order: the finger that presses it, 1 index, 2
  /// middle, 3 ring, 4 little finger; 0 for a string that is not pressed.
  final List<int> fingers;

  const Chord(this.name, this.bar, this.strings, this.fingers);

  int get nearestDotPosition{
    int nearestDotPostion;

    if(bar!=0)
      nearestDotPostion = bar;
    else{
      nearestDotPostion = 999999999;
      for(int pos in strings)
        if(pos != 0 && pos < nearestDotPostion)
          nearestDotPostion = pos;
    }

    return nearestDotPostion;
  }

  /// This chord with its strings and barre moved down so that the first
  /// fret pressed is the first fret of a diagram: the fingers stay as they
  /// are.
  Chord shiftToFirstDot(){
    final pos = nearestDotPosition - 1;
    return withFrets(
      bar == 0 ? 0 : bar - pos,
      [for (final fret in strings) max(0, fret - pos)],
    );
  }

  /// This chord with other [bar] and [strings] (same name and fingers).
  @protected
  Chord withFrets(int bar, List<int> strings);

  int min(int i1, int i2){

    if(i1<1)
      return i2;
    else if(i2<1)
      return i1;
    else
      return i1<i2?i1:i2;
  }
}

class GChord extends Chord{

  static const GChord? empty = null;

  static const GChord c_1 = const GChord("c", 3, [0, 0, 5, 5, 4, 0], [0, 0, 3, 4, 2, 0]);
  static const GChord c_2 = const GChord("c", 8, [0, 10, 10, 0, 0, 0], [0, 3, 4, 0, 0, 0]);
  static const List<GChord> c = const [c_1, c_2];

  static const GChord c0_1 = const GChord("c0", 0, [0, 3, 1, 0, 0, 0], [0, 3, 1, 0, 0, 0]);
  static const GChord c0_2 = const GChord("c0", 3, [0, 0, 5, 4, 4, 0], [0, 0, 4, 2, 3, 0]);
  static const List<GChord> c0 = const [c0_1, c0_2];

  static const GChord c6_1 = const GChord("c6", 8, [0, 10, 10, 0, 10, 0], [0, 2, 3, 0, 4, 0]);
  static const List<GChord> c6 = const [c6_1];

  static const GChord c7_1 = const GChord("c7", 3, [0, 0, 5, 0, 4, 0], [0, 0, 3, 0, 2, 0]);
  static const List<GChord> c7 = const [c7_1];

  static const GChord c9_1 = const GChord("c9", 0, [3, 3, 5, 0, 4, 3], [2, 2, 4, 0, 3, 2]);
  static const List<GChord> c9 = const [c9_1];

  static const GChord C_1 = const GChord("C", 0, [0, 3, 2, 0, 1, 0], [0, 3, 2, 0, 1, 0]);
  static const GChord C_2 = const GChord("C", 3, [0, 0, 5, 5, 5, 0], [0, 0, 2, 3, 4, 0]);
  static const GChord C_3 = const GChord("C", 8, [0, 10, 10, 9, 0, 0], [0, 3, 4, 2, 0, 0]);
  static const List<GChord> C = const [C_1, C_2, C_3];

  static const GChord C0_1 = const GChord("C0", 0, [0, 3, 2, 0, 0, 0], [0, 3, 2, 0, 0, 0]);
  static const List<GChord> C0 = const [C0_1];

  static const GChord C6_1 = const GChord("C6", 0, [0, 3, 2, 2, 1, 0], [0, 4, 2, 3, 1, 0]);
  static const List<GChord> C6 = const [C6_1];

  static const GChord C7_1 = const GChord("C7", 0, [0, 3, 2, 3, 1, 0], [0, 3, 2, 4, 1, 0]);
  static const GChord C7_2 = const GChord("C7", 3, [0, 0, 5, 0, 5, 0], [0, 0, 3, 0, 4, 0]);
  static const List<GChord> C7 = const [C7_1, C7_2];

  static const GChord C9_1 = const GChord("C9", 0, [0, 4, 3, 4, 4, 4], [0, 4, 3, 4, 4, 4]);
  static const List<GChord> C9 = const [C9_1];

  static const GChord C4_1 = GChord("C4", 0, [0, 3, 3, 0, 1, 1], [0, 3, 4, 0, 1, 1]);
  static const List<GChord> C4 = [C4_1];

  static const GChord c4_1 = GChord("c4", 0, [0, 3, 3, 0, 1, 1], [0, 3, 4, 0, 1, 1]);
  static const List<GChord> c4 = [c4_1];

  static const GChord C2_1 = GChord("C2", 0, [0, 3, 0, 0, 3, 3], [0, 1, 0, 0, 2, 3]);
  static const List<GChord> C2 = [C2_1];

  static const GChord c2_1 = GChord("c2", 0, [0, 3, 0, 0, 3, 3], [0, 1, 0, 0, 2, 3]);
  static const List<GChord> c2 = [c2_1];

  static const GChord C5_1 = GChord("C5", 0, [0, 3, 5, 5, 0, 0], [0, 2, 3, 4, 0, 0]);
  static const List<GChord> C5 = [C5_1];

  static const GChord c5_1 = GChord("c5", 0, [0, 3, 5, 5, 0, 0], [0, 2, 3, 4, 0, 0]);
  static const List<GChord> c5 = [c5_1];

  static const GChord C7p_1 = GChord("C7+", 0, [0, 3, 2, 0, 0, 0], [0, 3, 2, 0, 0, 0]);
  static const List<GChord> C7p = [C7p_1];

  static const GChord c7p_1 = GChord("c7+", 0, [0, 3, 1, 0, 0, 0], [0, 3, 1, 0, 0, 0]);
  static const GChord c7p_2 = GChord("c7+", 3, [0, 0, 5, 4, 4, 0], [0, 0, 4, 2, 3, 0]);
  static const List<GChord> c7p = [c7p_1, c7p_2];

  static const GChord Cp_1 = GChord("C+", 0, [0, 3, 2, 1, 1, 0], [0, 3, 2, 1, 1, 0]);
  static const List<GChord> Cp = [Cp_1];

  static const GChord C9p_1 = GChord("C9+", 0, [0, 3, 2, 3, 3, 4], [0, 2, 1, 3, 3, 4]);
  static const List<GChord> C9p = [C9p_1];

  static const List<List<GChord>> C_set = const [C, C0, C6, C7, C9, c, c0, c6, c7, c9, C7p, C4, C2, C5, c7p, c4, c2, c5, Cp, C9p];


  static const GChord cis_1 = GChord("cis", 4, [0, 0, 6, 6, 5, 0], [0, 0, 3, 4, 2, 0]);
  static const List<GChord> cis = [cis_1];

  static const GChord cis0_1 = GChord("cis0", 4, [0, 0, 6, 5, 5, 0], [0, 0, 4, 2, 3, 0]);
  static const List<GChord> cis0 = [cis0_1];

  static const GChord cis6_1 = GChord("cis6", 9, [0, 0, 11, 11, 0, 11], [0, 0, 2, 3, 0, 4]);
  static const List<GChord> cis6 = [cis6_1];

  static const GChord cis7_1 = GChord("cis7", 4, [0, 0, 6, 5, 6, 0], [0, 0, 3, 2, 4, 0]);
  static const List<GChord> cis7 = [cis7_1];

  static const GChord cis9_1 = GChord("cis9", 0, [0, 4, 2, 4, 4, 0], [0, 4, 2, 4, 4, 0]);
  static const List<GChord> cis9 = [cis9_1];

  static const GChord Cis_1 = GChord("Cis", 1, [0, 4, 3, 0, 2, 0], [0, 4, 3, 0, 2, 0]);
  static const GChord Cis_2 = GChord("Cis", 4, [0, 0, 6, 6, 6, 0], [0, 0, 2, 3, 4, 0]);
  static const GChord Cis_3 = GChord("Cis", 9, [0, 0, 11, 11, 10, 0], [0, 0, 3, 4, 2, 0]);
  static const List<GChord> Cis = [Cis_1, Cis_2, Cis_3];

  static const GChord Cis0_1 = GChord("Cis0", 0, [0, 4, 3, 1, 1, 1], [0, 4, 3, 1, 1, 1]);
  static const List<GChord> Cis0 = [Cis0_1];

  static const GChord Cis6_1 = GChord("Cis6", 0, [0, 0, 3, 3, 2, 4], [0, 0, 2, 3, 1, 4]);
  static const List<GChord> Cis6 = [Cis6_1];

  static const GChord Cis7_1 = GChord("Cis7", 4, [0, 0, 6, 0, 6, 0], [0, 0, 3, 0, 4, 0]);
  static const List<GChord> Cis7 = [Cis7_1];

  static const GChord Cis9_1 = GChord("Cis9", 0, [0, 0, 6, 0, 6, 0], [0, 0, 1, 0, 2, 0]);
  static const List<GChord> Cis9 = [Cis9_1];

  static const GChord Cis4_1 = GChord("Cis4", 4, [0, 0, 6, 6, 7, 0], [0, 0, 2, 3, 4, 0]);
  static const List<GChord> Cis4 = [Cis4_1];

  static const GChord cis4_1 = GChord("cis4", 4, [0, 0, 6, 6, 7, 0], [0, 0, 2, 3, 4, 0]);
  static const List<GChord> cis4 = [cis4_1];

  static const GChord Cis2_1 = GChord("Cis2", 4, [0, 0, 6, 6, 0, 0], [0, 0, 3, 4, 0, 0]);
  static const List<GChord> Cis2 = [Cis2_1];

  static const GChord cis2_1 = GChord("cis2", 4, [0, 0, 6, 6, 0, 0], [0, 0, 3, 4, 0, 0]);
  static const List<GChord> cis2 = [cis2_1];

  static const GChord Cis5_1 = GChord("Cis5", 0, [0, 4, 6, 6, 0, 0], [0, 1, 3, 4, 0, 0]);
  static const List<GChord> Cis5 = [Cis5_1];

  static const GChord cis5_1 = GChord("cis5", 0, [0, 4, 6, 6, 0, 0], [0, 1, 3, 4, 0, 0]);
  static const List<GChord> cis5 = [cis5_1];

  static const GChord Cis7p_1 = GChord("Cis7+", 0, [0, 4, 3, 1, 1, 1], [0, 4, 3, 1, 1, 1]);
  static const List<GChord> Cis7p = [Cis7p_1];

  static const GChord cis7p_1 = GChord("cis7+", 4, [0, 0, 6, 5, 5, 0], [0, 0, 4, 2, 3, 0]);
  static const List<GChord> cis7p = [cis7p_1];

  static const GChord Cisp_1 = GChord("Cis+", 1, [0, 4, 3, 2, 2, 0], [0, 4, 3, 2, 2, 0]);
  static const List<GChord> Cisp = [Cisp_1];

  static const GChord Cis9p_1 = GChord("Cis9+", 0, [0, 4, 3, 4, 4, 5], [0, 2, 1, 3, 3, 4]);
  static const List<GChord> Cis9p = [Cis9p_1];

  static const List<List<GChord>> Cis_set = [Cis, Cis0, Cis6, Cis7, Cis9, cis, cis0, cis6, cis7, cis9, Cis7p, Cis4, Cis2, Cis5, cis7p, cis4, cis2, cis5, Cisp, Cis9p];


  static const GChord d_1 = GChord("d", 0, [0, 0, 0, 2, 3, 1], [0, 0, 0, 2, 3, 1]);
  static const GChord d_2 = GChord("d", 5, [0, 0, 7, 7, 6, 0], [0, 0, 3, 4, 2, 0]);
  static const GChord d_3 = GChord("d", 10, [0, 12, 12, 0, 0, 0], [0, 3, 4, 0, 0, 0]);
  static const List<GChord> d = [d_1, d_2, d_3];

  static const GChord d0_1 = GChord("d0", 5, [0, 0, 7, 6, 6, 0], [0, 0, 4, 2, 3, 0]);
  static const List<GChord> d0 = [d0_1];

  static const GChord d6_1 = GChord("d6", 0, [0, 0, 0, 2, 0, 1], [0, 0, 0, 2, 0, 1]);
  static const List<GChord> d6 = [d6_1];

  static const GChord d7_1 = GChord("d7", 0, [0, 0, 0, 2, 1, 1], [0, 0, 0, 2, 1, 1]);
  static const GChord d7_2 = GChord("d7", 5, [0, 0, 7, 0, 6, 0], [0, 0, 3, 0, 2, 0]);
  static const List<GChord> d7 = [d7_1, d7_2];

  static const GChord d9_1 = GChord("d9", 0, [0, 0, 3, 2, 3, 0], [0, 0, 3, 2, 4, 0]);
  static const List<GChord> d9 = [d9_1];

  static const GChord D_1 = GChord("D", 0, [0, 0, 0, 2, 3, 2], [0, 0, 0, 1, 3, 2]);
  static const GChord D_2 = GChord("D", 5, [0, 0, 7, 7, 7, 0], [0, 0, 2, 3, 4, 0]);
  static const GChord D_3 = GChord("D", 10, [0, 12, 12, 11, 0, 0], [0, 3, 4, 2, 0, 0]);
  static const List<GChord> D = [D_1, D_2, D_3];

  static const GChord D0_1 = GChord("D0", 0, [0, 0, 0, 2, 2, 2], [0, 0, 0, 1, 2, 3]);
  static const List<GChord> D0 = [D0_1];

  static const GChord D6_1 = GChord("D6", 0, [0, 0, 0, 2, 0, 2], [0, 0, 0, 2, 0, 3]);
  static const List<GChord> D6 = [D6_1];

  static const GChord D7_1 = GChord("D7", 0, [0, 0, 0, 2, 1, 2], [0, 0, 0, 2, 1, 3]);
  static const GChord D7_2 = GChord("D7", 5, [0, 0, 7, 0, 7, 0], [0, 0, 3, 0, 4, 0]);
  static const List<GChord> D7 = [D7_1, D7_2];

  static const GChord D9_1 = GChord("D9", 0, [0, 0, 0, 2, 1, 0], [0, 0, 0, 2, 1, 0]);
  static const List<GChord> D9 = [D9_1];

  static const GChord D4_1 = GChord("D4", 0, [0, 0, 0, 2, 3, 3], [0, 0, 0, 1, 2, 3]);
  static const List<GChord> D4 = [D4_1];

  static const GChord d4_1 = GChord("d4", 0, [0, 0, 0, 2, 3, 3], [0, 0, 0, 1, 2, 3]);
  static const List<GChord> d4 = [d4_1];

  static const GChord D2_1 = GChord("D2", 0, [0, 0, 0, 2, 3, 0], [0, 0, 0, 2, 3, 0]);
  static const List<GChord> D2 = [D2_1];

  static const GChord d2_1 = GChord("d2", 0, [0, 0, 0, 2, 3, 0], [0, 0, 0, 2, 3, 0]);
  static const List<GChord> d2 = [d2_1];

  static const GChord D5_1 = GChord("D5", 0, [0, 0, 0, 2, 3, 0], [0, 0, 0, 2, 3, 0]);
  static const List<GChord> D5 = [D5_1];

  static const GChord d5_1 = GChord("d5", 0, [0, 0, 0, 2, 3, 0], [0, 0, 0, 2, 3, 0]);
  static const List<GChord> d5 = [d5_1];

  static const GChord D7p_1 = GChord("D7+", 0, [0, 0, 0, 2, 2, 2], [0, 0, 0, 1, 2, 3]);
  static const List<GChord> D7p = [D7p_1];

  static const GChord d7p_1 = GChord("d7+", 5, [0, 0, 7, 6, 6, 0], [0, 0, 4, 2, 3, 0]);
  static const List<GChord> d7p = [d7p_1];

  static const GChord Dp_1 = GChord("D+", 2, [0, 5, 4, 3, 3, 0], [0, 4, 3, 2, 2, 0]);
  static const List<GChord> Dp = [Dp_1];

  static const GChord D9p_1 = GChord("D9+", 0, [0, 5, 4, 5, 5, 6], [0, 2, 1, 3, 3, 4]);
  static const List<GChord> D9p = [D9p_1];

  static const List<List<GChord>> D_set = [D, D0, D6, D7, D9, d, d0, d6, d7, d9, D7p, D4, D2, D5, d7p, d4, d2, d5, Dp, D9p];


  static const GChord dis_1 = GChord("dis", 6, [0, 0, 8, 8, 7, 0], [0, 0, 3, 4, 2, 0]);
  static const GChord dis_2 = GChord("dis", 11, [0, 13, 13, 0, 0, 0], [0, 3, 4, 0, 0, 0]);
  static const List<GChord> dis = [dis_1, dis_2];

  static const GChord dis0_1 = GChord("dis0", 6, [0, 0, 8, 7, 7, 0], [0, 0, 4, 2, 3, 0]);
  static const List<GChord> dis0 = [dis0_1];

  static const GChord dis6_1 = GChord("dis6", 1, [0, 0, 0, 3, 0, 2], [0, 0, 0, 3, 0, 2]);
  static const List<GChord> dis6 = [dis6_1];

  static const GChord dis7_1 = GChord("dis7", 6, [0, 0, 8, 7, 8, 0], [0, 0, 3, 2, 4, 0]);
  static const List<GChord> dis7 = [dis7_1];

  static const GChord dis9_1 = GChord("dis9", 6, [0, 0, 8, 8, 0, 0], [0, 0, 3, 4, 0, 0]);
  static const List<GChord> dis9 = [dis9_1];

  static const GChord Dis_1 = GChord("Dis", 6, [0, 0, 8, 8, 8, 0], [0, 0, 2, 3, 4, 0]);
  static const GChord Dis_2 = GChord("Dis", 11, [0, 13, 13, 12, 0, 0], [0, 3, 4, 2, 0, 0]);
  static const List<GChord> Dis = [Dis_1, Dis_2];

  static const GChord Dis0_1 = GChord("Dis0", 0, [0, 0, 1, 3, 3, 3], [0, 0, 1, 2, 3, 4]);
  static const List<GChord> Dis0 = [Dis0_1];

  static const GChord Dis6_1 = GChord("Dis6", 0, [0, 0, 1, 3, 1, 3], [0, 0, 1, 3, 1, 4]);
  static const List<GChord> Dis6 = [Dis6_1];

  static const GChord Dis7_1 = GChord("Dis7", 0, [0, 0, 8, 0, 8, 0], [0, 0, 1, 0, 2, 0]);
  static const List<GChord> Dis7 = [Dis7_1];

  static const GChord Dis9_1 = GChord("Dis9", 0, [0, 0, 1, 0, 2, 1], [0, 0, 1, 0, 3, 2]);
  static const List<GChord> Dis9 = [Dis9_1];

  static const GChord Dis4_1 = GChord("Dis4", 6, [0, 0, 8, 8, 9, 0], [0, 0, 2, 3, 4, 0]);
  static const List<GChord> Dis4 = [Dis4_1];

  static const GChord dis4_1 = GChord("dis4", 6, [0, 0, 8, 8, 9, 0], [0, 0, 2, 3, 4, 0]);
  static const List<GChord> dis4 = [dis4_1];

  static const GChord Dis2_1 = GChord("Dis2", 6, [0, 0, 8, 8, 0, 0], [0, 0, 3, 4, 0, 0]);
  static const List<GChord> Dis2 = [Dis2_1];

  static const GChord dis2_1 = GChord("dis2", 6, [0, 0, 8, 8, 0, 0], [0, 0, 3, 4, 0, 0]);
  static const List<GChord> dis2 = [dis2_1];

  static const GChord Dis5_1 = GChord("Dis5", 0, [0, 6, 8, 8, 0, 0], [0, 1, 3, 4, 0, 0]);
  static const List<GChord> Dis5 = [Dis5_1];

  static const GChord dis5_1 = GChord("dis5", 0, [0, 6, 8, 8, 0, 0], [0, 1, 3, 4, 0, 0]);
  static const List<GChord> dis5 = [dis5_1];

  static const GChord Dis7p_1 = GChord("Dis7+", 0, [0, 0, 1, 3, 3, 3], [0, 0, 1, 2, 3, 4]);
  static const List<GChord> Dis7p = [Dis7p_1];

  static const GChord dis7p_1 = GChord("dis7+", 6, [0, 0, 8, 7, 7, 0], [0, 0, 4, 2, 3, 0]);
  static const List<GChord> dis7p = [dis7p_1];

  static const GChord Disp_1 = GChord("Dis+", 3, [0, 6, 5, 4, 4, 0], [0, 4, 3, 2, 2, 0]);
  static const List<GChord> Disp = [Disp_1];

  static const GChord Dis9p_1 = GChord("Dis9+", 0, [0, 6, 5, 6, 6, 7], [0, 2, 1, 3, 3, 4]);
  static const List<GChord> Dis9p = [Dis9p_1];

  static const List<List<GChord>> Dis_set = [Dis, Dis0, Dis6, Dis7, Dis9, dis, dis0, dis6, dis7, dis9, Dis7p, Dis4, Dis2, Dis5, dis7p, dis4, dis2, dis5, Disp, Dis9p];

  static const GChord e_1 = GChord("e", 0, [0, 2, 2, 0, 0, 0], [0, 2, 3, 0, 0, 0]);
  static const GChord e_2 = GChord("e", 7, [0, 0, 9, 9, 8, 0], [0, 0, 3, 4, 2, 0]);
  static const List<GChord> e = [e_1, e_2];

  static const GChord e0_1 = GChord("e0", 0, [0, 2, 1, 0, 0, 0], [0, 2, 1, 0, 0, 0]);
  static const List<GChord> e0 = [e0_1];

  static const GChord e6_1 = GChord("e6", 0, [0, 2, 2, 0, 2, 0], [0, 1, 2, 0, 3, 0]);
  static const List<GChord> e6 = [e6_1];

  static const GChord e7_1 = GChord("e7", 0, [0, 2, 0, 0, 0, 0], [0, 2, 0, 0, 0, 0]);
  static const List<GChord> e7 = [e7_1];

  static const GChord e9_1 = GChord("e9", 0, [0, 2, 4, 0, 0, 0], [0, 2, 4, 0, 0, 0]);
  static const List<GChord> e9 = [e9_1];

  static const GChord E_1 = GChord("E", 0, [0, 2, 2, 1, 0, 0], [0, 2, 3, 1, 0, 0]);
  static const GChord E_2 = GChord("E", 7, [0, 0, 9, 9, 9, 0], [0, 0, 2, 3, 4, 0]);
  static const List<GChord> E = [E_1, E_2];

  static const GChord E0_1 = GChord("E0", 0, [0, 2, 1, 1, 0, 0], [0, 3, 1, 2, 0, 0]);
  static const List<GChord> E0 = [E0_1];

  static const GChord E6_1 = GChord("E6", 0, [0, 2, 2, 1, 2, 0], [0, 2, 3, 1, 4, 0]);
  static const List<GChord> E6 = [E6_1];

  static const GChord E7_1 = GChord("E7", 0, [0, 2, 0, 1, 0, 0], [0, 2, 0, 1, 0, 0]);
  static const List<GChord> E7 = [E7_1];

  static const GChord E9_1 = GChord("E9", 0, [0, 2, 0, 1, 0, 2], [0, 2, 0, 1, 0, 3]);
  static const List<GChord> E9 = [E9_1];

  static const GChord E4_1 = GChord("E4", 0, [0, 2, 2, 2, 0, 0], [0, 2, 3, 4, 0, 0]);
  static const List<GChord> E4 = [E4_1];

  static const GChord e4_1 = GChord("e4", 0, [0, 2, 2, 2, 0, 0], [0, 2, 3, 4, 0, 0]);
  static const List<GChord> e4 = [e4_1];

  static const GChord E2_1 = GChord("E2", 0, [0, 2, 4, 4, 0, 0], [0, 2, 3, 4, 0, 0]);
  static const List<GChord> E2 = [E2_1];

  static const GChord e2_1 = GChord("e2", 0, [0, 2, 4, 4, 0, 0], [0, 2, 3, 4, 0, 0]);
  static const List<GChord> e2 = [e2_1];

  static const GChord E5_1 = GChord("E5", 0, [0, 2, 2, 0, 0, 0], [0, 2, 3, 0, 0, 0]);
  static const List<GChord> E5 = [E5_1];

  static const GChord e5_1 = GChord("e5", 0, [0, 2, 2, 0, 0, 0], [0, 2, 3, 0, 0, 0]);
  static const List<GChord> e5 = [e5_1];

  static const GChord E7p_1 = GChord("E7+", 0, [0, 2, 1, 1, 0, 0], [0, 3, 1, 2, 0, 0]);
  static const List<GChord> E7p = [E7p_1];

  static const GChord e7p_1 = GChord("e7+", 0, [0, 2, 1, 0, 0, 0], [0, 2, 1, 0, 0, 0]);
  static const List<GChord> e7p = [e7p_1];

  static const GChord Ep_1 = GChord("E+", 0, [0, 3, 2, 1, 1, 0], [0, 4, 3, 1, 2, 0]);
  static const List<GChord> Ep = [Ep_1];

  static const GChord E9p_1 = GChord("E9+", 0, [0, 7, 6, 7, 7, 8], [0, 2, 1, 3, 3, 4]);
  static const List<GChord> E9p = [E9p_1];

  static const List<List<GChord>> E_set = [E, E0, E6, E7, E9, e, e0, e6, e7, e9, E7p, E4, E2, E5, e7p, e4, e2, e5, Ep, E9p];


  static const GChord f_1 = GChord("f", 1, [0, 3, 3, 0, 0, 0], [0, 3, 4, 0, 0, 0]);
  static const GChord f_2 = GChord("f", 8, [0, 0, 10, 10, 9, 0], [0, 0, 3, 4, 2, 0]);
  static const List<GChord> f = [f_1, f_2];

  static const GChord f0_1 = GChord("f0", 1, [0, 3, 2, 0, 0, 0], [0, 3, 2, 0, 0, 0]);
  static const List<GChord> f0 = [f0_1];

  static const GChord f6_1 = GChord("f6", 1, [0, 3, 3, 0, 3, 0], [0, 2, 3, 0, 4, 0]);
  static const List<GChord> f6 = [f6_1];

  static const GChord f7_1 = GChord("f7", 1, [0, 3, 0, 0, 0, 0], [0, 3, 0, 0, 0, 0]);
  static const List<GChord> f7 = [f7_1];

  static const GChord f9_1 = GChord("f9", 1, [0, 3, 3, 0, 0, 3], [0, 2, 3, 0, 0, 4]);
  static const List<GChord> f9 = [f9_1];

  static const GChord F_1 = GChord("F", 1, [0, 3, 3, 2, 0, 0], [0, 3, 4, 2, 0, 0]);
  static const GChord F_2 = GChord("F", 8, [0, 0, 10, 10, 10, 0], [0, 0, 2, 3, 4, 0]);
  static const List<GChord> F = [F_1, F_2];

  static const GChord F0_1 = GChord("F0", 0, [0, 0, 3, 2, 1, 0], [0, 0, 3, 2, 1, 0]);
  static const GChord F0_2 = GChord("F0", 0, [1, 0, 2, 2, 1, 0], [1, 0, 3, 4, 2, 0]);
  static const List<GChord> F0 = [F0_1, F0_2];

  static const GChord F6_1 = GChord("F6", 0, [0, 0, 3, 2, 3, 1], [0, 0, 3, 2, 4, 1]);
  static const List<GChord> F6 = [F6_1];

  static const GChord F7_1 = GChord("F7", 1, [0, 3, 0, 2, 0, 0], [0, 3, 0, 2, 0, 0]);
  static const List<GChord> F7 = [F7_1];

  static const GChord F9_1 = GChord("F9", 1, [0, 3, 0, 2, 0, 3], [0, 3, 0, 2, 0, 4]);
  static const List<GChord> F9 = [F9_1];

  static const GChord F4_1 = GChord("F4", 1, [0, 3, 3, 3, 0, 0], [0, 2, 3, 4, 0, 0]);
  static const List<GChord> F4 = [F4_1];

  static const GChord f4_1 = GChord("f4", 1, [0, 3, 3, 3, 0, 0], [0, 2, 3, 4, 0, 0]);
  static const List<GChord> f4 = [f4_1];

  static const GChord F2_1 = GChord("F2", 0, [0, 0, 3, 5, 6, 3], [0, 0, 1, 3, 4, 1]);
  static const List<GChord> F2 = [F2_1];

  static const GChord f2_1 = GChord("f2", 0, [0, 0, 3, 5, 6, 3], [0, 0, 1, 3, 4, 1]);
  static const List<GChord> f2 = [f2_1];

  static const GChord F5_1 = GChord("F5", 0, [1, 3, 3, 0, 0, 0], [1, 3, 4, 0, 0, 0]);
  static const List<GChord> F5 = [F5_1];

  static const GChord f5_1 = GChord("f5", 0, [1, 3, 3, 0, 0, 0], [1, 3, 4, 0, 0, 0]);
  static const List<GChord> f5 = [f5_1];

  static const GChord F7p_1 = GChord("F7+", 0, [0, 0, 3, 2, 1, 0], [0, 0, 3, 2, 1, 0]);
  static const GChord F7p_2 = GChord("F7+", 0, [1, 0, 2, 2, 1, 0], [1, 0, 3, 4, 2, 0]);
  static const List<GChord> F7p = [F7p_1, F7p_2];

  static const GChord f7p_1 = GChord("f7+", 1, [0, 3, 2, 0, 0, 0], [0, 3, 2, 0, 0, 0]);
  static const List<GChord> f7p = [f7p_1];

  static const GChord Fp_1 = GChord("F+", 1, [0, 4, 3, 2, 2, 0], [0, 4, 3, 2, 2, 0]);
  static const List<GChord> Fp = [Fp_1];

  static const GChord F9p_1 = GChord("F9+", 0, [0, 8, 7, 8, 8, 9], [0, 2, 1, 3, 3, 4]);
  static const List<GChord> F9p = [F9p_1];

  static const List<List<GChord>> F_set = [F, F0, F6, F7, F9, f, f0, f6, f7, f9, F7p, F4, F2, F5, f7p, f4, f2, f5, Fp, F9p];


  static const GChord fis_1 = GChord("fis", 2, [0, 4, 4, 0, 0, 0], [0, 3, 4, 0, 0, 0]);
  static const GChord fis_2 = GChord("fis", 9, [0, 0, 11, 11, 10, 0], [0, 0, 3, 4, 2, 0]);
  static const List<GChord> fis = [fis_1, fis_2];

  static const GChord fis0_1 = GChord("fis0", 2, [0, 4, 3, 0, 0, 0], [0, 3, 2, 0, 0, 0]);
  static const List<GChord> fis0 = [fis0_1];

  static const GChord fis6_1 = GChord("fis6", 2, [0, 4, 4, 0, 4, 0], [0, 2, 3, 0, 4, 0]);
  static const List<GChord> fis6 = [fis6_1];

  static const GChord fis7_1 = GChord("fis7", 2, [0, 4, 0, 0, 0, 0], [0, 3, 0, 0, 0, 0]);
  static const List<GChord> fis7 = [fis7_1];

  static const GChord fis9_1 = GChord("fis9", 2, [0, 4, 4, 0, 0, 4], [0, 2, 3, 0, 0, 4]);
  static const List<GChord> fis9 = [fis9_1];

  static const GChord Fis_1 = GChord("Fis", 2, [0, 4, 4, 3, 0, 0], [0, 3, 4, 2, 0, 0]);
  static const GChord Fis_2 = GChord("Fis", 9, [0, 0, 11, 11, 11, 0], [0, 0, 2, 3, 4, 0]);
  static const List<GChord> Fis = [Fis_1, Fis_2];

  static const GChord Fis0_1 = GChord("Fis0", 0, [2, 0, 3, 3, 2, 0], [1, 0, 3, 4, 2, 0]);
  static const List<GChord> Fis0 = [Fis0_1];

  static const GChord Fis6_1 = GChord("Fis6", 0, [2, 0, 1, 3, 2, 0], [2, 0, 1, 4, 3, 0]);
  static const List<GChord> Fis6 = [Fis6_1];

  static const GChord Fis7_1 = GChord("Fis7", 2, [0, 4, 0, 3, 0, 0], [0, 3, 0, 2, 0, 0]);
  static const List<GChord> Fis7 = [Fis7_1];

  static const GChord Fis9_1 = GChord("Fis9", 0, [0, 0, 4, 3, 5, 4], [0, 0, 2, 1, 4, 3]);
  static const List<GChord> Fis9 = [Fis9_1];

  static const GChord Fis4_1 = GChord("Fis4", 2, [0, 4, 4, 4, 0, 0], [0, 2, 3, 4, 0, 0]);
  static const List<GChord> Fis4 = [Fis4_1];

  static const GChord fis4_1 = GChord("fis4", 2, [0, 4, 4, 4, 0, 0], [0, 2, 3, 4, 0, 0]);
  static const List<GChord> fis4 = [fis4_1];

  static const GChord Fis2_1 = GChord("Fis2", 0, [0, 0, 4, 6, 7, 4], [0, 0, 1, 3, 4, 1]);
  static const List<GChord> Fis2 = [Fis2_1];

  static const GChord fis2_1 = GChord("fis2", 0, [0, 0, 4, 6, 7, 4], [0, 0, 1, 3, 4, 1]);
  static const List<GChord> fis2 = [fis2_1];

  static const GChord Fis5_1 = GChord("Fis5", 0, [2, 4, 4, 0, 0, 0], [1, 3, 4, 0, 0, 0]);
  static const List<GChord> Fis5 = [Fis5_1];

  static const GChord fis5_1 = GChord("fis5", 0, [2, 4, 4, 0, 0, 0], [1, 3, 4, 0, 0, 0]);
  static const List<GChord> fis5 = [fis5_1];

  static const GChord Fis7p_1 = GChord("Fis7+", 0, [2, 0, 3, 3, 2, 0], [1, 0, 3, 4, 2, 0]);
  static const List<GChord> Fis7p = [Fis7p_1];

  static const GChord fis7p_1 = GChord("fis7+", 2, [0, 4, 3, 0, 0, 0], [0, 3, 2, 0, 0, 0]);
  static const List<GChord> fis7p = [fis7p_1];

  static const GChord Fisp_1 = GChord("Fis+", 2, [0, 5, 4, 3, 3, 0], [0, 4, 3, 2, 2, 0]);
  static const List<GChord> Fisp = [Fisp_1];

  static const GChord Fis9p_1 = GChord("Fis9+", 0, [0, 9, 8, 9, 9, 10], [0, 2, 1, 3, 3, 4]);
  static const List<GChord> Fis9p = [Fis9p_1];

  static const List<List<GChord>> Fis_set = [Fis, Fis0, Fis6, Fis7, Fis9, fis, fis0, fis6, fis7, fis9, Fis7p, Fis4, Fis2, Fis5, fis7p, fis4, fis2, fis5, Fisp, Fis9p];


  static const GChord g_1 = GChord("g", 3, [0, 5, 5, 0, 0, 0], [0, 3, 4, 0, 0, 0]);
  static const GChord g_2 = GChord("g", 10, [0, 0, 12, 12, 11, 0], [0, 0, 3, 4, 2, 0]);
  static const List<GChord> g = [g_1, g_2];

  static const GChord g0_1 = GChord("g0", 3, [0, 5, 4, 0, 0, 0], [0, 3, 2, 0, 0, 0]);
  static const List<GChord> g0 = [g0_1];

  static const GChord g6_1 = GChord("g6", 3, [0, 5, 5, 0, 5, 0], [0, 2, 3, 0, 4, 0]);
  static const List<GChord> g6 = [g6_1];

  static const GChord g7_1 = GChord("g7", 3, [0, 5, 0, 0, 0, 0], [0, 3, 0, 0, 0, 0]);
  static const List<GChord> g7 = [g7_1];

  static const GChord g9_1 = GChord("g9", 3, [0, 5, 5, 0, 0, 5], [0, 2, 3, 0, 0, 4]);
  static const List<GChord> g9 = [g9_1];

  static const GChord G_1 = GChord("G", 0, [3, 2, 0, 0, 3, 3], [2, 1, 0, 0, 3, 4]);
  static const GChord G_2 = GChord("G", 3, [0, 5, 5, 4, 0, 0], [0, 3, 4, 2, 0, 0]);
  static const GChord G_3 = GChord("G", 10, [0, 0, 12, 12, 12, 0], [0, 0, 2, 3, 4, 0]);
  static const List<GChord> G = [G_1, G_2, G_3];

  static const GChord G0_1 = GChord("G0", 0, [3, 2, 0, 0, 0, 2], [3, 1, 0, 0, 0, 2]);
  static const List<GChord> G0 = [G0_1];

  static const GChord G6_1 = GChord("G6", 0, [3, 2, 0, 0, 3, 0], [3, 2, 0, 0, 4, 0]);
  static const List<GChord> G6 = [G6_1];

  static const GChord G7_1 = GChord("G7", 0, [3, 2, 0, 0, 0, 1], [3, 2, 0, 0, 0, 1]);
  static const GChord G7_2 = GChord("G7", 3, [0, 5, 0, 4, 0, 0], [0, 3, 0, 2, 0, 0]);
  static const List<GChord> G7 = [G7_1, G7_2];

  static const GChord G9_1 = GChord("G9", 0, [3, 0, 0, 2, 0, 1], [3, 0, 0, 2, 0, 1]);
  static const List<GChord> G9 = [G9_1];

  static const GChord G4_1 = GChord("G4", 0, [3, 3, 0, 0, 1, 3], [2, 3, 0, 0, 1, 4]);
  static const List<GChord> G4 = [G4_1];

  static const GChord g4_1 = GChord("g4", 0, [3, 3, 0, 0, 1, 3], [2, 3, 0, 0, 1, 4]);
  static const List<GChord> g4 = [g4_1];

  static const GChord G2_1 = GChord("G2", 0, [3, 0, 0, 0, 3, 3], [1, 0, 0, 0, 2, 3]);
  static const List<GChord> G2 = [G2_1];

  static const GChord g2_1 = GChord("g2", 0, [3, 0, 0, 0, 3, 3], [1, 0, 0, 0, 2, 3]);
  static const List<GChord> g2 = [g2_1];

  static const GChord G5_1 = GChord("G5", 0, [3, 5, 5, 0, 0, 0], [1, 3, 4, 0, 0, 0]);
  static const List<GChord> G5 = [G5_1];

  static const GChord g5_1 = GChord("g5", 0, [3, 5, 5, 0, 0, 0], [1, 3, 4, 0, 0, 0]);
  static const List<GChord> g5 = [g5_1];

  static const GChord G7p_1 = GChord("G7+", 0, [3, 2, 0, 0, 0, 2], [3, 1, 0, 0, 0, 2]);
  static const List<GChord> G7p = [G7p_1];

  static const GChord g7p_1 = GChord("g7+", 3, [0, 5, 4, 0, 0, 0], [0, 3, 2, 0, 0, 0]);
  static const List<GChord> g7p = [g7p_1];

  static const GChord Gp_1 = GChord("G+", 3, [0, 6, 5, 4, 4, 0], [0, 4, 3, 2, 2, 0]);
  static const List<GChord> Gp = [Gp_1];

  static const GChord G9p_1 = GChord("G9+", 0, [0, 10, 9, 10, 10, 11], [0, 2, 1, 3, 3, 4]);
  static const List<GChord> G9p = [G9p_1];

  static const List<List<GChord>> G_set = [G, G0, G6, G7, G9, g, g0, g6, g7, g9, G7p, G4, G2, G5, g7p, g4, g2, g5, Gp, G9p];


  static const GChord gis_1 = GChord("gis", 4, [0, 6, 6, 0, 0, 0], [0, 3, 4, 0, 0, 0]);
  static const List<GChord> gis = [gis_1];

  static const GChord gis0_1 = GChord("gis0", 4, [0, 6, 5, 0, 0, 0], [0, 3, 2, 0, 0, 0]);
  static const List<GChord> gis0 = [gis0_1];

  static const GChord gis6_1 = GChord("gis6", 4, [0, 6, 6, 0, 6, 0], [0, 2, 3, 0, 4, 0]);
  static const List<GChord> gis6 = [gis6_1];

  static const GChord gis7_1 = GChord("gis7", 4, [0, 6, 0, 0, 0, 0], [0, 3, 0, 0, 0, 0]);
  static const List<GChord> gis7 = [gis7_1];

  static const GChord gis9_1 = GChord("gis9", 4, [0, 6, 6, 0, 0, 6], [0, 2, 3, 0, 0, 4]);
  static const List<GChord> gis9 = [gis9_1];

  static const GChord Gis_1 = GChord("Gis", 4, [0, 6, 6, 5, 0, 0], [0, 3, 4, 2, 0, 0]);
  static const List<GChord> Gis = [Gis_1];

  static const GChord Gis0_1 = GChord("Gis0", 0, [0, 0, 1, 1, 1, 3], [0, 0, 1, 2, 3, 4]);
  static const List<GChord> Gis0 = [Gis0_1];

  static const GChord Gis6_1 = GChord("Gis6", 0, [0, 0, 1, 1, 1, 1], [0, 0, 1, 1, 1, 1]);
  static const List<GChord> Gis6 = [Gis6_1];

  static const GChord Gis7_1 = GChord("Gis7", 4, [0, 6, 0, 5, 0, 0], [0, 3, 0, 2, 0, 0]);
  static const List<GChord> Gis7 = [Gis7_1];

  static const GChord Gis9_1 = GChord("Gis9", 0, [4, 0, 4, 3, 1, 0], [3, 0, 4, 2, 1, 0]);
  static const List<GChord> Gis9 = [Gis9_1];

  static const GChord Gis4_1 = GChord("Gis4", 4, [0, 6, 6, 6, 0, 0], [0, 2, 3, 4, 0, 0]);
  static const List<GChord> Gis4 = [Gis4_1];

  static const GChord gis4_1 = GChord("gis4", 4, [0, 6, 6, 6, 0, 0], [0, 2, 3, 4, 0, 0]);
  static const List<GChord> gis4 = [gis4_1];

  static const GChord Gis2_1 = GChord("Gis2", 0, [0, 0, 6, 8, 9, 6], [0, 0, 1, 3, 4, 1]);
  static const List<GChord> Gis2 = [Gis2_1];

  static const GChord gis2_1 = GChord("gis2", 0, [0, 0, 6, 8, 9, 6], [0, 0, 1, 3, 4, 1]);
  static const List<GChord> gis2 = [gis2_1];

  static const GChord Gis5_1 = GChord("Gis5", 0, [4, 6, 6, 0, 0, 0], [1, 3, 4, 0, 0, 0]);
  static const List<GChord> Gis5 = [Gis5_1];

  static const GChord gis5_1 = GChord("gis5", 0, [4, 6, 6, 0, 0, 0], [1, 3, 4, 0, 0, 0]);
  static const List<GChord> gis5 = [gis5_1];

  static const GChord Gis7p_1 = GChord("Gis7+", 0, [0, 0, 1, 1, 1, 3], [0, 0, 1, 2, 3, 4]);
  static const List<GChord> Gis7p = [Gis7p_1];

  static const GChord gis7p_1 = GChord("gis7+", 4, [0, 6, 5, 0, 0, 0], [0, 3, 2, 0, 0, 0]);
  static const List<GChord> gis7p = [gis7p_1];

  static const GChord Gisp_1 = GChord("Gis+", 4, [0, 7, 6, 5, 5, 0], [0, 4, 3, 2, 2, 0]);
  static const List<GChord> Gisp = [Gisp_1];

  static const GChord Gis9p_1 = GChord("Gis9+", 0, [0, 11, 10, 11, 11, 12], [0, 2, 1, 2, 2, 3]);
  static const List<GChord> Gis9p = [Gis9p_1];

  static const List<List<GChord>> Gis_set = [Gis, Gis0, Gis6, Gis7, Gis9, gis, gis0, gis6, gis7, gis9, Gis7p, Gis4, Gis2, Gis5, gis7p, gis4, gis2, gis5, Gisp, Gis9p];


  static const GChord a_1 = GChord("a", 0, [0, 0, 2, 2, 1, 0], [0, 0, 2, 3, 1, 0]);
  static const GChord a_2 = GChord("a", 5, [0, 7, 7, 0, 0, 0], [0, 3, 4, 0, 0, 0]);
  static const List<GChord> a = [a_1, a_2];

  static const GChord a0_1 = GChord("a0", 0, [0, 0, 2, 1, 1, 0], [0, 0, 3, 1, 2, 0]);
  static const GChord a0_2 = GChord("a0", 5, [0, 7, 6, 0, 0, 0], [0, 3, 2, 0, 0, 0]);
  static const List<GChord> a0 = [a0_1, a0_2];

  static const GChord a6_1 = GChord("a6", 0, [0, 0, 2, 2, 1, 2], [0, 0, 2, 3, 1, 4]);
  static const List<GChord> a6 = [a6_1];

  static const GChord a7_1 = GChord("a7", 0, [0, 0, 2, 0, 1, 0], [0, 0, 2, 0, 1, 0]);
  static const GChord a7_2 = GChord("a7", 5, [0, 7, 0, 0, 0, 0], [0, 3, 0, 0, 0, 0]);
  static const List<GChord> a7 = [a7_1, a7_2];

  static const GChord a9_1 = GChord("a9", 0, [0, 0, 2, 2, 0, 0], [0, 0, 2, 3, 0, 0]);
  static const List<GChord> a9 = [a9_1];

  static const GChord A_1 = GChord("A", 0, [0, 0, 2, 2, 2, 0], [0, 0, 1, 2, 3, 0]);
  static const GChord A_2 = GChord("A", 5, [0, 7, 7, 6, 0, 0], [0, 3, 4, 2, 0, 0]);
  static const List<GChord> A = [A_1, A_2];

  static const GChord A0_1 = GChord("A0", 0, [0, 0, 2, 1, 2, 0], [0, 0, 2, 1, 3, 0]);
  static const List<GChord> A0 = [A0_1];

  static const GChord A6_1 = GChord("A6", 0, [0, 0, 2, 2, 2, 2], [0, 0, 1, 1, 1, 1]);
  static const List<GChord> A6 = [A6_1];

  static const GChord A7_1 = GChord("A7", 0, [0, 0, 2, 0, 2, 0], [0, 0, 2, 0, 3, 0]);
  static const GChord A7_2 = GChord("A7", 5, [0, 7, 0, 6, 0, 0], [0, 3, 0, 2, 0, 0]);
  static const List<GChord> A7 = [A7_1, A7_2];

  static const GChord A9_1 = GChord("A9", 0, [0, 0, 2, 4, 2, 3], [0, 0, 1, 3, 1, 2]);
  static const List<GChord> A9 = [A9_1];

  static const GChord A4_1 = GChord("A4", 0, [0, 0, 2, 2, 3, 0], [0, 0, 1, 2, 3, 0]);
  static const List<GChord> A4 = [A4_1];

  static const GChord a4_1 = GChord("a4", 0, [0, 0, 2, 2, 3, 0], [0, 0, 1, 2, 3, 0]);
  static const List<GChord> a4 = [a4_1];

  static const GChord A2_1 = GChord("A2", 0, [0, 0, 2, 2, 0, 0], [0, 0, 2, 3, 0, 0]);
  static const List<GChord> A2 = [A2_1];

  static const GChord a2_1 = GChord("a2", 0, [0, 0, 2, 2, 0, 0], [0, 0, 2, 3, 0, 0]);
  static const List<GChord> a2 = [a2_1];

  static const GChord A5_1 = GChord("A5", 0, [0, 0, 2, 2, 0, 0], [0, 0, 2, 3, 0, 0]);
  static const List<GChord> A5 = [A5_1];

  static const GChord a5_1 = GChord("a5", 0, [0, 0, 2, 2, 0, 0], [0, 0, 2, 3, 0, 0]);
  static const List<GChord> a5 = [a5_1];

  static const GChord A7p_1 = GChord("A7+", 0, [0, 0, 2, 1, 2, 0], [0, 0, 2, 1, 3, 0]);
  static const List<GChord> A7p = [A7p_1];

  static const GChord a7p_1 = GChord("a7+", 0, [0, 0, 2, 1, 1, 0], [0, 0, 3, 1, 2, 0]);
  static const GChord a7p_2 = GChord("a7+", 5, [0, 7, 6, 0, 0, 0], [0, 3, 2, 0, 0, 0]);
  static const List<GChord> a7p = [a7p_1, a7p_2];

  static const GChord Ap_1 = GChord("A+", 5, [0, 8, 7, 6, 6, 0], [0, 4, 3, 2, 2, 0]);
  static const List<GChord> Ap = [Ap_1];

  static const GChord A9p_1 = GChord("A9+", 0, [0, 12, 11, 12, 12, 13], [0, 2, 1, 2, 2, 3]);
  static const List<GChord> A9p = [A9p_1];

  static const List<List<GChord>> A_set = [A, A0, A6, A7, A9, a, a0, a6, a7, a9, A7p, A4, A2, A5, a7p, a4, a2, a5, Ap, A9p];


  static const GChord b_1 = GChord("b", 1, [0, 0, 3, 3, 2, 0], [0, 0, 3, 4, 2, 0]);
  static const GChord b_2 = GChord("b", 6, [0, 8, 8, 0, 0, 0], [0, 3, 4, 0, 0, 0]);
  static const List<GChord> b = [b_1, b_2];

  static const GChord b0_1 = GChord("b0", 1, [0, 0, 3, 2, 2, 0], [0, 0, 4, 2, 3, 0]);
  static const GChord b0_2 = GChord("b0", 6, [0, 8, 7, 0, 0, 0], [0, 3, 2, 0, 0, 0]);
  static const List<GChord> b0 = [b0_1, b0_2];

  static const GChord b6_1 = GChord("b6", 1, [0, 3, 3, 0, 3, 0], [0, 2, 3, 0, 4, 0]);
  static const List<GChord> b6 = [b6_1];

  static const GChord b7_1 = GChord("b7", 1, [0, 0, 3, 0, 2, 0], [0, 0, 3, 0, 2, 0]);
  static const List<GChord> b7 = [b7_1];

  static const GChord b9_1 = GChord("b9", 1, [0, 0, 3, 3, 0, 0], [0, 0, 3, 4, 0, 0]);
  static const List<GChord> b9 = [b9_1];

  static const GChord B_1 = GChord("B", 1, [0, 0, 3, 3, 3, 0], [0, 0, 2, 3, 4, 0]);
  static const GChord B_2 = GChord("B", 6, [0, 8, 8, 7, 0, 0], [0, 3, 4, 2, 0, 0]);
  static const List<GChord> B = [B_1, B_2];

  static const GChord B0_1 = GChord("B0", 1, [0, 0, 3, 2, 3, 0], [0, 0, 3, 2, 4, 0]);
  static const List<GChord> B0 = [B0_1];

  static const GChord B6_1 = GChord("B6", 0, [0, 1, 3, 3, 3, 3], [0, 1, 3, 3, 3, 3]);
  static const List<GChord> B6 = [B6_1];

  static const GChord B7_1 = GChord("B7", 1, [0, 0, 3, 0, 3, 0], [0, 0, 3, 0, 4, 0]);
  static const GChord B7_2 = GChord("B7", 6, [0, 8, 0, 7, 0, 0], [0, 3, 0, 2, 0, 0]);
  static const List<GChord> B7 = [B7_1, B7_2];

  static const GChord B9_1 = GChord("B9", 0, [0, 1, 0, 1, 1, 1], [0, 1, 0, 2, 3, 4]);
  static const List<GChord> B9 = [B9_1];

  static const GChord B4_1 = GChord("B4", 1, [0, 0, 3, 3, 4, 0], [0, 0, 2, 3, 4, 0]);
  static const List<GChord> B4 = [B4_1];

  static const GChord b4_1 = GChord("b4", 1, [0, 0, 3, 3, 4, 0], [0, 0, 2, 3, 4, 0]);
  static const List<GChord> b4 = [b4_1];

  static const GChord B2_1 = GChord("B2", 1, [0, 0, 3, 3, 0, 0], [0, 0, 3, 4, 0, 0]);
  static const List<GChord> B2 = [B2_1];

  static const GChord b2_1 = GChord("b2", 1, [0, 0, 3, 3, 0, 0], [0, 0, 3, 4, 0, 0]);
  static const List<GChord> b2 = [b2_1];

  static const GChord B5_1 = GChord("B5", 0, [0, 1, 3, 3, 0, 0], [0, 1, 3, 4, 0, 0]);
  static const List<GChord> B5 = [B5_1];

  static const GChord b5_1 = GChord("b5", 0, [0, 1, 3, 3, 0, 0], [0, 1, 3, 4, 0, 0]);
  static const List<GChord> b5 = [b5_1];

  static const GChord B7p_1 = GChord("B7+", 1, [0, 0, 3, 2, 3, 0], [0, 0, 3, 2, 4, 0]);
  static const List<GChord> B7p = [B7p_1];

  static const GChord b7p_1 = GChord("b7+", 1, [0, 0, 3, 2, 2, 0], [0, 0, 4, 2, 3, 0]);
  static const GChord b7p_2 = GChord("b7+", 6, [0, 8, 7, 0, 0, 0], [0, 3, 2, 0, 0, 0]);
  static const List<GChord> b7p = [b7p_1, b7p_2];

  static const GChord Bp_1 = GChord("B+", 6, [0, 9, 8, 7, 7, 0], [0, 4, 3, 2, 2, 0]);
  static const List<GChord> Bp = [Bp_1];

  static const GChord B9p_1 = GChord("B9+", 0, [0, 1, 0, 1, 1, 2], [0, 1, 0, 2, 3, 4]);
  static const List<GChord> B9p = [B9p_1];

  static const List<List<GChord>> B_set = [B, B0, B6, B7, B9, b, b0, b6, b7, b9, B7p, B4, B2, B5, b7p, b4, b2, b5, Bp, B9p];


  static const GChord h_1 = GChord("h", 2, [0, 0, 4, 4, 3, 0], [0, 0, 3, 4, 2, 0]);
  static const GChord h_2 = GChord("h", 7, [0, 9, 9, 0, 0, 0], [0, 3, 4, 0, 0, 0]);
  static const List<GChord> h = [h_1, h_2];

  static const GChord h0_1 = GChord("h0", 2, [0, 0, 4, 3, 3, 0], [0, 0, 4, 2, 3, 0]);
  static const GChord h0_2 = GChord("h0", 7, [0, 9, 8, 0, 0, 0], [0, 3, 2, 0, 0, 0]);
  static const List<GChord> h0 = [h0_1, h0_2];

  static const GChord h6_1 = GChord("h6", 7, [0, 9, 9, 0, 9, 0], [0, 2, 3, 0, 4, 0]);
  static const List<GChord> h6 = [h6_1];

  static const GChord h7_1 = GChord("h7", 2, [0, 0, 4, 0, 3, 0], [0, 0, 3, 0, 2, 0]);
  static const GChord h7_2 = GChord("h7", 7, [0, 9, 0, 0, 0, 0], [0, 3, 0, 0, 0, 0]);
  static const List<GChord> h7 = [h7_1, h7_2];

  static const GChord h9_1 = GChord("h9", 0, [0, 2, 0, 2, 2, 2], [0, 1, 0, 2, 3, 4]);
  static const List<GChord> h9 = [h9_1];

  static const GChord H_1 = GChord("H", 2, [0, 0, 4, 4, 4, 0], [0, 0, 2, 3, 4, 0]);
  static const GChord H_2 = GChord("H", 7, [0, 9, 9, 8, 0, 0], [0, 3, 4, 2, 0, 0]);
  static const List<GChord> H = [H_1, H_2];

  static const GChord H0_1 = const GChord("H0", 0, [0, 2, 4, 3, 4, 2], [0, 1, 3, 2, 4, 1]);
  static const List<GChord> H0 = const [H0_1];

  static const GChord H6_1 = const GChord("H6", 0, [2, 2, 1, 1, 0, 0], [3, 4, 1, 2, 0, 0]);
  static const List<GChord> H6 = const [H6_1];

  static const GChord H7_1 = const GChord("H7", 0, [0, 2, 1, 2, 0, 2], [0, 2, 1, 3, 0, 4]);
  static const GChord H7_2 = const GChord("H7", 2, [0, 0, 4, 0, 4, 0], [0, 0, 3, 0, 4, 0]);
  static const GChord H7_3 = const GChord("H7", 7, [0, 9, 0, 8, 0, 0], [0, 3, 0, 2, 0, 0]);
  static const List<GChord> H7 = const [H7_1, H7_2, H7_3];

  static const GChord H9_1 = const GChord("H9", 0, [0, 2, 1, 2, 2, 2], [0, 2, 1, 3, 3, 4]);
  static const List<GChord> H9 = const [H9_1];

  static const GChord H4_1 = GChord("H4", 2, [0, 0, 4, 4, 5, 0], [0, 0, 2, 3, 4, 0]);
  static const List<GChord> H4 = [H4_1];

  static const GChord h4_1 = GChord("h4", 2, [0, 0, 4, 4, 5, 0], [0, 0, 2, 3, 4, 0]);
  static const List<GChord> h4 = [h4_1];

  static const GChord H2_1 = GChord("H2", 2, [0, 0, 4, 4, 0, 0], [0, 0, 3, 4, 0, 0]);
  static const List<GChord> H2 = [H2_1];

  static const GChord h2_1 = GChord("h2", 2, [0, 0, 4, 4, 0, 0], [0, 0, 3, 4, 0, 0]);
  static const List<GChord> h2 = [h2_1];

  static const GChord H5_1 = GChord("H5", 0, [0, 2, 4, 4, 0, 0], [0, 2, 3, 4, 0, 0]);
  static const List<GChord> H5 = [H5_1];

  static const GChord h5_1 = GChord("h5", 0, [0, 2, 4, 4, 0, 0], [0, 2, 3, 4, 0, 0]);
  static const List<GChord> h5 = [h5_1];

  static const GChord H7p_1 = GChord("H7+", 0, [0, 2, 4, 3, 4, 2], [0, 1, 3, 2, 4, 1]);
  static const List<GChord> H7p = [H7p_1];

  static const GChord h7p_1 = GChord("h7+", 2, [0, 0, 4, 3, 3, 0], [0, 0, 4, 2, 3, 0]);
  static const GChord h7p_2 = GChord("h7+", 7, [0, 9, 8, 0, 0, 0], [0, 3, 2, 0, 0, 0]);
  static const List<GChord> h7p = [h7p_1, h7p_2];

  static const GChord Hp_1 = GChord("H+", 7, [0, 10, 9, 8, 8, 0], [0, 4, 3, 2, 2, 0]);
  static const List<GChord> Hp = [Hp_1];

  static const GChord H9p_1 = GChord("H9+", 0, [0, 2, 1, 2, 2, 3], [0, 2, 1, 3, 3, 4]);
  static const List<GChord> H9p = [H9p_1];

  static const List<List<GChord>> H_set = const [H, H0, H6, H7, H9, h, h0, h6, h7, h9, H7p, H4, H2, H5, h7p, h4, h2, h5, Hp, H9p];

  static const Map<String, List<GChord>> chordDrawableMap = {
    "c" :c,
    "c0" :c0,
    "c6" :c6,
    "c7" :c7,
    "c9" :c9,
    "C" :C,
    "C0" :C0,
    "C6" :C6,
    "C7" :C7,
    "C9" :C9,
    "cis" :cis,
    "cis0" :cis0,
    "cis6" :cis6,
    "cis7" :cis7,
    "cis9" :cis9,
    "Cis" :Cis,
    "Cis0" :Cis0,
    "Cis6" :Cis6,
    "Cis7" :Cis7,
    "Cis9" :Cis9,
    "d" :d,
    "d0" :d0,
    "d6" :d6,
    "d7" :d7,
    "d9" :d9,
    "D" :D,
    "D0" :D0,
    "D6" :D6,
    "D7" :D7,
    "D9" :D9,
    "dis" :dis,
    "dis0" :dis0,
    "dis6" :dis6,
    "dis7" :dis7,
    "dis9" :dis9,
    "Dis" :Dis,
    "Dis0" :Dis0,
    "Dis6" :Dis6,
    "Dis7" :Dis7,
    "Dis9" :Dis9,
    "e" :e,
    "e0" :e0,
    "e6" :e6,
    "e7" :e7,
    "e9" :e9,
    "E" :E,
    "E0" :E0,
    "E6" :E6,
    "E7" :E7,
    "E9" :E9,
    "f" :f,
    "f0" :f0,
    "f6" :f6,
    "f7" :f7,
    "f9" :f9,
    "F" :F,
    "F0" :F0,
    "F6" :F6,
    "F7" :F7,
    "F9" :F9,
    "fis" :fis,
    "fis0" :fis0,
    "fis6" :fis6,
    "fis7" :fis7,
    "fis9" :fis9,
    "Fis" :Fis,
    "Fis0" :Fis0,
    "Fis6" :Fis6,
    "Fis7" :Fis7,
    "Fis9" :Fis9,
    "g" :g,
    "g0" :g0,
    "g6" :g6,
    "g7" :g7,
    "g9" :g9,
    "G" :G,
    "G0" :G0,
    "G6" :G6,
    "G7" :G7,
    "G9" :G9,
    "gis" :gis,
    "gis0" :gis0,
    "gis6" :gis6,
    "gis7" :gis7,
    "gis9" :gis9,
    "Gis" :Gis,
    "Gis0" :Gis0,
    "Gis6" :Gis6,
    "Gis7" :Gis7,
    "Gis9" :Gis9,
    "a" :a,
    "a0" :a0,
    "a6" :a6,
    "a7" :a7,
    "a9" :a9,
    "A" :A,
    "A0" :A0,
    "A6" :A6,
    "A7" :A7,
    "A9" :A9,
    "b" :b,
    "b0" :b0,
    "b6" :b6,
    "b7" :b7,
    "b9" :b9,
    "B" :B,
    "B0" :B0,
    "B6" :B6,
    "B7" :B7,
    "B9" :B9,
    "h" :h,
    "h0" :h0,
    "h6" :h6,
    "h7" :h7,
    "h9" :h9,
    "H" :H,
    "H0" :H0,
    "H6" :H6,
    "H7" :H7,
    "H9" :H9,
    "C+" :Cp,
    "C9+" :C9p,
    "Cis+" :Cisp,
    "Cis9+" :Cis9p,
    "D+" :Dp,
    "D9+" :D9p,
    "Dis+" :Disp,
    "Dis9+" :Dis9p,
    "E+" :Ep,
    "E9+" :E9p,
    "F+" :Fp,
    "F9+" :F9p,
    "Fis+" :Fisp,
    "Fis9+" :Fis9p,
    "G+" :Gp,
    "G9+" :G9p,
    "Gis+" :Gisp,
    "Gis9+" :Gis9p,
    "A+" :Ap,
    "A9+" :A9p,
    "B+" :Bp,
    "B9+" :B9p,
    "H+" :Hp,
    "H9+" :H9p,
    "C7+" :C7p,
    "C4" :C4,
    "C2" :C2,
    "C5" :C5,
    "c7+" :c7p,
    "c4" :c4,
    "c2" :c2,
    "c5" :c5,
    "Cis7+" :Cis7p,
    "Cis4" :Cis4,
    "Cis2" :Cis2,
    "Cis5" :Cis5,
    "cis7+" :cis7p,
    "cis4" :cis4,
    "cis2" :cis2,
    "cis5" :cis5,
    "D7+" :D7p,
    "D4" :D4,
    "D2" :D2,
    "D5" :D5,
    "d7+" :d7p,
    "d4" :d4,
    "d2" :d2,
    "d5" :d5,
    "Dis7+" :Dis7p,
    "Dis4" :Dis4,
    "Dis2" :Dis2,
    "Dis5" :Dis5,
    "dis7+" :dis7p,
    "dis4" :dis4,
    "dis2" :dis2,
    "dis5" :dis5,
    "E7+" :E7p,
    "E4" :E4,
    "E2" :E2,
    "E5" :E5,
    "e7+" :e7p,
    "e4" :e4,
    "e2" :e2,
    "e5" :e5,
    "F7+" :F7p,
    "F4" :F4,
    "F2" :F2,
    "F5" :F5,
    "f7+" :f7p,
    "f4" :f4,
    "f2" :f2,
    "f5" :f5,
    "Fis7+" :Fis7p,
    "Fis4" :Fis4,
    "Fis2" :Fis2,
    "Fis5" :Fis5,
    "fis7+" :fis7p,
    "fis4" :fis4,
    "fis2" :fis2,
    "fis5" :fis5,
    "G7+" :G7p,
    "G4" :G4,
    "G2" :G2,
    "G5" :G5,
    "g7+" :g7p,
    "g4" :g4,
    "g2" :g2,
    "g5" :g5,
    "Gis7+" :Gis7p,
    "Gis4" :Gis4,
    "Gis2" :Gis2,
    "Gis5" :Gis5,
    "gis7+" :gis7p,
    "gis4" :gis4,
    "gis2" :gis2,
    "gis5" :gis5,
    "A7+" :A7p,
    "A4" :A4,
    "A2" :A2,
    "A5" :A5,
    "a7+" :a7p,
    "a4" :a4,
    "a2" :a2,
    "a5" :a5,
    "B7+" :B7p,
    "B4" :B4,
    "B2" :B2,
    "B5" :B5,
    "b7+" :b7p,
    "b4" :b4,
    "b2" :b2,
    "b5" :b5,
    "H7+" :H7p,
    "H4" :H4,
    "H2" :H2,
    "H5" :H5,
    "h7+" :h7p,
    "h4" :h4,
    "h2" :h2,
    "h5" :h5,
  };

  static const int CHORD_SET_C = 0;
  static const int CHORD_SET_Cis = 1;
  static const int CHORD_SET_D = 2;
  static const int CHORD_SET_Dis = 3;
  static const int CHORD_SET_E = 4;
  static const int CHORD_SET_F = 5;
  static const int CHORD_SET_Fis = 6;
  static const int CHORD_SET_G = 7;
  static const int CHORD_SET_Gis = 8;
  static const int CHORD_SET_A = 9;
  static const int CHORD_SET_B = 10;
  static const int CHORD_SET_H = 11;

  static List<List<GChord>>? getChordSet(final int set){
    switch (set){
      case CHORD_SET_C: return C_set;
      case CHORD_SET_Cis: return Cis_set;
      case CHORD_SET_D: return D_set;
      case CHORD_SET_Dis: return Dis_set;
      case CHORD_SET_E: return E_set;
      case CHORD_SET_F: return F_set;
      case CHORD_SET_Fis: return Fis_set;
      case CHORD_SET_G: return G_set;
      case CHORD_SET_Gis: return Gis_set;
      case CHORD_SET_A: return A_set;
      case CHORD_SET_B: return B_set;
      case CHORD_SET_H: return H_set;
      default: return null;
    }
  }

  static GChord getChord(final int set, final int group, final int position){
    List<List<GChord>> chordSet = getChordSet(set)!;
    List<GChord> chordGroup = chordSet[group];
    return chordGroup[position];
  }

  const GChord(super.name, super.bar, super.strings, super.fingers);

  @override
  GChord withFrets(int bar, List<int> strings) => GChord(name, bar, strings, fingers);
}

class MChord extends Chord{

  static const MChord? empty = null;

  static const MChord c = const MChord("c", 0, [0, 1, 3, 3], [0, 1, 3, 4]);
  static const MChord c6 = const MChord("c6", 0, [2, 1, 3, 2], [2, 1, 4, 3]);
  static const MChord c7 = const MChord("c7", 0, [3, 1, 3, 3], [2, 1, 3, 4]);

  static const MChord C = const MChord("C", 0, [0, 2, 3, 0], [0, 2, 3, 0]);
  static const MChord C6 = const MChord("C6", 0, [2, 2, 3, 3], [1, 2, 3, 4]);
  static const MChord C7 = const MChord("C7", 0, [4, 2, 3, 3], [4, 1, 2, 3]);

  static const MChord cis = const MChord("cis", 0, [1, 2, 4, 4], [1, 2, 3, 4]);
  static const MChord cis6 = const MChord("cis6", 0, [3, 2, 4, 4], [3, 2, 4, 4]);
  static const MChord cis7 = const MChord("cis7", 0, [4, 2, 4, 4], [4, 2, 4, 4]);

  static const MChord Cis = const MChord("Cis", 0, [1, 3, 4, 4], [1, 2, 3, 4]);
  static const MChord Cis6 = const MChord("Cis6", 0, [3, 3, 4, 4], [2, 3, 4, 4]);
  static const MChord Cis7 = const MChord("Cis7", 0, [1, 3, 3, 4], [1, 2, 3, 4]);

  static const MChord d = const MChord("d", 0, [2, 0, 0, 1], [2, 0, 0, 1]);
  static const MChord d6 = const MChord("d6", 0, [2, 0, 2, 1], [2, 0, 3, 1]);
  static const MChord d7 = const MChord("d7", 0, [2, 0, 3, 1], [2, 0, 3, 1]);

  static const MChord D = const MChord("D", 0, [2, 0, 0, 2], [2, 0, 0, 3]);
  static const MChord D6 = const MChord("D6", 0, [2, 0, 2, 2], [1, 0, 2, 3]);
  static const MChord D7 = const MChord("D7", 0, [2, 0, 4, 2], [2, 0, 4, 3]);

  static const MChord dis = const MChord("dis", 0, [3, 4, 6, 6], [2, 3, 4, 4]);
  static const MChord dis6 = const MChord("dis6", 0, [3, 1, 3, 2], [3, 1, 4, 2]);
  static const MChord dis7 = const MChord("dis7", 0, [3, 1, 4, 2], [3, 1, 4, 2]);

  static const MChord Dis = const MChord("Dis", 0, [0, 1, 1, 3], [0, 1, 2, 3]);
  static const MChord Dis6 = const MChord("Dis6", 0, [3, 1, 3, 3], [2, 1, 3, 4]);
  static const MChord Dis7 = const MChord("Dis7", 0, [0, 0, 1, 3], [0, 0, 1, 3]);

  static const MChord e = const MChord("e", 0, [0, 2, 2, 3], [0, 1, 2, 3]);
  static const MChord e6 = const MChord("e6", 0, [4, 2, 4, 3], [4, 2, 4, 3]);
  static const MChord e7 = const MChord("e7", 0, [0, 0, 2, 0], [0, 0, 2, 0]);

  static const MChord E = const MChord("E", 0, [1, 2, 2, 4], [1, 2, 3, 4]);
  static const MChord E6 = const MChord("E6", 0, [4, 2, 4, 4], [4, 2, 4, 4]);
  static const MChord E7 = const MChord("E7", 0, [1, 1, 2, 0], [1, 2, 3, 0]);

  static const MChord f = const MChord("f", 0, [1, 3, 3, 4], [1, 2, 3, 4]);
  static const MChord f6 = const MChord("f6", 0, [1, 0, 3, 1], [1, 0, 3, 2]);
  static const MChord f7 = const MChord("f7", 0, [1, 1, 3, 1], [1, 2, 4, 3]);

  static const MChord F = const MChord("F", 0, [5, 3, 0, 1], [4, 3, 0, 1]);
  static const MChord F6 = const MChord("F6", 0, [2, 0, 3, 1], [2, 0, 3, 1]);
  static const MChord F7 = const MChord("F7", 0, [2, 3, 3, 0], [2, 3, 4, 0]);

  static const MChord fis = const MChord("fis", 0, [2, 4, 4, 2], [1, 3, 4, 2]);
  static const MChord fis6 = const MChord("fis6", 0, [2, 1, 4, 2], [2, 1, 4, 3]);
  static const MChord fis7 = const MChord("fis7", 0, [2, 4, 4, 0], [2, 3, 4, 0]);

  static const MChord Fis = const MChord("Fis", 0, [3, 4, 4, 6], [1, 2, 3, 4]);
  static const MChord Fis6 = const MChord("Fis6", 0, [3, 1, 4, 2], [3, 1, 4, 2]);
  static const MChord Fis7 = const MChord("Fis7", 0, [3, 4, 4, 1], [2, 3, 4, 1]);

  static const MChord g = const MChord("g", 0, [0, 0, 1, 3], [0, 0, 1, 3]);
  static const MChord g6 = const MChord("g6", 0, [0, 0, 1, 0], [0, 0, 1, 0]);
  static const MChord g7 = const MChord("g7", 0, [0, 0, 1, 1], [0, 0, 1, 2]);

  static const MChord G = const MChord("G", 0, [0, 0, 2, 3], [0, 0, 2, 3]);
  static const MChord G6 = const MChord("G6", 0, [0, 0, 2, 0], [0, 0, 2, 0]);
  static const MChord G7 = const MChord("G7", 0, [0, 0, 2, 2], [0, 0, 2, 3]);

  static const MChord gis = const MChord("gis", 0, [1, 1, 2, 4], [1, 2, 3, 4]);
  static const MChord gis6 = const MChord("gis6", 0, [1, 1, 2, 1], [1, 2, 4, 3]);
  static const MChord gis7 = const MChord("gis7", 0, [1, 1, 2, 2], [1, 2, 3, 4]);

  static const MChord Gis = const MChord("Gis", 0, [1, 1, 3, 4], [1, 2, 3, 4]);
  static const MChord Gis6 = const MChord("Gis6", 0, [1, 1, 3, 1], [1, 2, 4, 3]);
  static const MChord Gis7 = const MChord("Gis7", 0, [1, 1, 3, 3], [1, 2, 3, 4]);

  static const MChord a = const MChord("a", 0, [2, 2, 3, 4], [1, 2, 3, 4]);
  static const MChord a6 = const MChord("a6", 0, [2, 2, 3, 2], [1, 2, 4, 3]);
  static const MChord a7 = const MChord("a7", 0, [2, 2, 3, 3], [1, 2, 3, 4]);

  static const MChord A = const MChord("A", 0, [2, 2, 4, 5], [1, 2, 3, 4]);
  static const MChord A6 = const MChord("A6", 0, [2, 4, 4, 0], [2, 3, 4, 0]);
  static const MChord A7 = const MChord("A7", 0, [2, 2, 4, 4], [1, 2, 3, 4]);

  static const MChord b = const MChord("b", 0, [3, 3, 4, 6], [1, 2, 3, 4]);
  static const MChord b6 = const MChord("b6", 0, [3, 3, 4, 3], [3, 3, 4, 3]);
  static const MChord b7 = const MChord("b7", 0, [3, 3, 4, 4], [2, 3, 4, 4]);

  static const MChord B = const MChord("B", 0, [3, 0, 1, 1], [3, 0, 1, 2]);
  static const MChord B6 = const MChord("B6", 0, [0, 0, 1, 1], [0, 0, 1, 2]);
  static const MChord B7 = const MChord("B7", 0, [3, 3, 5, 5], [2, 3, 4, 4]);

  static const MChord h = const MChord("h", 0, [4, 0, 2, 2], [4, 0, 2, 3]);
  static const MChord h6 = const MChord("h6", 0, [1, 0, 2, 2], [1, 0, 2, 3]);
  static const MChord h7 = const MChord("h7", 0, [2, 0, 2, 2], [1, 0, 2, 3]);

  static const MChord H = const MChord("H", 0, [4, 4, 6, 7], [1, 2, 3, 4]);
  static const MChord H6 = const MChord("H6", 0, [1, 1, 2, 2], [1, 2, 3, 4]);
  static const MChord H7 = const MChord("H7", 0, [3, 1, 2, 2], [4, 1, 2, 3]);


  static const int CHORD_SET_C = 0;
  static const int CHORD_SET_Cis = 1;
  static const int CHORD_SET_D = 2;
  static const int CHORD_SET_Dis = 3;
  static const int CHORD_SET_E = 4;
  static const int CHORD_SET_F = 5;
  static const int CHORD_SET_Fis = 6;
  static const int CHORD_SET_G = 7;
  static const int CHORD_SET_Gis = 8;
  static const int CHORD_SET_A = 9;
  static const int CHORD_SET_B = 10;
  static const int CHORD_SET_H = 11;

  static const Map<String, MChord> chordDrawableMap = {
    "c" :c,
    "c6" :c6,
    "c7" :c7,

    "C" :C,
    "C6" :C6,
    "C7" :C7,

    "cis" :cis,
    "cis6" :cis6,
    "cis7" :cis7,

    "Cis" :Cis,
    "Cis6" :Cis6,
    "Cis7" :Cis7,

    "d" :d,
    "d6" :d6,
    "d7" :d7,

    "D" :D,
    "D6" :D6,
    "D7" :D7,

    "dis" :dis,
    "dis6" :dis6,
    "dis7" :dis7,

    "Dis" :Dis,
    "Dis6" :Dis6,
    "Dis7" :Dis7,

    "e" :e,
    "e6" :e6,
    "e7" :e7,

    "E" :E,
    "E6" :E6,
    "E7" :E7,

    "f" :f,
    "f6" :f6,
    "f7" :f7,

    "F" :F,
    "F6" :F6,
    "F7" :F7,

    "fis" :fis,
    "fis6" :fis6,
    "fis7" :fis7,

    "Fis" :Fis,
    "Fis6" :Fis6,
    "Fis7" :Fis7,

    "g" :g,
    "g6" :g6,
    "g7" :g7,

    "G" :G,
    "G6" :G6,
    "G7" :G7,

    "gis" :gis,
    "gis6" :gis6,
    "gis7" :gis7,

    "Gis" :Gis,
    "Gis6" :Gis6,
    "Gis7" :Gis7,

    "a" :a,
    "a6" :a6,
    "a7" :a7,

    "A" :A,
    "A6" :A6,
    "A7" :A7,

    "b" :b,
    "b6" :b6,
    "b7" :b7,

    "B" :B,
    "B6" :B6,
    "B7" :B7,

    "h" :h,
    "h6" :h6,
    "h7" :h7,

    "H" :H,
    "H6" :H6,
    "H7" :H7,

  };

  const MChord(super.name, super.bar, super.strings, super.fingers);

  @override
  MChord withFrets(int bar, List<int> strings) => MChord(name, bar, strings, fingers);
}

class UChord extends Chord {

  static const UChord? empty = null;

  static const UChord c =  UChord("c", 0, [0, 3, 3, 3], [0, 1, 2, 3]);
  static const UChord C =  UChord("C", 0, [0, 0, 0, 3], [0, 0, 0, 3]);
  static const UChord cis =  UChord("cis", 0, [ 5, 3, 3, 3], [4, 3, 3, 3]);
  static const UChord Cis =  UChord("Cis", 0, [ 1, 1, 1, 4], [1, 1, 1, 4]);
  static const UChord d =  UChord("d", 0, [ 2, 2, 1, 0], [2, 3, 1, 0]);
  static const UChord D =  UChord("D", 0, [ 2, 2, 2, 0], [1, 2, 3, 0]);
  static const UChord dis =  UChord("dis", 0, [ 3, 3, 2, 1], [3, 4, 2, 1]);
  static const UChord Dis =  UChord("Dis", 0, [ 0, 3, 3, 1], [0, 3, 4, 1]);
  static const UChord e =  UChord("e", 0, [ 0, 4, 3, 2], [0, 3, 2, 1]);
  static const UChord E =  UChord("E", 0, [ 4, 4, 4, 2], [2, 3, 4, 1]);
  static const UChord f =  UChord("f", 0, [ 1, 0, 1, 3], [1, 0, 2, 4]);
  static const UChord F =  UChord("F", 0, [ 2, 0, 1, 0], [2, 0, 1, 0]);
  static const UChord fis =  UChord("fis", 0, [ 2, 1, 2, 0], [2, 1, 3, 0]);
  static const UChord Fis =  UChord("Fis", 0, [ 3, 1, 2, 1], [3, 1, 2, 1]);
  static const UChord g =  UChord("g", 0, [ 0, 2, 3, 1], [0, 2, 3, 1]);
  static const UChord G =  UChord("G", 0, [ 0, 2, 3, 2], [0, 1, 3, 2]);
  static const UChord gis =  UChord("gis", 0, [ 4, 3, 4, 2], [3, 2, 4, 1]);
  static const UChord Gis =  UChord("Gis", 0, [ 5, 3, 4, 3], [3, 1, 2, 1]);
  static const UChord a =  UChord("a", 0, [ 2, 0, 0, 0], [2, 0, 0, 0]);
  static const UChord A =  UChord("A", 0, [ 2, 1, 0, 0], [2, 1, 0, 0]);
  static const UChord b =  UChord("b", 0, [ 3, 1, 1, 1], [3, 1, 1, 1]);
  static const UChord B =  UChord("B", 0, [ 3, 2, 1, 1], [3, 2, 1, 1]);
  static const UChord h =  UChord("h", 0, [ 4, 2, 2, 2], [3, 1, 1, 1]);
  static const UChord H =  UChord("H", 0, [ 4, 3, 2, 2], [3, 2, 1, 1]);

  static const int CHORD_SET_C = 0;
  static const int CHORD_SET_Cis = 1;
  static const int CHORD_SET_D = 2;
  static const int CHORD_SET_Dis = 3;
  static const int CHORD_SET_E = 4;
  static const int CHORD_SET_F = 5;
  static const int CHORD_SET_Fis = 6;
  static const int CHORD_SET_G = 7;
  static const int CHORD_SET_Gis = 8;
  static const int CHORD_SET_A = 9;
  static const int CHORD_SET_B = 10;
  static const int CHORD_SET_H = 11;

  static const Map<String, UChord> chordDrawableMap = {
    "c" :c,
    "C" :C,
    "cis" :cis,
    "Cis" :Cis,
    "d" :d,
    "D" :D,
    "dis" :dis,
    "Dis" :Dis,
    "e" :e,
    "E" :E,
    "f" :f,
    "F" :F,
    "fis" :fis,
    "Fis" :Fis,
    "g" :g,
    "G" :G,
    "gis" :gis,
    "Gis" :Gis,
    "a" :a,
    "A" :A,
    "b" :b,
    "B" :B,
    "h" :h,
    "H" :H,
  };

  const UChord(super.name, super.bar, super.strings, super.fingers);

  @override
  UChord withFrets(int bar, List<int> strings) => UChord(name, bar, strings, fingers);
}

class EmptyChord extends Chord{

  const EmptyChord() : super('', 0, const [0, 0, 0, 0, 0, 0], const [0, 0, 0, 0, 0, 0]);

  @override
  int get nearestDotPosition {
    return 0;
  }

  @override
  Chord shiftToFirstDot() => this;

  @override
  Chord withFrets(int bar, List<int> strings) => this;

}