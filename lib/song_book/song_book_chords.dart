import 'package:flutter/material.dart';
import 'package:harcapp_core/chords/widgets/chord_player/chord_player_dialog.dart';
import 'package:harcapp_core/chords/widgets/instrument_button.dart';
import 'package:harcapp_core/comm_widgets/smooth_size.dart';
import 'package:provider/provider.dart';

import 'providers.dart';
import 'displayed_song.dart';
import 'widgets/song_text_and_chords_widget.dart';

/// Odtwarzacz chwytów z ustawieniami śpiewnika: instrument jest wspólny dla
/// całego śpiewnika (zmiana przełącznikiem w odtwarzaczu obowiązuje wszędzie).
/// Z [song] pod odtwarzaczem można pokazać słowa i chwyty piosenki.
Future<void> showSongBookChordPlayer(
  BuildContext context,
  List<String> names, {
  String? selected,
  DisplayedSong? song,
}) {
  final instrument = ChordsDrawTypeProvider.of(context);
  return showChordPlayer(
    context,
    names,
    selected: selected,
    instrument: instrument.chordsDrawType,
    onInstrumentChanged: (value) => instrument.chordsDrawType = value,
    footer: song == null ? null : _SongText(song),
  );
}

/// Switches the instrument the song book's chords are drawn and played for.
class SongBookInstrumentButton extends StatelessWidget {
  const SongBookInstrumentButton({super.key});

  @override
  Widget build(BuildContext context) => Consumer<ChordsDrawTypeProvider>(
    builder:
        (context, prov, _) => InstrumentButton(
          value: prov.chordsDrawType,
          onChanged: (value) => prov.chordsDrawType = value,
        ),
  );
}

/// The song's words and chords, or the button that shows them. It takes the
/// room it is given and scrolls in it.
class _SongText extends StatefulWidget {
  final DisplayedSong song;

  const _SongText(this.song);

  @override
  State<_SongText> createState() => _SongTextState();
}

class _SongTextState extends State<_SongText> {
  bool _showing = false;

  @override
  Widget build(BuildContext context) => SmoothSize(
    alignment: Alignment.topCenter,
    child:
        _showing
            ? SongTextAndChordsWidget(
              text: widget.song.content.text,
              chords: widget.song.chords,
              chordsTrailing:
                  Provider.of<ChordsTrailingProvider>(context).chordsTrailing,
              onHide: () => setState(() => _showing = false),
            )
            : ShowSongTextAndChordsButton(
              onTap: () => setState(() => _showing = true),
            ),
  );
}
