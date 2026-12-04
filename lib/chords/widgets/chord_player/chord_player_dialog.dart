import 'package:flutter/material.dart';
import 'package:harcapp_core/comm_widgets/dialog/route.dart';
import 'package:harcapp_core/values/dimen.dart';

import '../../audio/chord_sound.dart';
import '../../model/instrument.dart';
import 'chord_player.dart';
import 'chord_player_controller.dart';
import 'fingers_info.dart';

/// Opens a fretboard to play on. With one chord it is just that chord; with a
/// progression it also has a play/pause button and a tempo menu, and shows
/// each chord as it sounds. Whatever was sounding before stops. [selected] is
/// the chord to start with, the first one of that name; default is the first.
/// The [instrument] can be switched in the dialog, [onInstrumentChanged]
/// is told. A [footer] goes under the player, in the room left (a song's
/// words).
Future<void> showChordPlayer(
  BuildContext context,
  List<String> names, {
  required InstrumentType instrument,
  ValueChanged<InstrumentType>? onInstrumentChanged,
  String? selected,
  Widget? footer,
  ChordSound? sound,
}) {
  (sound ?? ChordSound.instance).stop();
  return openDialogRoute(
    context: context,
    builder:
        (context) => SafeArea(
          child: _PlayerDialog(
            names,
            instrument: instrument,
            onInstrumentChanged: onInstrumentChanged,
            selected: selected,
            footer: footer,
            sound: sound,
          ),
        ),
  );
}

/// The dialog: the player, and under it the [footer]. The explanation of the
/// fingers takes the player's place inside the same dialog, so there is one
/// backdrop.
class _PlayerDialog extends StatefulWidget {
  final List<String> names;
  final InstrumentType instrument;
  final ValueChanged<InstrumentType>? onInstrumentChanged;
  final String? selected;
  final Widget? footer;
  final ChordSound? sound;

  const _PlayerDialog(
    this.names, {
    required this.instrument,
    required this.onInstrumentChanged,
    required this.selected,
    required this.footer,
    required this.sound,
  });

  @override
  State<_PlayerDialog> createState() => _PlayerDialogState();
}

class _PlayerDialogState extends State<_PlayerDialog>
    with SingleTickerProviderStateMixin {
  late final ChordPlayerController _controller = ChordPlayerController(
    widget.names,
    instrument: widget.instrument,
    selected: widget.selected,
    sound: widget.sound,
  );

  /// Whether the explanation of the fingers is shown instead of the player.
  bool _showingInfo = false;

  /// Fades in whichever of the player and the explanation is shown.
  late final AnimationController _fade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
    value: 1,
  );

  void _setInfo(bool value) {
    setState(() => _showingInfo = value);
    _fade.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    // Back leaves the explanation first, and only then the dialog.
    canPop: !_showingInfo,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _setInfo(false);
    },
    child: Center(
      child: Padding(
        padding: const EdgeInsets.all(Dimen.sideMarg),
        child: FadeTransition(
          opacity: _fade,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Only hidden under the explanation: its chord and playback stay.
              Offstage(offstage: _showingInfo, child: _controllerAndFooter()),
              if (_showingInfo) FingersInfoCard(onBack: () => _setInfo(false)),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _controllerAndFooter() => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ChordPlayer(
        controller: _controller,
        onInfo: () => _setInfo(true),
        // The dialog owns the instrument while open, and tells it on.
        onInstrumentChanged: (instrument) {
          _controller.instrument = instrument;
          widget.onInstrumentChanged?.call(instrument);
        },
      ),
      if (widget.footer case final footer?)
        // Takes the room left under the player.
        Flexible(
          child: Padding(
            padding: const EdgeInsets.only(top: Dimen.sideMarg),
            child: footer,
          ),
        ),
    ],
  );
}
