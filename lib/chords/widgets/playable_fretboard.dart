import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:harcapp_core/audio/playback.dart';
import 'package:harcapp_core/audio/sample_player.dart';

import '../audio/chord_score.dart';
import '../audio/chord_sound.dart';
import '../model/chord.dart';
import '../model/chord_voicing.dart';
import '../model/instrument.dart';
import '../model/strum_plan.dart';
import 'fretboard.dart';
import 'sound_feedback.dart';

/// A [Fretboard] that sounds: a finger slid across the strings plays each
/// string it crosses, a tap plays the whole chord, a hold picks it string by
/// string. A chord with several fingerings shows them side by side, with dots
/// over the board to move between them. Its strings light up whenever they
/// sound, whatever plays them (a chord tile, a progression).
class PlayableFretboard extends StatefulWidget {
  /// A comfortable height of the neck.
  static const double defaultHeight = 144;

  final double height;
  final InstrumentType instrument;

  /// The fingerings of the chord; empty when there is no chord to show.
  final List<Chord> variants;
  final int variant;
  final void Function(int variant)? onVariantChanged;

  /// Square and edge to edge, without margins: for a fretboard that fills the
  /// width of a dialog.
  final bool flush;

  /// What plays it; the app's chord sound by default.
  final ChordSound? sound;

  /// Shown after a tap; by default that a hold picks the strings.
  final void Function(BuildContext context) tapHint;

  /// Tells that the chord could not sound, and why.
  final void Function(BuildContext context, String reason) onError;

  const PlayableFretboard({
    required this.instrument,
    required this.variants,
    this.height = defaultHeight,
    this.variant = 0,
    this.onVariantChanged,
    this.flush = false,
    this.sound,
    this.tapHint = showHoldHint,
    this.onError = showSoundError,
    super.key,
  });

  @override
  State<PlayableFretboard> createState() => _PlayableFretboardState();
}

class _PlayableFretboardState extends State<PlayableFretboard> {
  /// How long a string glows once hit.
  static const Duration _glow = Duration(milliseconds: 180);

  ChordSound get _sound => widget.sound ?? ChordSound.instance;

  /// What each fingering sounds like.
  List<ChordVoicing> _voicings = const [];

  /// The recordings of the chord shown, kept loaded.
  SampleLease? _lease;

  /// The strings glowing, with the chord each was hit in: a string glows only
  /// while the board shows that chord. A string is hit as the chord's sound
  /// plays, which may be just before the board has turned to it.
  final Map<int, ChordVoicing> _lit = {};
  final Map<int, Timer> _glowTimers = {};
  StreamSubscription<StringHit>? _hits;

  late final PageController _pages;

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
    _holdShown();
  }

  /// Keeps the recordings of the chord shown loaded: a touch plays at once.
  void _holdShown() {
    final old = _lease;
    _lease = switch (_voicing) {
      null => null,
      final shown => _sound.hold(shown),
    };
    // Let go after taking the new ones: what both share stays loaded.
    old?.release();
  }

  @override
  void initState() {
    super.initState();
    _pages = PageController(initialPage: _index);
    _updateVoicings();
    _hits = _sound.hits.listen(_hit);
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
    if (oldWidget.sound != widget.sound) {
      _hits?.cancel();
      _hits = _sound.hits.listen(_hit);
    }

    final sameChords = listEquals(oldWidget.variants, widget.variants);
    if (!sameChords ||
        oldWidget.instrument != widget.instrument ||
        oldWidget.sound != widget.sound)
      _updateVoicings();
    else if (oldWidget.variant != widget.variant)
      _holdShown();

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
    _hits?.cancel();
    for (final t in _glowTimers.values) t.cancel();
    _lease?.release();
    _pages.dispose();
    super.dispose();
  }

  void _hit(StringHit hit) {
    if (!mounted) return;
    setState(() => _lit[hit.string] = hit.voicing);
    _glowTimers[hit.string]?.cancel();
    _glowTimers[hit.string] = Timer(_glow, () {
      if (mounted) setState(() => _lit.remove(hit.string));
    });
  }

  /// The strings of [voicing] glowing now.
  Set<int> _litOf(ChordVoicing voicing) => {
    for (final MapEntry(key: string, value: hitIn) in _lit.entries)
      if (hitIn == voicing) string,
  };

  void _pluck(int string, double velocity) {
    final v = _voicing;
    if (v == null) return;
    _sound.playString(v, string, velocity: velocity).done.then((end) {
      if (end is! PlaybackFailed) {
        _slideFailureShown = false;
        return;
      }
      if (_slideFailureShown || !mounted) return;
      _slideFailureShown = true;
      widget.onError(context, end.reason);
    });
  }

  void _strumShown(StrumStyle style) {
    final v = _voicing;
    if (v == null) return;
    _sound.strum(v, style).done.then((end) {
      if (end case PlaybackFailed(:final reason) when mounted)
        widget.onError(context, reason);
    });
  }

  void _tapped() {
    if (_voicing == null) return;
    _strumShown(StrumStyle.down);
    widget.tapHint(context);
  }

  void _moveVariant(int by) {
    final count = widget.variants.length;
    if (count < 2) return;
    widget.onVariantChanged?.call((widget.variant + by) % count);
  }

  Widget _page(int i) {
    final count = widget.variants.length;
    final voicing = count == 0 ? null : _voicings[i];
    final current = i == _index;
    final board = Fretboard(
      height: widget.height,
      instrument: widget.instrument,
      chord: count == 0 ? null : widget.variants[i],
      flush: widget.flush,
      litStrings: current && voicing != null ? _litOf(voicing) : const {},
      onStringStrummed: current && voicing != null ? _pluck : null,
    );
    if (!current) return board;
    // A tap plays the whole chord, a hold picks it string by string.
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTapDown: (_) => _sound.player.warmUp(),
      onTap: _tapped,
      onLongPress: () => _strumShown(StrumStyle.arpeggio),
      child: board,
    );
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.variants.length;

    // The fingerings sit side by side; the dots on the board show which one is
    // shown and move between them.
    return Stack(
      children: [
        SizedBox(
          height: Fretboard.totalHeight(widget.height, flush: widget.flush),
          child: PageView.builder(
            controller: _pages,
            clipBehavior: Clip.none,
            // Moved by the arrows and dots only: a finger across the board
            // plays its strings.
            physics: const NeverScrollableScrollPhysics(),
            itemCount: count == 0 ? 1 : count,
            itemBuilder:
                (_, i) => Align(alignment: Alignment.topCenter, child: _page(i)),
          ),
        ),
        if (count > 1)
          Positioned(
            left: 0,
            right: 0,
            bottom: Fretboard.belowStrings(flush: widget.flush) + 6,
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
