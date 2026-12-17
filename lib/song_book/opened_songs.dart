import 'dart:collection';

import 'displayed_song.dart';

/// Pamięć ostatnio otwieranych piosenek `SongBook`: najwyżej [capacity]
/// piosenek, najdawniej otwierana wypada pierwsza. Drugie otwarcie tej samej
/// piosenki w trakcie odczytu czeka na ten sam odczyt. [forget] porzuca też
/// trwające odczyty — skończą się, ale nie trafią do pamięci.
class OpenedSongs{

  final int capacity;

  /// Odczyt piosenki do pokazania; `null`, gdy jej nie ma.
  final Future<DisplayedSong?> Function(String id) _read;

  OpenedSongs({required this.capacity, required Future<DisplayedSong?> Function(String id) read}): _read = read;

  /// Otwarte piosenki (id → piosenka), od najdawniej otwieranej.
  final LinkedHashMap<String, DisplayedSong> _opened = LinkedHashMap();

  /// Trwające odczyty [open].
  final Map<String, Future<DisplayedSong?>> _opening = {};

  /// Rośnie przy każdym [forget] — odczyt zaczęty wcześniej nie trafia już
  /// do pamięci.
  int _generation = 0;

  /// Piosenka z pamięci albo odczytana. Nieudany odczyt nie zostaje
  /// w pamięci — następne otwarcie spróbuje znowu.
  Future<DisplayedSong?> open(String id){
    if(opened(id) case final displayed?) return Future.value(displayed);
    return _opening[id] ??= _openNew(id);
  }

  Future<DisplayedSong?> _openNew(String id) async {
    final int generation = _generation;
    try {
      final DisplayedSong? displayed = await _read(id);
      if(displayed != null && generation == _generation) _remember(displayed);
      return displayed;
    } finally {
      if(generation == _generation) _opening.remove(id);
    }
  }

  /// Piosenka z pamięci, bez czekania; liczy się jako otwarta teraz. `null`,
  /// gdy jej tam nie ma.
  DisplayedSong? opened(String id){
    final DisplayedSong? displayed = _opened.remove(id);
    if(displayed != null) _opened[id] = displayed;
    return displayed;
  }

  /// Otwiera [ids], których nie ma w pamięci ani w trakcie odczytu. Błędy
  /// odczytu pomija: wyjdą przy [open].
  void prefetch(Iterable<String> ids){
    for(final String id in ids){
      if(!_opened.containsKey(id) && !_opening.containsKey(id)) open(id).ignore();
    }
  }

  void _remember(DisplayedSong displayed){
    _opened[displayed.id] = displayed;
    while(_opened.length > capacity){
      _opened.remove(_opened.keys.first);
    }
  }

  /// Zapomina piosenki [ids] (`null` — wszystkie) i porzuca wszystkie
  /// trwające odczyty.
  void forget([Set<String>? ids]){
    _generation++;
    _opening.clear();
    if(ids == null) _opened.clear();
    else _opened.removeWhere((id, _) => ids.contains(id));
  }

}
