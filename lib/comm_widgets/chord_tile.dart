import 'package:flutter/material.dart';
import 'package:harcapp_core/comm_classes/color_pack.dart';
import 'package:harcapp_core/comm_widgets/app_card.dart';
import 'package:harcapp_core/comm_widgets/chord.dart';
import 'package:harcapp_core/comm_widgets/chord_draw_bar.dart';
import 'package:harcapp_core/comm_widgets/playable_fretboard.dart';
import 'package:harcapp_core/comm_widgets/strum_plan.dart';

/// A chord's small diagram that plays: a tap strums the chord, a hold picks it
/// string by string ([onPlay] says how). [color] is its background, [underlay]
/// fills the tile behind the diagram.
class ChordTile extends StatelessWidget {
  final Chord chord;
  final int stringCount;
  final void Function(StrumStyle style) onPlay;
  final Color color;
  final Widget? underlay;

  /// Whether the hint about holding appears at the top of the screen.
  final bool hintOnTop;

  const ChordTile({
    required this.chord,
    required this.stringCount,
    required this.onPlay,
    this.color = Colors.transparent,
    this.underlay,
    this.hintOnTop = false,
    super.key,
  });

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
        ChordWidget(
          chord: chord,
          strings: stringCount,
          color: textEnab_(context),
          elevation: 0,
          onTap: () {
            onPlay(StrumStyle.down);
            showHoldHint(context, top: hintOnTop);
          },
          onLongPress: () => onPlay(StrumStyle.arpeggio),
        ),
      ],
    ),
  );
}
