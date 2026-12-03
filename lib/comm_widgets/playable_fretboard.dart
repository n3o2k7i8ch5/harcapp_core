import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:harcapp_core/comm_widgets/app_card.dart';
import 'package:harcapp_core/comm_widgets/app_toast.dart';

import 'chord.dart';
import 'chord_sound.dart';
import 'chord_voicing.dart';
import 'fretboard.dart';
import 'instrument_type.dart';
import 'strum_plan.dart';

bool _holdHintShown = false;

/// Tells that a tap plays the whole chord and only a hold picks its strings;
/// once per run of the app.
void showHoldHint(BuildContext context, {bool top = false}) {
  if (_holdHintShown) return;
  _holdHintShown = true;
  showAppToast(
    context,
    text: 'Przytrzymaj, żeby zagrać po strunie',
    bottom: !top,
    topPadding: top ? MediaQuery.paddingOf(context).top + 12 : null,
    bottomPadding: top ? 0 : null,
  );
}

/// Drives a [PlayableFretboard] from outside: strums the chord it shows, or
/// lights strings that something else (a progression) is sounding.
class PlayableFretboardController {
  _PlayableFretboardState? _board;

  /// Plays the chord shown: a tap strums it, a hold picks it string by string.
  void strum([StrumStyle style = StrumStyle.down]) =>
      _board?._strumShown(style);

  /// Plays the chord the board shows after the next frame: for a caller that
  /// has just changed which chord that is.
  void strumNextFrame(StrumStyle style) =>
      WidgetsBinding.instance.addPostFrameCallback((_) => strum(style));

  /// Lights the strings of [plan] at their times, without a sound; for a chord
  /// that is sounding on its own.
  void highlight(List<StrumNote> plan) => _board?._highlight(plan);

  /// Puts the lights out.
  void clearHighlight() => _board?._clearHighlight();
}

/// A [Fretboard] that sounds: a finger slid across the strings plays each
/// string it crosses, a tap plays the whole chord, a hold picks it string by
/// string. A chord with several fingerings shows them side by side, with dots
/// over the board to move between them. The chord itself can also be played
/// from outside, see [PlayableFretboardController].
class PlayableFretboard extends StatefulWidget {
  /// A comfortable height of the neck.
  static const double defaultHeight = 144;

  final double height;
  final InstrumentType instrument;

  /// The fingerings of the chord; empty when there is no chord to show.
  final List<Chord> variants;
  final int variant;
  final void Function(int variant)? onVariantChanged;

  /// Lets the parent strum the chord and light its strings.
  final PlayableFretboardController? controller;

  /// Square and edge to edge, without margins: for a fretboard that fills the
  /// width of a dialog.
  final bool flush;

  /// Whether the hint about holding appears at the top of the screen instead
  /// of the bottom.
  final bool hintOnTop;

  const PlayableFretboard({
    required this.instrument,
    required this.variants,
    this.height = defaultHeight,
    this.variant = 0,
    this.onVariantChanged,
    this.controller,
    this.flush = false,
    this.hintOnTop = false,
    super.key,
  });

  @override
  State<PlayableFretboard> createState() => _PlayableFretboardState();
}

class _PlayableFretboardState extends State<PlayableFretboard> {
  /// What each fingering sounds like.
  List<ChordVoicing> _voicings = const [];

  /// The strings drawn as sounding.
  final Set<int> _lit = {};

  late final PageController _pages;

  final List<Timer> _timers = [];

  /// A failed slide is reported once, not for every string it crosses.
  bool _slideFailureShown = false;

  static int _clamped(List<Chord> variants, int variant) =>
      variants.isEmpty ? 0 : variant.clamp(0, variants.length - 1);

  int get _index => _clamped(widget.variants, widget.variant);

  /// The chord shown, null when there is none.
  ChordVoicing? get _voicing => _voicings.isEmpty ? null : _voicings[_index];

  void _updateVoicings() {
    _voicings = [
      for (final c in widget.variants)
        ChordVoicing.fromChord(c, widget.instrument),
    ];
    final shown = _voicing;
    if (shown != null) ChordSound.instance.prepare(shown);
  }

  @override
  void initState() {
    super.initState();
    _pages = PageController(initialPage: _index);
    _updateVoicings();
    widget.controller?._board = this;
  }

