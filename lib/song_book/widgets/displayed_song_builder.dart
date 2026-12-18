import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../logger.dart';
import '../song_book.dart';

/// Pokazuje [builder] z piosenką [songId] otwartą w [book] ([SongBook.open]),
/// wspólne dla apki i strony. Niedawno otwierana ([SongBook.opened]) jest
/// od razu; inaczej do czasu otwarcia — [loadingBuilder]. Brak piosenki —
/// [missingBuilder], nieudane otwarcie — [failedBuilder] (z ponowieniem).
/// Zmiana [songId] albo [book] — od nowa, bez poprzedniej piosenki. Gdy
/// piosenka się zmieni ([SongBook.changes], np. edycja własnej), otwiera ją
/// od nowa, a do tego czasu (także gdy to się nie uda) pokazuje poprzednią
/// wersję. Otwarta piosenka niesie całą treść, więc nic nie zniknie spod
/// widżetu ani spod stron otwartych nad nim.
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

/// Co pokazać, póki nie ma piosenki.
enum _Status{opening, missing, failed}

class _DisplayedSongBuilderState extends State<DisplayedSongBuilder>{

  /// Ostatnio otwarta wersja; zostaje do końca ponownego otwarcia po zmianie.
  DisplayedSong? _song;

  /// Znaczy tylko bez [_song].
  _Status _status = _Status.opening;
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
          if(song == null) _status = _Status.missing;
        });
      },
      onError: (Object e){
        logger.e('DisplayedSongBuilder: cannot open "$songId".\n$e');
        // Z piosenką na ekranie (nieudane ponowne otwarcie) — zostaje ona.
        if(!mounted || run != _openRun || _song != null) return;
        setState(() => _status = _Status.failed);
      },
    );
  }

  /// [SongBook.opened] od razu; inaczej otwiera.
  void _show(){
    _status = _Status.opening;
    _song = widget.book.opened(widget.songId);
    if(_song == null) _open();
    else _openRun++;
  }

  void _listen(){
    _changes = widget.book.changes.listen((songIds){
      if(songIds.contains(widget.songId)) _open();
    });
  }

  void _retry(){
    setState(() => _status = _Status.opening);
    _open();
  }

  @override
  void initState() {
    super.initState();
    _listen();
    _show();
  }

  @override
  void didUpdateWidget(covariant DisplayedSongBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if(oldWidget.book != widget.book){
      unawaited(_changes?.cancel());
      _listen();
    }
    if(oldWidget.book != widget.book || oldWidget.songId != widget.songId) _show();
  }

  @override
  void dispose() {
    unawaited(_changes?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if(_song case final DisplayedSong song) return widget.builder(context, song);
    return switch(_status){
      _Status.opening => widget.loadingBuilder?.call(context) ?? const SizedBox.shrink(),
      _Status.missing => widget.missingBuilder(context),
      _Status.failed => widget.failedBuilder(context, _retry),
    };
  }

}
