import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:harcapp_core/chords/model/chord_notation.dart';
import 'package:harcapp_core/chords/model/chords_text.dart';
import 'package:harcapp_core/comm_classes/app_text_style.dart';
import 'package:harcapp_core/comm_classes/color_pack.dart';
import 'package:harcapp_core/comm_widgets/scroll_edge_fade.dart';
import 'package:harcapp_core/values/dimen.dart';

import '../song_user_state.dart';
import 'bar_switcher.dart';

/// Ikona tonacji: bemol i krzyżyk (♭♯) z ikon MDI.
class KeyIcon extends StatelessWidget{

  final Color? color;
  final double size;

  const KeyIcon({this.color, this.size = Dimen.iconSize, super.key});

  @override
  Widget build(BuildContext context){
    final Color color = this.color ?? iconEnab_(context);
    // Proporcje dobrane na siatce 24 × 24 ikon MDI.
    final double unit = size/24;
    return SizedBox.square(
      dimension: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: -5*unit,
            bottom: -2*unit,
            child: Icon(MdiIcons.musicAccidentalFlat, size: 22*unit, color: color),
          ),
          Positioned(
            right: -6*unit,
            top: -3*unit,
            child: Icon(MdiIcons.musicAccidentalSharp, size: 26*unit, color: color),
          ),
        ],
      ),
    );
  }

}

/// Pasek tonacji: `×` z odliczaniem do schowania paska
/// ([CountdownCloseButton]) i dwanaście tonacji od pięciu półtonów niżej do
/// sześciu wyżej niż zapisana. Każda podpisana przesunięciem, a pod nim —
/// pierwszymi akordami piosenki w tej tonacji ([chords]), zawsze tyle samo,
/// ile zmieści się w najszerszej. Krawędzie listy wygaszone, gdy jest dokąd
/// przewinąć.
class KeyBar extends StatefulWidget{

  /// Przesunięcia tonacji na pasku, od lewej.
  static const List<int> offsets = [-5, -4, -3, -2, -1, 0, 1, 2, 3, 4, 5, 6];

  static const double chipWidth = 64;
  static const double chipMargin = 2;
  static const double chipExtent = chipWidth + 2*chipMargin;

  /// Najwięcej akordów pod przesunięciem.
  static const int maxHintChords = 4;

  /// Różne akordy [chords] w zapisie śpiewnika (sama pryma i dur/moll),
  /// w kolejności pojawienia się — pierwszy to zwykle tonacja piosenki.
  static List<ChordSymbol> keyChordsOf(String chords){
    final Set<String> seen = {};
    return [
      for(final String name in splitChordNames(chords))
        if(ChordSymbol.tryParseSimplified(name) case final ChordSymbol chord)
          if(seen.add(hintChordName(chord, 0))) chord,
    ];
  }

  /// [chord] przesunięty o [offset] półtonów, sama pryma: „Cis”, „fis”.
  static String hintChordName(ChordSymbol chord, int offset) =>
      chordRootName(chord.rootPitchClass + offset, minor: chord.minor);

  /// Pierwsze [count] akordów [chords] przesuniętych o [offset]: „h D A”.
  static String hintOf(List<ChordSymbol> chords, int offset, int count) =>
      chords.take(count).map((ChordSymbol chord) => hintChordName(chord, offset)).join(' ');

  /// Najwięcej akordów [chords] (do [maxHintChords], co najmniej jeden), które
  /// w każdej tonacji mieszczą się w kafelku — żeby ich liczba nie skakała
  /// między „C F” a „Cis Fis”.
  static int hintCountFor(List<ChordSymbol> chords, TextScaler textScaler){
    final TextPainter painter = TextPainter(textDirection: TextDirection.ltr, maxLines: 1, textScaler: textScaler);
    int count = 1;
    for(int candidate = 2; candidate <= maxHintChords && candidate <= chords.length; candidate++){
      final bool fits = offsets.every((int offset){
        painter.text = TextSpan(text: hintOf(chords, offset, candidate), style: _KeyChip.hintStyle(null));
        painter.layout();
        return painter.width <= _KeyChip.hintWidth;
      });
      if(!fits) break;
      count = candidate;
    }
    painter.dispose();
    return count;
  }

  /// [chordShift] (dowolny, z magazynu bywa spoza 0–11) jako przesunięcie
  /// od −5 do +6.
  static int signedOffset(int chordShift){
    final int shift = normalizedChordShift(chordShift);
    return shift > 6? shift - 12: shift;
  }

  /// „+3”, „−2”, „0”.
  static String offsetLabel(int offset) => switch(offset){
    > 0 => '+$offset',
    < 0 => '−${-offset}',
    _ => '0',
  };

  /// Różne akordy piosenki ([keyChordsOf]); pusta — tonacje bez podpowiedzi.
  final List<ChordSymbol> chords;
  final int chordShift;
  final Animation<double> countdown;
  final bool showCountdown;
  final void Function(int chordShift) onSelect;
  /// Przewijanie tonacji palcem (np. odliczanie od nowa).
  final void Function()? onBrowse;
  final void Function() onClose;

  const KeyBar({
    required this.chords,
    required this.chordShift,
    required this.countdown,
    required this.showCountdown,
    required this.onSelect,
    this.onBrowse,
    required this.onClose,
    super.key,
  });

  @override
  State<KeyBar> createState() => _KeyBarState();

}

class _KeyBarState extends State<KeyBar>{

  static const Duration scrollDuration = Duration(milliseconds: 250);

