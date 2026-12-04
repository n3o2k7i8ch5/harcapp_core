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

/// The fretboard of the chord shown, the progression under it (the strip)
/// with its play button, and a bar with the tempo, the instrument and the
/// explanation of the fingers. What it shows and plays is the
/// [controller]'s.
///
/// Its arrows: up and down strum the chord shown (across the strings in the
/// arrow's direction), left and right move to the chord next to it.
class ChordPlayer extends StatefulWidget {
  final ChordPlayerController controller;

  /// Opens the explanation of the fingers; null — no button for it.
  final VoidCallback? onInfo;

  /// The instrument switched here. Without it the player switches its
  /// [controller] itself; with it, it only tells, and whoever owns the
  /// instrument sets it on the [controller].
  final ValueChanged<InstrumentType>? onInstrumentChanged;

  /// Whether it is part of another view rather than a dialog of its own (see
  /// [ChordCard.embedded]); its fretboard and chords are then in line with
  /// the view's content, a margin from its edges.
  final bool embedded;

  /// A button of whoever uses it, in the strip, before the play button.
  final Widget? stripAction;

  /// What whoever uses it shows under the strip.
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
  /// How long the tempo menu stays open when the tempo is left alone.
  static const _tempoMenuTime = Duration(seconds: 4);

  ChordPlayerController get _controller => widget.controller;

  /// The chord the strip was last brought to.
  int? _scrolledTo;

  /// The chord whose time runs while playing, and the one before it, whose
  /// full bar fades out; [_seenChordsStarted] tells a new chord.
  int? _sounding;
  int? _previous;
  int _seenChordsStarted = 0;

  bool _showingTempo = false;
  Timer? _tempoMenuTimer;

  /// A key per chord of the strip, to scroll to it.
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
    // Another chord leaves the strip where it is.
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

  /// Brings the chord shown to the middle of the strip.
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

  /// Opens or closes the tempo menu. Open, it closes by itself when the tempo
  /// is left alone for a while.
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
    // Dragging keeps the menu open.
    _setTempoMenu(true);
  }

  void _setInstrument(InstrumentType instrument) {
    if (widget.onInstrumentChanged case final tell?)
      tell(instrument);
    else
      _controller.instrument = instrument;
  }

  /// Takes the arrows (see [ChordPlayer]). Clicking in the player gives it
  /// the keyboard (from the text a field had), as does opening it.
  final FocusNode _focus = FocusNode(debugLabel: 'ChordPlayer');

  KeyEventResult _key(FocusNode _, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final bool repeat = event is KeyRepeatEvent;
    switch (event.logicalKey) {
      // The arrow goes across the strings as they are drawn, the bass at the
      // bottom: down is from the treble, up from the bass.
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
    // The bar spans the whole width, so its buttons stay at the edge.
    child: Padding(
      padding: EdgeInsets.symmetric(
        horizontal: widget.embedded ? Dimen.defMarg : 0,
      ),
      child: _content(),
    ),
  );

  /// In place of the fretboard, when there is no chord to show.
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
      // Over the top of the fretboard, so opening it moves nothing.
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
    // The tile plays it; the player shows it, stopping the progression.
    onPlayChord: _controller.showAt,
    // Nothing to play on this instrument: the button is off.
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
    // A new tempo applies from the chord that is sounding.
    onChangeEnd: _controller.applyTempo,
  );
}

/// The progression, left-aligned, with the play button at its end. The chord
/// that sounds is marked, and while it sounds a bar fills its whole surface
/// over the time it lasts, so the next chord is seen coming.
class _ProgressionStrip extends StatelessWidget {
  final List<Chord> chords;
  final InstrumentType instrument;
  final ChordSound sound;

  /// The chord shown; null when another chord is shown.
  final int? current;

  /// The chord whose time is running, and the one before it; null when not
  /// playing.
  final int? sounding;
  final int? previous;

  /// Restarts the progress bar with each chord.
  final int chordsStarted;

  /// How long a chord lasts.
  final Duration step;
  final bool playing;

  /// A key per chord, to scroll to it.
  final GlobalKey Function(int index) itemKey;

  /// The chord [index] was played on its tile.
  final void Function(int index) onPlayChord;
  final VoidCallback? onTogglePlaying;

  /// See [ChordPlayer.stripAction].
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

  // The chords themselves fade: nothing is painted over the buttons next to
  // them (their splash).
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
    // The mark fades from one chord to the next.
    underlay: AnimatedOpacity(
      opacity: i == current ? 1 : 0,
      duration: const Duration(milliseconds: 250),
      child: _mark(context, i),
    ),
  );

  /// Marks the chord [i]: the hint, and the progress on it.
  Widget _mark(BuildContext context, int i) {
    final color = accent_(context);
    return Stack(
      // Both layers cover the whole chord.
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
          // The chord that just ended: its full bar fades out with its hint.
          ColoredBox(color: color.withValues(alpha: .3)),
      ],
    );
  }
}

/// The tempo slider, in a card of its own. It slides down and fades in when
/// [visible], and back out when not; it stays in the tree, so both ways are
/// animated.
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
      // Shown in a bubble only while the tempo is dragged.
      label: '${bpm.round()} BPM',
      onChanged: onChanged,
      onChangeEnd: (_) => onChangeEnd(),
    ),
  );
}
