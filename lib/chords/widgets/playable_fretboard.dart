import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:harcapp_core/audio/sample_player.dart';

import '../audio/chord_score.dart';
import '../audio/chord_sound.dart';
import '../model/chord.dart';
import '../model/chord_voicing.dart';
import '../model/instrument.dart';
import '../model/strum_plan.dart';
import 'fretboard.dart';
import 'hold_hint.dart';

/// [Fretboard], który brzmi: palec przesunięty po strunach gra każdą
/// przekroczoną strunę, stuknięcie gra cały akord, przytrzymanie gra go struna po
/// strunie. Akord z kilkoma palcowaniami pokazuje je obok siebie, z kropkami
/// nad gryfem do przełączania. Jego struny świecą, gdy tylko
/// brzmią, niezależnie od tego, co je gra (kafelek akordu, progresja).
class PlayableFretboard extends StatefulWidget {
  /// Wygodna wysokość gryfu.
  static const double defaultHeight = 144;

  final double height;
  final InstrumentType instrument;

  /// Palcowania akordu; pusta lista, gdy nie ma akordu do pokazania.
  final List<Chord> variants;
  final int variant;
  final void Function(int variant)? onVariantChanged;

  /// Kwadratowy i od krawędzi do krawędzi, bez marginesów: dla gryfu, który wypełnia
  /// szerokość okna dialogowego.
  final bool flush;

  /// Co go gra; domyślnie dźwięk akordów aplikacji.
  final ChordSound? sound;

  /// Pokazywane po stuknięciu; domyślnie, że przytrzymanie gra struny po kolei.
  final void Function(BuildContext context) tapHint;

  const PlayableFretboard({
    required this.instrument,
    required this.variants,
    this.height = defaultHeight,
    this.variant = 0,
    this.onVariantChanged,
    this.flush = false,
    this.sound,
    this.tapHint = showHoldHint,
    super.key,
  });

  @override
  State<PlayableFretboard> createState() => _PlayableFretboardState();
}

class _PlayableFretboardState extends State<PlayableFretboard> {
  /// Jak długo struna świeci po uderzeniu.
  static const Duration _glow = Duration(milliseconds: 180);

  ChordSound get _sound => widget.sound ?? ChordSound.instance;

  /// Jak brzmi każde palcowanie.
  List<ChordVoicing> _voicings = const [];

  /// Nagrania pokazanego akordu, trzymane załadowane.
  SampleLease? _lease;

  /// Świecące struny, z akordem, w którym każda została uderzona: struna świeci
  /// tylko wtedy, gdy gryf pokazuje ten akord. Struna jest uderzana, gdy gra dźwięk
  /// akordu, co może być tuż przed tym, jak gryf się do niego przełączy.
  final Map<int, ChordVoicing> _lit = {};
  final Map<int, Timer> _glowTimers = {};
  StreamSubscription<StringHit>? _hits;

  late final PageController _pages;

  static int _clamped(List<Chord> variants, int variant) =>
      variants.isEmpty ? 0 : variant.clamp(0, variants.length - 1);

  int get _index => _clamped(widget.variants, widget.variant);

  /// Pokazany akord, null, gdy go brak.
  ChordVoicing? get _voicing => _voicings.isEmpty ? null : _voicings[_index];

  void _updateVoicings() {
    _voicings = [
      for (final c in widget.variants)
        ChordVoicing.fromChord(c, widget.instrument),
    ];
    _holdShown();
  }

  /// Trzyma nagrania pokazanego akordu załadowane: dotyk gra od razu.
  void _holdShown() {
    final old = _lease;
    _lease = switch (_voicing) {
      null => null,
      final shown => _sound.hold(shown),
    };
    // Puść po wzięciu nowych: to, co oba mają wspólne, zostaje załadowane.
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
      // Inny akord: pokaż jego palcowanie od razu, bez przesuwania.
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

  /// Struny [voicing] świecące teraz.
  Set<int> _litOf(ChordVoicing voicing) => {
    for (final MapEntry(key: string, value: hitIn) in _lit.entries)
      if (hitIn == voicing) string,
  };

  void _pluck(int string, double velocity) {
    final v = _voicing;
    if (v != null) _sound.playString(v, string, velocity: velocity);
  }

  void _strumShown(StrumStyle style) {
    final v = _voicing;
    if (v != null) _sound.strum(v, style);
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
    // Stuknięcie gra cały akord, przytrzymanie gra go struna po strunie.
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

    // Palcowania leżą obok siebie; kropki na gryfie pokazują, które jest
    // pokazane, i przełączają między nimi.
    return Stack(
      children: [
        SizedBox(
          height: Fretboard.totalHeight(widget.height, flush: widget.flush),
          child: PageView.builder(
            controller: _pages,
            clipBehavior: Clip.none,
            // Przesuwane tylko strzałkami i kropkami: palec przesunięty po gryfie
            // gra jego struny.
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

/// Kropki nad gryfem, po jednej na palcowanie akordu.
class _VariantDots extends StatelessWidget {
  final int count;
  final int index;
  final void Function(int index) onSelect;

  /// Przesuwa o jedno palcowanie, w kółko: -1 wstecz, 1 naprzód.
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
