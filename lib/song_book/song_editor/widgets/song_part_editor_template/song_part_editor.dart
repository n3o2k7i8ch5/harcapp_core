import 'package:flutter/material.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:harcapp_core/comm_classes/color_pack.dart';
import 'package:harcapp_core/comm_widgets/app_bar.dart';
import 'package:harcapp_core/comm_widgets/app_button.dart';
import 'package:provider/provider.dart';

import '../../song_draft.dart';
import '../error_widget.dart';
import 'part_chord_player.dart';
import 'part_editor_panels.dart';
import 'providers.dart';
import 'song_part_editor_template.dart';

/// Which verse (from 1) the part at [index] of [song] is: the refrains in
/// between are not counted.
int verseNumberAt(SongDraft song, int index) => song.songParts
    .take(index + 1)
    .where((part) => !_isRefren(song, part))
    .length;

/// The verse number [number] (from 1) of [song], or null when there is no
/// such verse.
SongPart? verseOf(SongDraft song, int number){
  if(number < 1) return null;
  return song.songParts.where((part) => !_isRefren(song, part)).skip(number - 1).firstOrNull;
}

bool _isRefren(SongDraft song, SongPart part) => part.element == song.refrenPart.element;

/// The title of the editor of a part: the refrain, or the verse [verseNumber].
String songPartTitle(int? verseNumber) => verseNumber == null ? 'Refren' : 'Zwrotka $verseNumber';

/// The editor of a part of a song, as the app and the web show it: a bar with
/// its [title], a pick that opens the chord player of its chords over it and
/// a check that calls [onConfirm]; back leaves it without the check.
///
/// Needs a [PartEditorPanelsProvider] above it: the panels stay as they were
/// left from one editor to the next.
class SongPartEditor extends StatefulWidget{

  final String title;
  final String? initText;
  final String? initChords;
  final bool? initShifted;
  final bool isRefren;

  final void Function(String text, int errCount)? onTextChanged;
  final void Function(String chords, int errCount)? onChordsChanged;
  final void Function(bool shifted)? onShiftedChanged;
  final void Function() onConfirm;

  const SongPartEditor({
    required this.title,
    required this.isRefren,
    required this.onConfirm,
    this.initText,
    this.initChords,
    this.initShifted,
    this.onTextChanged,
    this.onChordsChanged,
    this.onShiftedChanged,
    super.key,
  });

  @override
  State<SongPartEditor> createState() => _SongPartEditorState();

}

class _SongPartEditorState extends State<SongPartEditor>{

  bool showErrBar = true;

  @override
  Widget build(BuildContext context) => SongPartEditorTemplate(
    initText: widget.initText,
    initChord: widget.initChords,
    initShifted: widget.initShifted,
    isRefren: widget.isRefren,
    onTextChanged: widget.onTextChanged,
    onChordsChanged: widget.onChordsChanged,
    onShiftedChanged: widget.onShiftedChanged,
    topBuilder: (context, state) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Jasny pasek: z niego wystaje zakładka kostki, w kolorze panelu
        // gryfu pod spodem.
        Consumer<PartEditorPanelsProvider>(
          builder: (context, panels, _) => AppBarX(
            backgroundColor: background_(context),
            title: widget.title,
            actions: [
              _Tab(
                shown: panels.chordPlayer,
                color: cardEnab_(context),
                child: AppButton(
                  icon: Icon(panels.chordPlayer ? MdiIcons.guitarPick : MdiIcons.guitarPickOutline),
                  tooltip: panels.chordPlayer ? 'Schowaj gryf' : 'Pokaż gryf',
                  onTap: () => panels.chordPlayer = !panels.chordPlayer,
                ),
              ),
              AppButton(
                icon: Icon(MdiIcons.check),
                onTap: widget.onConfirm,
              ),
            ],
          ),
        ),
        Consumer<PartEditorPanelsProvider>(
          builder: (context, panels, _) => _AnimatedReveal(
            shown: panels.chordPlayer,
            child: PartChordPlayer(chords: ChordsProvider.of(context).controller),
          ),
        ),
      ],
    ),
    bottomBuilder: (context, state) => Column(
      children: [
        ButtonsWidget(
          isRefren: widget.isRefren,
          onAlertTap: () => setState(() => showErrBar = !showErrBar),
          errorsShown: showErrBar,
          onChordsChanged: widget.onChordsChanged,
        ),
        ErrorListWidget(showErrBar),
      ],
    ),
  );

}

/// [child] wysuwa się (i chowa) pionowo, gdy [shown] się zmienia.
class _AnimatedReveal extends StatelessWidget{

  final bool shown;
  final Widget child;

  const _AnimatedReveal({required this.shown, required this.child});

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: const Duration(milliseconds: 250),
    switchInCurve: Curves.easeOutCubic,
    switchOutCurve: Curves.easeInCubic,
    transitionBuilder: (child, animation) => SizeTransition(
      sizeFactor: animation,
      axisAlignment: -1,
      child: FadeTransition(opacity: animation, child: child),
    ),
    child: shown ? child : const SizedBox(width: double.infinity),
  );

}

/// Zakładka w kolorze [color] za przyciskiem paska [child], jak wybrana
/// karta przeglądarki: od góry przycisku do dołu paska, gdzie wklęsłymi
/// łukami po bokach przechodzi w panel pod nim. Wysuwa się z panelu, gdy
/// [shown].
///
/// Rysuje się na pasku tak jak splash przycisku ([Ink]), więc jest zawsze
/// tam, gdzie przycisk, a splash — na jej wierzchu.
class _Tab extends StatelessWidget{

  static const Duration duration = Duration(milliseconds: 250);

  final bool shown;
  final Color color;
  final Widget child;

  const _Tab({required this.shown, required this.color, required this.child});

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: shown ? 1 : 0),
    duration: duration,
    curve: shown ? Curves.easeOutCubic : Curves.easeInCubic,
    builder: (context, rise, child) => Ink(
      decoration: rise == 0 ? null : ShapeDecoration(color: color, shape: _TabBorder(rise)),
      child: child,
    ),
    child: child,
  );

}

/// Obrys zakładki wokół przycisku wyśrodkowanego w pasku: sięga do dołu
/// paska (wysokości [kToolbarHeight], jak [AppBarX]), [rise] (0..1) — na ile
/// jest wysunięta.
class _TabBorder extends ShapeBorder{

  /// Zaokrąglenie górnych rogów zakładki.
  static const double radius = 12;

  /// Łuki, którymi zakładka przechodzi w panel.
  static const double fillet = 8;

  final double rise;

  const _TabBorder(this.rise);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}){
    // Dół paska: przycisk jest w nim wyśrodkowany.
    double h = rect.bottom + (kToolbarHeight - rect.height)/2;
    double height = (h - rect.top)*rise;
    double y = h - height;
    double r = radius.clamp(0, height);
    double f = fillet.clamp(0, height);
    double l = rect.left;
    double w = rect.right;

    return Path()
      ..moveTo(l - f, h)
      ..quadraticBezierTo(l, h, l, h - f)
      ..lineTo(l, y + r)
      ..quadraticBezierTo(l, y, l + r, y)
      ..lineTo(w - r, y)
      ..quadraticBezierTo(w, y, w, y + r)
      ..lineTo(w, h - f)
      ..quadraticBezierTo(w, h, w + f, h)
      ..close();
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) => getOuterPath(rect);

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}){}

  @override
  ShapeBorder scale(double t) => this;

  @override
  bool operator ==(Object other) => other is _TabBorder && other.rise == rise;

  @override
  int get hashCode => rise.hashCode;

}
