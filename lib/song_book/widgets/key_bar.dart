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
/// sześciu wyżej niż zapisana, każda z przesunięciem. Tonacje podpisane
/// prymą [tonic] (pierwszego akordu piosenki), a bez niej — samym
/// przesunięciem. Krawędzie listy wygaszone, gdy jest dokąd przewinąć.
class KeyBar extends StatefulWidget{

  /// Przesunięcia tonacji na pasku, od lewej.
  static const List<int> offsets = [-5, -4, -3, -2, -1, 0, 1, 2, 3, 4, 5, 6];

  static const double chipWidth = 44;
  static const double chipMargin = 2;
  static const double chipExtent = chipWidth + 2*chipMargin;

  /// Pierwszy akord [chords] w zapisie śpiewnika — od niego piosenka zwykle
  /// zaczyna się i kończy, więc to jej tonacja; `null`, gdy żadnego.
  static ChordSymbol? tonicOf(String chords){
    for(final String name in splitChordNames(chords)){
      final ChordSymbol? chord = ChordSymbol.tryParseSimplified(name);
      if(chord != null) return chord;
    }
    return null;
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

  final ChordSymbol? tonic;
  final int chordShift;
  final Animation<double> countdown;
  final bool showCountdown;
  final void Function(int chordShift) onSelect;
  /// Przewijanie tonacji palcem (np. odliczanie od nowa).
  final void Function()? onBrowse;
  final void Function() onClose;

  const KeyBar({
    required this.tonic,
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

  int get _currentOffset => KeyBar.signedOffset(widget.chordShift);

  @override
  void initState(){
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((Duration _) => _showCurrent(animate: false));
  }

  @override
  void didUpdateWidget(covariant KeyBar oldWidget){
    super.didUpdateWidget(oldWidget);
    if(KeyBar.signedOffset(oldWidget.chordShift) != _currentOffset)
      WidgetsBinding.instance.addPostFrameCallback((Duration _) => _showCurrent(animate: true));
  }

  @override
  void dispose(){
    _scroll.dispose();
    super.dispose();
  }

  /// Obecna tonacja na środku listy (o ile lista da się tak przewinąć).
  void _showCurrent({required bool animate}){
    if(!mounted || !_scroll.hasClients) return;
    final ScrollPosition position = _scroll.position;
    final int index = KeyBar.offsets.indexOf(_currentOffset);
    final double target = (index + 0.5)*KeyBar.chipExtent - position.viewportDimension/2;
    final double clamped = target.clamp(position.minScrollExtent, position.maxScrollExtent);
    if(animate) _scroll.animateTo(clamped, duration: scrollDuration, curve: Curves.easeOut);
    else _scroll.jumpTo(clamped);
  }

  String _label(int offset){
    final ChordSymbol? tonic = widget.tonic;
    if(tonic == null) return KeyBar.offsetLabel(offset);
    return chordRootName(tonic.rootPitchClass + offset, minor: tonic.minor);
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
              itemExtent: KeyBar.chipExtent,
              itemCount: KeyBar.offsets.length,
              itemBuilder: (BuildContext context, int index){
                final int offset = KeyBar.offsets[index];
                return _KeyChip(
                  label: _label(offset),
                  offset: widget.tonic == null? null: KeyBar.offsetLabel(offset),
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

/// Jedna tonacja na wypełnionym tle, w nim na dole małe przesunięcie
/// ([offset]; bez niego, gdy podpis to już przesunięcie). Podpis zawsze na
/// środku, przesunięcie go nie podnosi. Obecna ([current]) ma mocniejsze tło.
class _KeyChip extends StatelessWidget{

  static const double verticalMargin = 2;
  static const double height = Dimen.iconFootprint - 2*verticalMargin;
  static const double radius = 8;
  static const double offsetBottom = 3;

  final String label;
  final String? offset;
  final bool current;
  final void Function() onTap;

  const _KeyChip({required this.label, required this.offset, required this.current, required this.onTap});

  /// Napis w stałej wysokości [fontSize] — przy dużym tekście systemowym
  /// zmniejsza się, nie ucina („Gis”) i nie wchodzi na sąsiada.
  static Widget _fitted(String text, {required double fontSize, required FontWeight fontWeight, required Color color}) => SizedBox(
    height: fontSize,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        text,
        maxLines: 1,
        softWrap: false,
        style: AppTextStyle(fontSize: fontSize, fontWeight: fontWeight, color: color),
      ),
    ),
  );

  @override
  Widget build(BuildContext context){
    final Color text = textEnab_(context);
    final String? offset = this.offset;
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
                _fitted(label, fontSize: Dimen.textSizeBig, fontWeight: current? weightBold: weightHalfBold, color: text),
                if(offset != null)
                  Positioned(
                    bottom: offsetBottom,
                    child: _fitted(offset, fontSize: Dimen.textSizeTiny, fontWeight: current? weightBold: weightNormal, color: current? text: hintEnab_(context)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

}
