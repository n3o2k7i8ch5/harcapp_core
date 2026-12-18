import 'package:flutter/material.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:harcapp_core/chords/model/chord_notation.dart';
import 'package:harcapp_core/chords/model/chords_text.dart';
import 'package:harcapp_core/comm_classes/app_text_style.dart';
import 'package:harcapp_core/comm_classes/color_pack.dart';
import 'package:harcapp_core/comm_widgets/app_button.dart';
import 'package:harcapp_core/values/dimen.dart';

import '../song_user_state.dart';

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

/// Pasek tonacji: `×`, dwanaście tonacji od pięciu półtonów niżej do sześciu
/// wyżej niż zapisana (obecna wypełniona, zapisana w obwódce), przesunięcie
/// („+3”) i powrót do zapisanej. Tonacje podpisane prymą [tonic] (pierwszego
/// akordu piosenki), a bez niej — przesunięciem.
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
  final void Function(int chordShift) onSelect;
  final void Function() onClose;

  const KeyBar({required this.tonic, required this.chordShift, required this.onSelect, required this.onClose, super.key});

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

      AppButton(icon: Icon(MdiIcons.close, color: iconEnab_(context)), onTap: widget.onClose),

      Expanded(
        child: ListView.builder(
          controller: _scroll,
          scrollDirection: Axis.horizontal,
          itemExtent: KeyBar.chipExtent,
          itemCount: KeyBar.offsets.length,
          itemBuilder: (BuildContext context, int index){
            final int offset = KeyBar.offsets[index];
            return _KeyChip(
              label: _label(offset),
              current: offset == _currentOffset,
              original: offset == 0,
              onTap: () => widget.onSelect(offset % 12),
            );
          },
        ),
      ),

      SizedBox(
        width: Dimen.iconFootprint,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            KeyBar.offsetLabel(_currentOffset),
            maxLines: 1,
            softWrap: false,
            style: AppTextStyle(fontSize: Dimen.textSizeBig, fontWeight: weightHalfBold, color: textEnab_(context)),
          ),
        ),
      ),

      AppButton(
        icon: Icon(MdiIcons.restore, color: _currentOffset == 0? iconDisab_(context): iconEnab_(context)),
        onTap: _currentOffset == 0? null: () => widget.onSelect(0),
      ),

    ],
  );

}

/// Jedna tonacja: obecna ([current]) wypełniona kolorem akcentu, zapisana
/// ([original]) w obwódce.
class _KeyChip extends StatelessWidget{

  static const double height = 32;
  static const double radius = 10;

  final String label;
  final bool current;
  final bool original;
  final void Function() onTap;

  const _KeyChip({required this.label, required this.current, required this.original, required this.onTap});

  @override
  Widget build(BuildContext context){
    final Color accent = accent_(context);
    final BorderRadius borderRadius = BorderRadius.circular(radius);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: KeyBar.chipMargin),
        child: Material(
          color: current? accent: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: borderRadius,
            side: original && !current?
              BorderSide(color: hintEnab_(context), width: 1.5):
              BorderSide.none,
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              width: KeyBar.chipWidth,
              height: height,
              child: Center(
                // Przy dużym tekście systemowym „Gis” się zmniejsza, nie ucina.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    softWrap: false,
                    style: AppTextStyle(
                      fontSize: Dimen.textSizeBig,
                      fontWeight: current? weightBold: weightHalfBold,
                      color: current? _onColor(accent): textEnab_(context),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

}

/// Czarny lub biały, zależnie od tego, co czytelne na [background]
/// (`onSecondary` motywów apki to sam akcent).
Color _onColor(Color background) =>
    ThemeData.estimateBrightnessForColor(background) == Brightness.dark? Colors.white: Colors.black;
