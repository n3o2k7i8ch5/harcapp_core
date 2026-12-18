import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:harcapp_core/comm_classes/app_text_style.dart';
import 'package:harcapp_core/comm_classes/color_pack.dart';
import 'package:harcapp_core/comm_widgets/app_button.dart';
import 'package:harcapp_core/comm_widgets/app_card.dart';
import 'package:harcapp_core/comm_widgets/scroll_edge_fade.dart';
import 'package:harcapp_core/values/dimen.dart';

import '../../audio/chord_sound.dart';
import '../../model/chord.dart';
import '../../model/instrument.dart';
import '../../model/strum_plan.dart';
import '../chord_draw_bar.dart';
import '../chord_tile.dart';
import '../instrument_button.dart';
import '../playable_fretboard.dart';
import 'chord_player_controller.dart';
import 'chord_card.dart';
import 'fingers_info.dart';

/// Gryf pokazanego akordu, pod nim progresja (pasek)
/// z przyciskiem odtwarzania oraz pasek z tempem, instrumentem i
/// objaśnieniem palców. To, co pokazuje i gra, należy do
/// [controller].
///
/// Jego strzałki: góra i dół uderzają pokazany akord (w poprzek strun w
/// kierunku strzałki), lewo i prawo przechodzą do sąsiedniego akordu.
class ChordPlayer extends StatefulWidget {
  final ChordPlayerController controller;

  /// Otwiera objaśnienie palców; null — brak przycisku.
  final VoidCallback? onInfo;

  /// Tu przełączany instrument. Bez tego odtwarzacz sam przełącza swój
  /// [controller]; z tym tylko o tym informuje, a kto jest właścicielem
  /// instrumentu, ustawia go w [controller].
  final ValueChanged<InstrumentType>? onInstrumentChanged;

  /// Czy jest częścią innego widoku, a nie własnym dialogiem (zob.
  /// [ChordCard.embedded]); jego gryf i akordy są wtedy w linii
  /// z treścią widoku, w pewnym odstępie od jego krawędzi.
  final bool embedded;

  /// Przycisk tego, kto go używa, w pasku, przed przyciskiem odtwarzania.
  final Widget? stripAction;

  /// To, co ten, kto go używa, pokazuje pod paskiem.
  final Widget? belowStrip;

  const ChordPlayer({
    required this.controller,
    this.onInfo,
    this.onInstrumentChanged,
    this.embedded = false,
    this.stripAction,
    this.belowStrip,
    super.key,
  });

  @override
  State<ChordPlayer> createState() => _ChordPlayerState();
}

class _ChordPlayerState extends State<ChordPlayer> {
  /// Jak długo menu tempa pozostaje otwarte, gdy tempa nikt nie rusza.
  static const _tempoMenuTime = Duration(seconds: 4);

  ChordPlayerController get _controller => widget.controller;

  /// Akord, do którego pasek został ostatnio doprowadzony.
  int? _scrolledTo;

  /// Akord, którego czas leci podczas grania, i ten przed nim, którego
  /// pełny pasek zanika; [_seenChordsStarted] mówi o nowym akordzie.
  int? _sounding;
  int? _previous;
  int _seenChordsStarted = 0;

  bool _showingTempo = false;
  Timer? _tempoMenuTimer;

  /// Klucz na akord paska, do przewijania do niego.
  final Map<int, GlobalKey> _itemKeys = {};

  GlobalKey _itemKey(int i) => _itemKeys.putIfAbsent(i, GlobalKey.new);

  @override
  void initState() {
    super.initState();
    _controller.addListener(_changed);
    _scrolledTo = _controller.index;
    if ((_scrolledTo ?? 0) > 0) _scrollToCurrent();
  }

