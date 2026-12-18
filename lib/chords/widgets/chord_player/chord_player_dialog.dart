import 'package:flutter/material.dart';
import 'package:harcapp_core/comm_widgets/dialog/route.dart';
import 'package:harcapp_core/values/dimen.dart';

import '../../audio/chord_sound.dart';
import '../../model/instrument.dart';
import 'chord_player.dart';
import 'chord_player_controller.dart';
import 'fingers_info.dart';

/// Otwiera gryf do grania. Przy jednym akordzie to po prostu ten akord; przy
/// progresji ma też przycisk odtwarzania/pauzy i menu tempa oraz pokazuje
/// każdy akord, gdy brzmi. Wszystko, co brzmiało wcześniej, milknie. [selected] to
/// akord, od którego się zaczyna, pierwszy o tej nazwie; domyślnie pierwszy.
/// [instrument] można zmienić w dialogu, [onInstrumentChanged]
/// jest o tym informowany. [footer] trafia pod odtwarzacz, w pozostałe miejsce (słowa
/// piosenki).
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

/// Dialog: odtwarzacz, a pod nim [footer]. Objaśnienie
/// palców zajmuje miejsce odtwarzacza w tym samym dialogu, więc jest jedno
/// tło.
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

  /// Czy zamiast odtwarzacza pokazane jest objaśnienie palców.
  bool _showingInfo = false;

  /// Płynnie pokazuje to z odtwarzacza i objaśnienia, co jest widoczne.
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
    // Wstecz najpierw opuszcza objaśnienie, dopiero potem dialog.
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
              // Tylko ukryty pod objaśnieniem: jego akord i odtwarzanie zostają.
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
        // Dialog jest właścicielem instrumentu, gdy jest otwarty, i przekazuje go dalej.
        onInstrumentChanged: (instrument) {
          _controller.instrument = instrument;
          widget.onInstrumentChanged?.call(instrument);
        },
      ),
      if (widget.footer case final footer?)
        // Zajmuje pozostałe miejsce pod odtwarzaczem.
        Flexible(
          child: Padding(
            padding: const EdgeInsets.only(top: Dimen.sideMarg),
            child: footer,
          ),
        ),
    ],
  );
}
