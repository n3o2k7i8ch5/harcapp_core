import 'package:flutter/material.dart';
import 'package:harcapp_core/comm_classes/app_text_style.dart';
import 'package:harcapp_core/comm_classes/color_pack.dart';
import 'package:harcapp_core/comm_widgets/app_card.dart';
import 'package:harcapp_core/comm_widgets/scroll_edge_fade.dart';
import 'package:harcapp_core/values/dimen.dart';

import '../audio/chord_sound.dart';
import '../model/chord_lookup.dart';
import '../model/chord_name.dart';
import '../model/instrument.dart';
import 'chord_draw_bar.dart';
import 'chord_tile.dart';
import 'hold_hint.dart';

/// Every chord there is for [instrument], to pick one: the twelve roots,
/// then the chosen root as major (top row) and minor (bottom row) — plain,
/// seventh, sixth...
///
/// A chord tapped plays itself and is told to [onSelected]; a root tapped
/// opens its chords and picks its plain major. Which chord is marked is up
/// to whoever uses it ([selected]); the root shown is its own, following
/// the chord marked. Its height changes with the root and the instrument:
/// whoever uses it animates that, if they want to.
class ChordBrowser extends StatefulWidget {
  final InstrumentType instrument;

  /// The chord marked; null for none.
  final String? selected;

  final ValueChanged<String> onSelected;

  /// The colour of the roots not chosen: by default the background's, to
  /// stand out on a card.
  final Color? rootColor;

  /// What the chords play on, by default [ChordSound.instance].
  final ChordSound? sound;

  const ChordBrowser({
    required this.instrument,
    required this.selected,
    required this.onSelected,
    this.rootColor,
    this.sound,
    super.key,
  });

  @override
  State<ChordBrowser> createState() => _ChordBrowserState();
}

/// The root of [chordName], as [chordRoots] spells it; null if it is not a
/// chord.
String? _rootOf(String chordName) {
  final pitchClass = rootPitchClass(chordName);
  return pitchClass == null ? null : chordRootName(pitchClass);
}

class _ChordBrowserState extends State<ChordBrowser> {
  late String _root =
      (widget.selected == null ? null : _rootOf(widget.selected!)) ??
      chordRoots.first;

  @override
  void didUpdateWidget(ChordBrowser oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A chord marked from elsewhere brings its root.
    final selected = widget.selected;
    if (selected != null && selected != oldWidget.selected)
      _root = _rootOf(selected) ?? _root;
  }

  void _openRoot(String root) {
    setState(() => _root = root);
    if (chordVariants(root, widget.instrument).isNotEmpty)
      widget.onSelected(root);
  }

  @override
  Widget build(BuildContext context) {
    final instrument = widget.instrument;
    final minorRoot = _root.toLowerCase();
    final extensions = [
      for (final e in instrument.chordExtensions)
        if (chordVariants(_root + e, instrument).isNotEmpty ||
            chordVariants(minorRoot + e, instrument).isNotEmpty)
          e,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // One margin everywhere: around the roots, between them and the
        // chords, between the chords (each has it on its right and below).
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Dimen.defMarg,
            Dimen.defMarg,
            Dimen.defMarg,
            0,
          ),
          child: _RootsGrid(
            tileColor: widget.rootColor ?? background_(context),
            selected: _root,
            onSelected: _openRoot,
          ),
        ),
        ScrollEdgeFade.content(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.only(
              left: Dimen.defMarg,
              top: Dimen.defMarg,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final e in extensions)
                  Column(children: [_cell(_root + e), _cell(minorRoot + e)]),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// One diagram of the rows: [chordName], empty when the instrument has
  /// none.
  Widget _cell(String chordName) {
    final variants = chordVariants(chordName, widget.instrument);
    return Padding(
      padding: const EdgeInsets.only(
        right: Dimen.defMarg,
        bottom: Dimen.defMarg,
      ),
      child:
          variants.isEmpty
              ? SizedBox(height: ChordDrawBar.barHeight(widget.instrument))
              : ChordTile(
                chord: variants.first,
                instrument: widget.instrument,
                sound: widget.sound,
                color:
                    chordName == widget.selected
                        ? accent_(context).withValues(alpha: .25)
                        : Colors.transparent,
                tapHint: showHoldHintOnTop,
                onPlay: (_) => widget.onSelected(chordName),
              ),
    );
  }
}

/// Black or white, whichever reads on [background].
Color _onColor(Color background) =>
    ThemeData.estimateBrightnessForColor(background) == Brightness.dark
        ? Colors.white
        : Colors.black;

/// The twelve roots as small text buttons: two rows of six where there is
/// room, three rows of four on a narrow screen.
class _RootsGrid extends StatelessWidget {
  static const double tileHeight = 42;
  static const double narrowWidth = 360 - 2 * Dimen.defMarg;

  final Color tileColor;
  final String selected;
  final void Function(String root) onSelected;

  const _RootsGrid({
    required this.tileColor,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final columns = constraints.maxWidth < narrowWidth ? 4 : 6;
      final tileWidth =
          (constraints.maxWidth - (columns - 1) * Dimen.defMarg) / columns;
      return GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: columns,
        childAspectRatio: tileWidth / tileHeight,
        mainAxisSpacing: Dimen.defMarg,
        crossAxisSpacing: Dimen.defMarg,
        children: [
          for (final root in chordRoots)
            AppCard(
              elevation: 0,
              radius: AppCard.defRadius,
              margin: EdgeInsets.zero,
              padding: EdgeInsets.zero,
              color: root == selected ? accent_(context) : tileColor,
              onTap: () => onSelected(root),
              child: Center(
                child: Text(
                  root,
                  style: AppTextStyle(
                    fontSize: 16,
                    fontWeight: weightHalfBold,
                    color:
                        root == selected
                            ? _onColor(accent_(context))
                            : textEnab_(context),
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}
