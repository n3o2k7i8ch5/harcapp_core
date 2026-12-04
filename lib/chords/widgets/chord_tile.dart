import 'package:flutter/material.dart';
import 'package:harcapp_core/audio/playback.dart';
import 'package:harcapp_core/comm_widgets/app_card.dart';

import '../audio/chord_sound.dart';
import '../model/chord.dart';
import '../model/chord_voicing.dart';
import '../model/instrument.dart';
import '../model/strum_plan.dart';
import 'chord_diagram.dart';
import 'sound_feedback.dart';

/// A chord's small diagram that plays: a tap strums the chord, a hold picks it
/// string by string, and [onPlay] is told which. [color] is its background,
/// [underlay] fills the tile behind the diagram.
class ChordTile extends StatelessWidget {
  final Chord chord;
  final InstrumentType instrument;
  final void Function(StrumStyle style)? onPlay;
  final Color color;
  final Widget? underlay;

  /// What plays it; the app's chord sound by default.
  final ChordSound? sound;

  /// Shown after a tap; by default that a hold picks the strings.
  final void Function(BuildContext context) tapHint;

  /// Tells that the chord could not sound, and why.
  final void Function(BuildContext context, String reason) onError;

  const ChordTile({
    required this.chord,
    required this.instrument,
    this.onPlay,
    this.color = Colors.transparent,
    this.underlay,
    this.sound,
    this.tapHint = showHoldHint,
    this.onError = showSoundError,
    super.key,
  });

  void _play(BuildContext context, StrumStyle style) {
    final sound = this.sound ?? ChordSound.instance;
    sound.player.warmUp();
    sound.strum(ChordVoicing.fromChord(chord, instrument), style).done.then((
      end,
    ) {
      if (end case PlaybackFailed(:final reason) when context.mounted)
        onError(context, reason);
    });
    onPlay?.call(style);
  }

  @override
  Widget build(BuildContext context) => AppCard(
    elevation: 0,
    radius: AppCard.defRadius,
    padding: EdgeInsets.zero,
    margin: EdgeInsets.zero,
    color: color,
    child: Stack(
      children: [
        if (underlay != null) Positioned.fill(child: underlay!),
        ChordDiagram(
          chord: chord,
          instrument: instrument,
          elevation: 0,
          onTap: () {
            _play(context, StrumStyle.down);
            tapHint(context);
          },
          onLongPress: () => _play(context, StrumStyle.arpeggio),
        ),
      ],
    ),
  );
}
