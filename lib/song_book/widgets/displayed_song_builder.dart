import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../logger.dart';
import '../song_book.dart';

/// Pokazuje piosenkę [songId] otwartą w [book] ([SongBook.open]) — wspólne
/// dla apki i strony.
///
/// Co pokazuje: [builder] z piosenką; póki się otwiera — [loadingBuilder]
/// (niedawno otwierana, [SongBook.opened], jest od razu); gdy jej nie ma —
/// [missingBuilder]; gdy otwarcie się nie uda — [failedBuilder] z ponowieniem.
///
/// Zmiana [songId] albo [book] — od nowa, bez poprzedniej piosenki.
///
/// Zmiana piosenki ([SongBook.changes], np. edycja własnej) — otwiera ją
/// ponownie, a do tego czasu (i gdy to się nie uda) zostaje poprzednia
/// wersja. Treść jest w pamięci ([DisplayedSong]), nie czytana z bazy przy
/// budowaniu, więc poprzednia wersja nie zniknie spod widżetu.
class DisplayedSongBuilder extends StatefulWidget{

  final SongBook book;
  final String songId;
  final Widget Function(BuildContext context, DisplayedSong song) builder;

  /// Póki piosenka się otwiera; `null` — pusto.
  final WidgetBuilder? loadingBuilder;

  /// Nie ma takiej piosenki ([SongBook.open] dało `null`).
  final WidgetBuilder missingBuilder;

  /// Otwarcie się nie udało; [retry] otwiera od nowa.
  final Widget Function(BuildContext context, void Function() retry) failedBuilder;

  const DisplayedSongBuilder({
    required this.book,
    required this.songId,
    required this.builder,
    this.loadingBuilder,
    required this.missingBuilder,
    required this.failedBuilder,
    super.key,
  });

  @override
  State<DisplayedSongBuilder> createState() => _DisplayedSongBuilderState();

}

/// Co pokazać zamiast piosenki, póki jej nie ma.
enum _Placeholder{loading, missing, failed}

class _DisplayedSongBuilderState extends State<DisplayedSongBuilder>{

  /// Ostatnio otwarta wersja; zostaje do końca ponownego otwarcia po zmianie.
  DisplayedSong? _song;

  _Placeholder _placeholder = _Placeholder.loading;
  StreamSubscription<Set<String>>? _changes;

  /// Rośnie przy każdym otwarciu — wynik starszego przepada.
  int _openRun = 0;

  void _open(){
    final int run = ++_openRun;
    final String songId = widget.songId;
    widget.book.open(songId).then(
      (song){
        if(!mounted || run != _openRun) return;
        setState((){
          _song = song;
          if(song == null) _placeholder = _Placeholder.missing;
        });
      },
      onError: (Object e){
        logger.e('DisplayedSongBuilder._open: cannot open "$songId".\n$e');
        // Z piosenką na ekranie (nieudane ponowne otwarcie) — zostaje ona.
        if(!mounted || run != _openRun || _song != null) return;
        setState(() => _placeholder = _Placeholder.failed);
      },
    );
  }

  /// Od nowa dla bieżącej [DisplayedSongBuilder.songId]: z pamięci
  /// ([SongBook.opened]) od razu, inaczej otwiera.
  void _startForCurrentSong(){
    _placeholder = _Placeholder.loading;
    _song = widget.book.opened(widget.songId);
    if(_song == null) _open();
    else _openRun++; // unieważnia trwające otwarcie poprzedniej piosenki
  }

  void _listenToChanges(){
    _changes = widget.book.changes.listen((songIds){
      if(songIds.contains(widget.songId)) _open();
    });
  }

  void _retry(){
    setState(() => _placeholder = _Placeholder.loading);
    _open();
  }

  @override
  void initState() {
    super.initState();
    _listenToChanges();
    _startForCurrentSong();
  }

  @override
  void didUpdateWidget(covariant DisplayedSongBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if(oldWidget.book != widget.book){
      unawaited(_changes?.cancel());
      _listenToChanges();
    }
    if(oldWidget.book != widget.book || oldWidget.songId != widget.songId) _startForCurrentSong();
  }

  @override
  void dispose() {
    unawaited(_changes?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if(_song case final DisplayedSong song) return widget.builder(context, song);
    return switch(_placeholder){
      _Placeholder.loading => widget.loadingBuilder?.call(context) ?? const SizedBox.shrink(),
      _Placeholder.missing => widget.missingBuilder(context),
      _Placeholder.failed => widget.failedBuilder(context, _retry),
    };
  }

}
