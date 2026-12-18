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

/// Każdy akord, jaki jest dla [instrument], do wyboru: dwanaście prym,
/// potem wybrana pryma jako dur (górny rząd) i moll (dolny rząd) — zwykły,
/// septymowy, sekstowy...
///
/// Stuknięty akord sam gra i jest zgłaszany do [onSelected]; stuknięta pryma
/// otwiera swoje akordy i wybiera zwykły dur. Który akord jest zaznaczony, zależy
/// od tego, kto go używa ([selected]); pokazana pryma jest jego własna, idzie za
/// zaznaczonym akordem. Jego wysokość zmienia się z prymą i instrumentem:
/// kto go używa, animuje to, jeśli chce.
class ChordBrowser extends StatefulWidget {
  final InstrumentType instrument;

  /// Zaznaczony akord; null, gdy żaden.
  final String? selected;

  final ValueChanged<String> onSelected;

  /// Kolor niewybranych prym: domyślnie tła, żeby
  /// wyróżniały się na karcie.
  final Color? rootColor;

  /// Na czym grają akordy, domyślnie [ChordSound.instance].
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

/// Pryma [chordName], tak jak zapisuje ją [chordRoots]; null, jeśli to nie
/// akord.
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
    // Akord zaznaczony skądinąd przynosi swoją prymę.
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
        // Jeden margines wszędzie: wokół prym, między nimi a
        // akordami, między akordami (każdy ma go po prawej i na dole).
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

  /// Jeden diagram rzędów: [chordName], pusty, gdy instrument
  /// go nie ma.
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

/// Czarny lub biały, zależnie od tego, co czytelne na [background].
Color _onColor(Color background) =>
    ThemeData.estimateBrightnessForColor(background) == Brightness.dark
        ? Colors.white
        : Colors.black;

/// Dwanaście prym jako małe przyciski tekstowe: dwa rzędy po sześć, gdy jest
/// miejsce, trzy rzędy po cztery na wąskim ekranie.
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