  @override
  void didUpdateWidget(ChordPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller == widget.controller) return;
    oldWidget.controller.removeListener(_changed);
    widget.controller.addListener(_changed);
  }

  @override
  void dispose() {
    _tempoMenuTimer?.cancel();
    _focus.dispose();
    _controller.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    setState(_followPlaying);
    // Inny akord zostawia pasek tam, gdzie jest.
    final index = _controller.index;
    if (index == null || index == _scrolledTo) return;
    _scrolledTo = index;
    _scrollToCurrent();
  }

  void _followPlaying() {
    if (!_controller.playing) {
      _sounding = _previous = null;
      return;
    }
    if (_controller.chordsStarted == _seenChordsStarted) return;
    _seenChordsStarted = _controller.chordsStarted;
    _previous = _sounding;
    _sounding = _controller.index;
  }

  /// Doprowadza pokazany akord na środek paska.
  void _scrollToCurrent() => WidgetsBinding.instance.addPostFrameCallback((_) {
    final ctx = _itemKeys[_controller.index]?.currentContext;
    if (ctx != null && ctx.mounted)
      Scrollable.ensureVisible(
        ctx,
        alignment: .5,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
  });

  /// Otwiera lub zamyka menu tempa. Otwarte, zamyka się samo, gdy tempa
  /// nikt przez chwilę nie rusza.
  void _setTempoMenu(bool value) {
    _tempoMenuTimer?.cancel();
    if (value)
      _tempoMenuTimer = Timer(_tempoMenuTime, () {
        if (mounted) setState(() => _showingTempo = false);
      });
    setState(() => _showingTempo = value);
  }

  void _setTempo(double bpm) {
    _controller.bpm = bpm;
    // Przeciąganie utrzymuje menu otwarte.
    _setTempoMenu(true);
  }

  void _setInstrument(InstrumentType instrument) {
    if (widget.onInstrumentChanged case final tell?)
      tell(instrument);
    else
      _controller.instrument = instrument;
  }

  /// Przejmuje strzałki (zob. [ChordPlayer]). Kliknięcie w odtwarzaczu daje mu
  /// klawiaturę (od tekstu, który miało pole), tak jak jego otwarcie.
  final FocusNode _focus = FocusNode(debugLabel: 'ChordPlayer');

  KeyEventResult _key(FocusNode _, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final bool repeat = event is KeyRepeatEvent;
    switch (event.logicalKey) {
      // Strzałka idzie w poprzek strun tak, jak są rysowane, bas na
      // dole: w dół to od najcieńszej, w górę od basowej.
      case LogicalKeyboardKey.arrowDown:
        if (!repeat) _controller.strum(StrumStyle.up);
      case LogicalKeyboardKey.arrowUp:
        if (!repeat) _controller.strum(StrumStyle.down);
      case LogicalKeyboardKey.arrowLeft:
        _controller.move(-1);
      case LogicalKeyboardKey.arrowRight:
        _controller.move(1);
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) => Focus(
    focusNode: _focus,
    autofocus: true,
    onKeyEvent: _key,
    child: Listener(
      onPointerDown: (_) => _focus.requestFocus(),
      child: _card(context),
    ),
  );

  Widget _card(BuildContext context) => ChordCard(
    embedded: widget.embedded,
    actions: [
      if (widget.onInfo case final onInfo?) FingersInfoButton(onTap: onInfo),
      AppButton(
        tooltip: 'Tempo',
        icon: Icon(MdiIcons.speedometer),
        color: _showingTempo ? accent_(context) : null,
        onTap: () => _setTempoMenu(!_showingTempo),
      ),
      InstrumentButton(
        value: _controller.instrument,
        onChanged: _setInstrument,
        padding: EdgeInsets.zero,
      ),
    ],
    // Pasek obejmuje całą szerokość, więc jego przyciski zostają przy krawędzi.
    child: Padding(
      padding: EdgeInsets.symmetric(
        horizontal: widget.embedded ? Dimen.defMarg : 0,
      ),
      child: _content(),
    ),
  );

  /// W miejsce gryfu, gdy nie ma akordu do pokazania.
  Widget _noChord(BuildContext context) => Padding(
    padding: const EdgeInsets.all(Dimen.sideMarg),
    child: Text(
      _controller.names.isEmpty
          ? 'Brak chwytów.'
          : 'Nie mam obrazków tych chwytów dla instrumentu: '
              '${_controller.instrument.displayNameGenitive.toLowerCase()}.',
      textAlign: TextAlign.center,
      style: AppTextStyle(
        fontSize: Dimen.textSizeBig,
        color: hintEnab_(context),
      ),
    ),
  );

  Widget _content() => Stack(
    children: [
      Padding(
        padding: const EdgeInsets.only(bottom: Dimen.defMarg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_controller.name == null) _noChord(context) else _fretboard(),
            _strip(),
            if (widget.belowStrip case final below?) below,
          ],
        ),
      ),
      // Nad gryfem, więc jego otwarcie niczego nie przesuwa.
      Positioned(
        top: Dimen.defMarg,
        left: Dimen.defMarg,
        right: Dimen.defMarg,
        child: _tempoMenu(),
      ),
    ],
  );

  Widget _fretboard() => PlayableFretboard(
    instrument: _controller.instrument,
    variants: _controller.variants,
    variant: _controller.variant,
    sound: _controller.sound,
    flush: true,
    onVariantChanged: (v) => _controller.variant = v,
  );

  Widget _strip() => _ProgressionStrip(
    chords: [
      for (int i = 0; i < _controller.playlist.length; i++)
        _controller.chordAt(i),
    ],
    instrument: _controller.instrument,
    sound: _controller.sound,
    current: _controller.index,
    sounding: _sounding,
    previous: _previous,
    chordsStarted: _seenChordsStarted,
    step: _controller.runStep,
    playing: _controller.playing,
    itemKey: _itemKey,
    // Kafelek go gra; odtwarzacz go pokazuje, zatrzymując progresję.
    onPlayChord: _controller.showAt,
    // Nie ma nic do zagrania na tym instrumencie: przycisk jest wyłączony.
    onTogglePlaying:
        _controller.playlist.isEmpty ? null : _controller.togglePlaying,
    action: widget.stripAction,
  );

  Widget _tempoMenu() => _TempoMenu(
    visible: _showingTempo,
    bpm: _controller.bpm,
    min: ChordPlayerController.minBpm,
    max: ChordPlayerController.maxBpm,
    onChanged: _setTempo,
    // Nowe tempo obowiązuje od akordu, który brzmi.
    onChangeEnd: _controller.applyTempo,
  );
}