  Future<void> _goTo(int index) async {
    if (!_pages.hasClients) return;
    if ((_pages.page ?? index.toDouble()).round() == index) return;
    await _pages.animateToPage(
      index,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void didUpdateWidget(PlayableFretboard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      if (oldWidget.controller?._board == this)
        oldWidget.controller?._board = null;
      widget.controller?._board = this;
    }

    final sameChords = listEquals(oldWidget.variants, widget.variants);
    if (!sameChords || oldWidget.instrument != widget.instrument)
      _updateVoicings();
    else if (oldWidget.variant != widget.variant) {
      final shown = _voicing;
      if (shown != null) ChordSound.instance.prepare(shown);
    }

    if (!sameChords) {
      // Another chord: show its fingering at once, no sliding.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _pages.hasClients) _pages.jumpToPage(_index);
      });
    } else if (oldWidget.variant != widget.variant) {
      _goTo(_index);
    }
  }

  @override
  void dispose() {
    if (widget.controller?._board == this) widget.controller?._board = null;
    for (final t in _timers) t.cancel();
    _pages.dispose();
    super.dispose();
  }

  void _light(int string, {Duration delay = Duration.zero}) {
    _timers.add(
      Timer(delay, () {
        if (!mounted) return;
        setState(() => _lit.add(string));
        _timers.add(
          Timer(const Duration(milliseconds: 180), () {
            if (mounted) setState(() => _lit.remove(string));
          }),
        );
      }),
    );
    _timers.removeWhere((t) => !t.isActive);
  }

  /// Lights the strings of [plan] when they are hit; the sound is not ours.
  void _highlight(List<StrumNote> plan) {
    for (final n in plan) _light(n.string, delay: n.at);
  }

  void _clearHighlight() {
    for (final t in _timers) t.cancel();
    _timers.clear();
    if (mounted && _lit.isNotEmpty) setState(_lit.clear);
  }

  void _reportFailure() {
    if (!mounted) return;
    showAppToast(
      context,
      text: 'Nie udało się zagrać dźwięku: ${ChordSound.instance.lastError}',
    );
  }

  void _pluck(int string, double velocity) {
    final v = _voicing;
    if (v == null || v.isMuted(string)) return;
    _light(string);
    ChordSound.instance.playString(v, string, velocity: velocity).then((
      played,
    ) {
      if (played) {
        _slideFailureShown = false;
        return;
      }
      if (_slideFailureShown) return;
      _slideFailureShown = true;
      _reportFailure();
    });
  }

  void _strumShown(StrumStyle style) {
    final v = _voicing;
    if (v == null) return;
    // The strings light up when the chord begins to sound.
    ChordSound.instance.strum(v, style, onStart: _highlight).then((played) {
      if (!played) _reportFailure();
    });
  }

  void _tapped() {
    if (_voicing == null) return;
    _strumShown(StrumStyle.down);
    showHoldHint(context, top: widget.hintOnTop);
  }

  void _moveVariant(int by) {
    final count = widget.variants.length;
    if (count < 2) return;
    widget.onVariantChanged?.call((widget.variant + by) % count);
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.variants.length;
    final boardMargin = widget.flush ? 0.0 : AppCard.normMargVal;

    Widget page(int i) {
      final voicing = count == 0 ? null : _voicings[i];
      final current = i == _index;
      final board = Fretboard(
        height: widget.height,
        stringCount: widget.instrument.stringCount,
        chord: count == 0 ? null : widget.variants[i],
        flush: widget.flush,
        mutedStrings:
            voicing == null
                ? null
                : [
                  for (int s = 0; s < voicing.stringCount; s++)
                    voicing.isMuted(s),
                ],
        litStrings: current ? _lit : const {},
        onStringStrummed: current && voicing != null ? _pluck : null,
      );
      if (!current) return board;
      // A tap plays the whole chord, a hold picks it string by string.
      return GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: _tapped,
        onLongPress: () => _strumShown(StrumStyle.arpeggio),
        child: board,
      );
    }

    // The fingerings sit side by side; the dots on the board show which one is
    // shown and move between them.
    return Stack(
      children: [
        SizedBox(
          height: widget.height + fretRulerHeight + boardMargin,
          child: PageView.builder(
            controller: _pages,
            clipBehavior: Clip.none,
            // Moved by the arrows and dots only: a finger across the board
            // plays its strings.
            physics: const NeverScrollableScrollPhysics(),
            itemCount: count == 0 ? 1 : count,
            itemBuilder:
                (_, i) => Align(alignment: Alignment.topCenter, child: page(i)),
          ),
        ),
        if (count > 1)
          Positioned(
            left: 0,
            right: 0,
            bottom: boardMargin + fretRulerHeight + 6,
            child: Center(
              child: _VariantDots(
                count: count,
                index: _index,
                onSelect: (i) => widget.onVariantChanged?.call(i),
                onStep: _moveVariant,
              ),
            ),
          ),
      ],
    );
  }
}

/// Dots over the fretboard, one per fingering of the chord.
class _VariantDots extends StatelessWidget {
  final int count;
  final int index;
  final void Function(int index) onSelect;

  /// Moves by one fingering, around the ends: -1 back, 1 forward.
  final void Function(int by) onStep;

  const _VariantDots({
    required this.count,
    required this.index,
    required this.onSelect,
    required this.onStep,
  });

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Colors.black38,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _arrow(Icons.chevron_left, -1),
        for (int i = 0; i < count; i++)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onSelect(i),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: i == index ? 18 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: i == index ? Colors.white : Colors.white54,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
        _arrow(Icons.chevron_right, 1),
      ],
    ),
  );

  Widget _arrow(IconData icon, int by) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: () => onStep(by),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Icon(icon, size: 22, color: Colors.white),
    ),
  );
}
