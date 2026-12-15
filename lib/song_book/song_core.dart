import 'dart:async';

import 'package:harcapp_core/comm_classes/text_utils.dart';


import 'song_content.dart';
import 'song_header.dart';
import 'song_ids.dart';
import 'song_meta.dart';
import 'song_rate.dart';

export 'contributor_data.dart';
export 'song_ids.dart';
export 'song_map_keys.dart' show SongKeys, kSongTabChar;
export 'song_meta.dart';
export 'song_rate.dart' show SongRate, songRateFromInt, songRateToInt;

/// Pełna piosenka: metadane ([SongMeta]) i treść — tekst, chwyty, kod.
abstract class SongCore extends SongMeta{

  /// tmp: widżety wspólne biorą już nagłówek; zniknie razem z [SongCore].
  SongHeader get header;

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
  List<int> get _lineNumList => songLineNumList(text);

  String? _lineNumStrText;
  String? _lineNumStrCache;
  String get lineNumStr{
    if(_lineNumStrCache == null || !identical(_lineNumStrText, text)){
      _lineNumStrText = text;
      _lineNumStrCache = _lineNumStr;
    }
    return _lineNumStrCache!;
  }
  String get _lineNumStr => songLineNumStr(text);

  int get lineCount => _lineNumList.length;

  String generateFileName({required bool withPerformer}){

    String _title = filenameFromTitle(title);

    if(!withPerformer || performers.isEmpty || performers[0].isEmpty)
      return _title;

    String _performer = performers.map((performer) => simplifyString(performer)).join('&');

    return _title + '@' + _performer;

  }

}