/// Progresja, wyrównana do lewej, z przyciskiem odtwarzania na końcu. Brzmiący
/// akord jest zaznaczony, a gdy brzmi, pasek wypełnia całą jego powierzchnię
/// przez czas jego trwania, więc widać nadchodzący następny akord.
class _ProgressionStrip extends StatelessWidget {
  final List<Chord> chords;
  final InstrumentType instrument;
  final ChordSound sound;

  /// Pokazany akord; null, gdy pokazany jest inny akord.
  final int? current;

  /// Akord, którego czas biegnie, i ten przed nim; null, gdy nie
  /// gra.
  final int? sounding;
  final int? previous;

  /// Restartuje pasek postępu z każdym akordem.
  final int chordsStarted;

  /// Jak długo trwa akord.
  final Duration step;
  final bool playing;

  /// Klucz na akord, do przewijania do niego.
  final GlobalKey Function(int index) itemKey;

  /// Akord [index] został zagrany na swoim kafelku.
  final void Function(int index) onPlayChord;
  final VoidCallback? onTogglePlaying;

  /// Zob. [ChordPlayer.stripAction].
  final Widget? action;

  const _ProgressionStrip({
    required this.chords,
    required this.instrument,
    required this.sound,
    required this.current,
    required this.sounding,
    required this.previous,
    required this.chordsStarted,
    required this.step,
    required this.playing,
    required this.itemKey,
    required this.onPlayChord,
    required this.onTogglePlaying,
    this.action,
  });

  @override
  Widget build(BuildContext context) => SizedBox(
    height: ChordDrawBar.barHeight(instrument) + 2 * Dimen.defMarg,
    child: Row(
      children: [
        Expanded(child: _chords(context)),
        if (action case final button?) button,
        Padding(
          padding: const EdgeInsets.only(right: Dimen.defMarg),
          child: AppButton(
            tooltip: playing ? 'Pauza' : 'Odtwarzaj',
            icon: Icon(playing ? MdiIcons.pause : MdiIcons.play),
            onTap: onTogglePlaying,
          ),
        ),
      ],
    ),
  );

