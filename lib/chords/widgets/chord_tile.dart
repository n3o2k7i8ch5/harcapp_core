import 'package:flutter/material.dart';
import 'package:harcapp_core/comm_widgets/app_card.dart';

import '../../audio/sample_player.dart';
import '../audio/chord_sound.dart';
import '../model/chord.dart';
import '../model/chord_voicing.dart';
import '../model/instrument.dart';
import '../model/strum_plan.dart';
import 'chord_diagram.dart';
import 'hold_hint.dart';

/// Mały diagram akordu, który gra: stuknięcie uderza akord, przytrzymanie gra go
/// struna po strunie, a [onPlay] dostaje informację, które. [color] to jego tło,
/// [underlay] wypełnia kafelek za diagramem. Dopóki jest widoczny, jego
/// nagrania pozostają załadowane, więc dotyk brzmi od razu.
class ChordTile extends StatefulWidget {
  final Chord chord;
  final InstrumentType instrument;
  final void Function(StrumStyle style)? onPlay;
  final Color color;
  final Widget? underlay;

  /// Co go gra; domyślnie dźwięk akordów aplikacji.
  final ChordSound? sound;

  /// Pokazywane po stuknięciu; domyślnie, że przytrzymanie gra struny po kolei.
  final void Function(BuildContext context) tapHint;

  const ChordTile({
    required this.chord,
    required this.instrument,
    this.onPlay,
    this.color = Colors.transparent,
    this.underlay,
    this.sound,
    this.tapHint = showHoldHint,
    super.key,
  });

  @override
  State<ChordTile> createState() => _ChordTileState();
}

class _ChordTileState extends State<ChordTile> {
  late ChordVoicing _voicing;
  SampleLease? _lease;

  ChordSound get _sound => widget.sound ?? ChordSound.instance;

  void _hold() {
    final old = _lease;
    _voicing = ChordVoicing.fromChord(widget.chord, widget.instrument);
    _lease = _sound.hold(_voicing);
    // Puść po wzięciu nowych: to, co oba mają wspólne, zostaje załadowane.
    old?.release();
  }

  @override
  void initState() {
    super.initState();
    _hold();
  }

  @override
  void didUpdateWidget(ChordTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.chord != widget.chord ||
        oldWidget.instrument != widget.instrument ||
        oldWidget.sound != widget.sound)
      _hold();
  }

  @override
  void dispose() {
    _lease?.release();
    super.dispose();
  }

  void _play(StrumStyle style) {
    _sound.player.warmUp();
    _sound.strum(_voicing, style);
    widget.onPlay?.call(style);
  }

  @override
  Widget build(BuildContext context) => AppCard(
    elevation: 0,
    radius: AppCard.defRadius,
    padding: EdgeInsets.zero,
    margin: EdgeInsets.zero,
    color: widget.color,
    child: Stack(
      children: [
        if (widget.underlay case final underlay?)
          Positioned.fill(child: underlay),
        ChordDiagram(
          chord: widget.chord,
          instrument: widget.instrument,
          elevation: 0,
          onTap: () {
            _play(StrumStyle.down);
            widget.tapHint(context);
          },
          onLongPress: () => _play(StrumStyle.arpeggio),
        ),
      ],
    ),
  );
}