  final ScrollController _scroll = ScrollController();

  /// Ile akordów pod przesunięciem — tyle, ile zmieści się w każdej tonacji.
  late int _hintCount;

  int get _currentOffset => KeyBar.signedOffset(widget.chordShift);

  @override
  void initState(){
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((Duration _) => _showCurrent(animate: false));
  }

  @override
  void didChangeDependencies(){
    super.didChangeDependencies();
    _hintCount = KeyBar.hintCountFor(widget.chords, MediaQuery.textScalerOf(context));
  }

  @override
  void didUpdateWidget(covariant KeyBar oldWidget){
    super.didUpdateWidget(oldWidget);
    if(!listEquals(_names(oldWidget.chords), _names(widget.chords)))
      _hintCount = KeyBar.hintCountFor(widget.chords, MediaQuery.textScalerOf(context));
    if(KeyBar.signedOffset(oldWidget.chordShift) != _currentOffset)
      WidgetsBinding.instance.addPostFrameCallback((Duration _) => _showCurrent(animate: true));
  }

  @override
  void dispose(){
    _scroll.dispose();
    super.dispose();
  }

  static List<String> _names(List<ChordSymbol> chords) => [for(final ChordSymbol chord in chords) chord.toString()];

  /// Obecna tonacja na środku listy (o ile lista da się tak przewinąć).
  void _showCurrent({required bool animate}){
    if(!mounted || !_scroll.hasClients) return;
    final ScrollPosition position = _scroll.position;
    final int index = KeyBar.offsets.indexOf(_currentOffset);
    final double target = KeyBar.chipMargin + (index + 0.5)*KeyBar.chipExtent - position.viewportDimension/2;
    final double clamped = target.clamp(position.minScrollExtent, position.maxScrollExtent);
    if(animate) _scroll.animateTo(clamped, duration: scrollDuration, curve: Curves.easeOut);
    else _scroll.jumpTo(clamped);
  }

  @override
  Widget build(BuildContext context) => Row(
    children: [

      CountdownCloseButton(countdown: widget.countdown, showCountdown: widget.showCountdown, onTap: widget.onClose),

      Expanded(
        child: NotificationListener<ScrollStartNotification>(
          // Tylko palec — nie centrowanie obecnej tonacji.
          onNotification: (ScrollStartNotification notification){
            if(notification.dragDetails != null) widget.onBrowse?.call();
            return false;
          },
          child: ScrollEdgeFade.content(
            child: ListView.builder(
              controller: _scroll,
              scrollDirection: Axis.horizontal,
              // Na końcach taki odstęp jak między kafelkami.
              padding: const EdgeInsets.symmetric(horizontal: KeyBar.chipMargin),
              itemExtent: KeyBar.chipExtent,
              itemCount: KeyBar.offsets.length,
              itemBuilder: (BuildContext context, int index){
                final int offset = KeyBar.offsets[index];
                return _KeyChip(
                  label: KeyBar.offsetLabel(offset),
                  hint: widget.chords.isEmpty? null: KeyBar.hintOf(widget.chords, offset, _hintCount),
                  current: offset == _currentOffset,
                  onTap: () => widget.onSelect(normalizedChordShift(offset)),
                );
              },
            ),
          ),
        ),
      ),

    ],
  );

}

/// Jedna tonacja na wypełnionym tle: przesunięcie ([label]) na środku, pod
/// nim, na dole kafelka, małe akordy w tej tonacji ([hint]) — nie podnoszą
/// przesunięcia. Obecna ([current]) ma mocniejsze tło.
class _KeyChip extends StatelessWidget{

  static const double verticalMargin = 2;
  static const double height = Dimen.iconFootprint - 2*verticalMargin;
  static const double radius = 8;
  static const double hintBottom = 3;
  static const double hintPadding = 3;
  static const double hintWidth = KeyBar.chipWidth - 2*hintPadding;

  /// Styl akordów pod przesunięciem; bez koloru do mierzenia.
  static AppTextStyle hintStyle(Color? color) => AppTextStyle(fontSize: Dimen.textSizeTiny, fontWeight: weightHalfBold, color: color);

  final String label;
  final String? hint;
  final bool current;
  final void Function() onTap;

  const _KeyChip({required this.label, required this.hint, required this.current, required this.onTap});

  /// Napis w stałej wysokości [height] — przy dużym tekście systemowym
  /// zmniejsza się, nie ucina i nie wchodzi na sąsiada.
  static Widget _fitted(String text, {required double height, required AppTextStyle style}) => SizedBox(
    height: height,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(text, maxLines: 1, softWrap: false, style: style),
    ),
  );

  @override
  Widget build(BuildContext context){
    final Color text = textEnab_(context);
    final String? hint = this.hint;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: KeyBar.chipMargin, vertical: verticalMargin),
      child: Material(
        color: current? text.withValues(alpha: text.a*.15): backgroundIcon_(context),
        borderRadius: BorderRadius.circular(radius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: KeyBar.chipWidth,
            height: height,
            child: Stack(
              alignment: Alignment.center,
              children: [
                _fitted(
                  label,
                  height: Dimen.textSizeBig,
                  style: AppTextStyle(fontSize: Dimen.textSizeBig, fontWeight: current? weightBold: weightHalfBold, color: text),
                ),
                if(hint != null)
                  Positioned(
                    left: hintPadding,
                    right: hintPadding,
                    bottom: hintBottom,
                    child: _fitted(hint, height: Dimen.textSizeTiny, style: hintStyle(current? text: hintEnab_(context))),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

}