  // Same akordy blakną: nic nie jest malowane nad przyciskami obok
  // nich (ich efektem dotyku).
  Widget _chords(BuildContext context) => ScrollEdgeFade.content(
    child: Align(
      alignment: Alignment.bottomLeft,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(
          horizontal: AppCard.normMargVal,
          vertical: Dimen.defMarg,
        ),
        child: Row(
          children: [
            for (int i = 0; i < chords.length; i++)
              Padding(
                key: itemKey(i),
                padding: const EdgeInsets.only(right: Dimen.defMarg),
                child: _chord(context, i),
              ),
          ],
        ),
      ),
    ),
  );

  Widget _chord(BuildContext context, int i) => ChordTile(
    chord: chords[i],
    instrument: instrument,
    sound: sound,
    onPlay: (_) => onPlayChord(i),
    // Znacznik blaknie od jednego akordu do następnego.
    underlay: AnimatedOpacity(
      opacity: i == current ? 1 : 0,
      duration: const Duration(milliseconds: 250),
      child: _mark(context, i),
    ),
  );

  /// Zaznacza akord [i]: podpowiedź i postęp na nim.
  Widget _mark(BuildContext context, int i) {
    final color = accent_(context);
    return Stack(
      // Obie warstwy pokrywają cały akord.
      fit: StackFit.expand,
      children: [
        ColoredBox(color: color.withValues(alpha: .25)),
        if (sounding == i)
          TweenAnimationBuilder<double>(
            key: ValueKey(chordsStarted),
            tween: Tween(begin: 0, end: 1),
            duration: step,
            builder:
                (_, t, _) => Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: t,
                    heightFactor: 1,
                    child: ColoredBox(color: color.withValues(alpha: .3)),
                  ),
                ),
          )
        else if (previous == i)
          // Akord, który właśnie się skończył: jego pełny pasek blaknie razem z podpowiedzią.
          ColoredBox(color: color.withValues(alpha: .3)),
      ],
    );
  }
}

/// Suwak tempa, w osobnej karcie. Zjeżdża w dół i pojawia się, gdy
/// [visible], i znika z powrotem, gdy nie; zostaje w drzewie, więc oba kierunki są
/// animowane.
class _TempoMenu extends StatelessWidget {
  static const _fade = Duration(milliseconds: 180);

  final bool visible;
  final double bpm;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;
  final VoidCallback onChangeEnd;

  const _TempoMenu({
    required this.visible,
    required this.bpm,
    required this.min,
    required this.max,
    required this.onChanged,
    required this.onChangeEnd,
  });

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: !visible,
    child: ExcludeSemantics(
      excluding: !visible,
      child: AnimatedSlide(
        offset: visible ? Offset.zero : const Offset(0, -.25),
        duration: _fade,
        curve: Curves.easeOut,
        child: AnimatedOpacity(
          key: const ValueKey('tempoMenu'),
          opacity: visible ? 1 : 0,
          duration: _fade,
          curve: Curves.easeOut,
          child: _card(context),
        ),
      ),
    ),
  );

  Widget _card(BuildContext context) => Material(
    color: cardEnab_(context),
    elevation: AppCard.bigElevation,
    borderRadius: BorderRadius.circular(AppCard.bigRadius),
    child: Row(
      children: [
        const SizedBox(width: Dimen.sideMarg),
        Expanded(child: _slider(context)),
        SizedBox(
          width: 72,
          child: Text(
            '${bpm.round()} BPM',
            textAlign: TextAlign.center,
            style: AppTextStyle(
              fontSize: Dimen.textSizeNormal,
              fontWeight: weightHalfBold,
              color: hintEnab_(context),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _slider(BuildContext context) => SliderTheme(
    data: SliderTheme.of(context).copyWith(
      valueIndicatorColor: accent_(context),
      valueIndicatorTextStyle: AppTextStyle(
        color: background_(context),
        fontWeight: weightHalfBold,
      ),
    ),
    child: Slider(
      value: bpm,
      min: min,
      max: max,
      divisions: (max - min) ~/ 5,
      activeColor: accent_(context),
      inactiveColor: hintEnab_(context),
      // Pokazywany w dymku tylko podczas przeciągania tempa.
      label: '${bpm.round()} BPM',
      onChanged: onChanged,
      onChangeEnd: (_) => onChangeEnd(),
    ),
  );
}
