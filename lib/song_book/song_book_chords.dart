import 'package:flutter/material.dart';
import 'package:harcapp_core/chords/widgets/chord_player/chord_player_dialog.dart';
import 'package:harcapp_core/chords/widgets/instrument_button.dart';
import 'package:harcapp_core/comm_widgets/smooth_size.dart';
import 'package:provider/provider.dart';

import 'providers.dart';
import 'song_reading.dart';
import 'widgets/song_text_and_chords_widget.dart';

/// The chord player with the song book's settings: the instrument chosen
/// there, which a switch in the player changes for the whole song book, and
/// with [reading], the song's words and chords under the player on demand.
Future<void> showSongBookChordPlayer(
  BuildContext context,
  List<String> names, {
  String? selected,
  SongReading? reading,
}) {
  final instrument = ChordsDrawTypeProvider.of(context);
  return showChordPlayer(
    context,
    names,
    selected: selected,
    instrument: instrument.chordsDrawType,
    onInstrumentChanged: (value) => instrument.chordsDrawType = value,
    footer: reading == null ? null : _SongText(reading),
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
  final SongReading reading;

  const _SongText(this.reading);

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
              text: widget.reading.content.text,
              chords: widget.reading.chords,
              chordsTrailing:
                  Provider.of<ChordsTrailingProvider>(context).chordsTrailing,
              onHide: () => setState(() => _showing = false),
            )
            : ShowSongTextAndChordsButton(
              onTap: () => setState(() => _showing = true),
            ),
  );
}
