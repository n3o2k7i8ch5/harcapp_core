import 'dart:async';

import 'package:harcapp_core/comm_classes/text_utils.dart';


import 'song_ids.dart';
import 'song_meta.dart';
import 'song_origin.dart';

export 'contributor_data.dart';
export 'song_ids.dart';
export 'song_map_keys.dart' show SongKeys, kSongTabChar;
export 'song_meta.dart';

SongRate? songRateFromInt(int value){
  switch(value){
    case 1: return SongRate.rate1;
    case 2: return SongRate.rate2;
    case 3: return SongRate.rate3;
    case 4: return SongRate.rate4;
    case 5: return SongRate.rate5;
    default: return null;
  }
}

int songRateToInt(SongRate? value){
  switch(value){
    case null: return 0;
    case SongRate.rate1: return 1;
    case SongRate.rate2: return 2;
    case SongRate.rate3: return 3;
    case SongRate.rate4: return 4;
    case SongRate.rate5: return 5;
  }
}

enum SongRate{
  rate1, rate2, rate3, rate4, rate5
}

/// Pełna piosenka: metadane ([SongMeta]) i treść — tekst, chwyty, kod.
abstract class SongCore extends SongMeta{

  String get text;
  String get chords;
  SongRate? get rate;

  FutureOr<String> get code;

  // Liczone raz na dany tekst — tekst piosenki wczytywanej na żądanie
  // może się pojawić (albo zmienić) po utworzeniu obiektu.
  String? _lineNumListText;
  List<int>? _lineNumListCache;
  List<int> get lineNumList{
    if(_lineNumListCache == null || !identical(_lineNumListText, text)){
      _lineNumListText = text;
      _lineNumListCache = _lineNumList;
    }
    return _lineNumListCache!;
  }
  List<int> get _lineNumList{
    List<int> result = [];

    List<String> lines = text.split('\n');
    int count = 0;
    for (int i = 0; i < lines.length; i++)
      if (lines[i]
          .replaceAll(RegExp(r"\s+\b|\b\s"), '')
          .length == 0
      )
        result.add(count);
      else
        result.add(++count);

    return result;
  }

  String? _lineNumStrText;
  String? _lineNumStrCache;
  String get lineNumStr{
    if(_lineNumStrCache == null || !identical(_lineNumStrText, text)){
      _lineNumStrText = text;
      _lineNumStrCache = _lineNumStr;
    }
    return _lineNumStrCache!;
  }
  String get _lineNumStr{
    String result = '';

    List<String> lines = text.split('\n');
    int count = 0;
    for (int i = 0; i < lines.length; i++)
      if (lines[i]
          .replaceAll(RegExp(r"\s+\b|\b\s"), '')
          .length == 0
      )
        result += '\n';
      else
        result += '\n${++count}';

    if (result.length > 0) result = result.substring(1);

    return result;
  }

  int get lineCount => _lineNumList.length;

  String generateFileName({required bool withPerformer}){

    String _title = filenameFromTitle(title);

    if(!withPerformer || performers.isEmpty || performers[0].isEmpty)
      return _title;

    String _performer = performers.map((performer) => simplifyString(performer)).join('&');

    return _title + '@' + _performer;

  }

}