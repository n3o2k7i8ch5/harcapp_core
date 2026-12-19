import 'package:flutter/material.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:harcapp_core/comm_classes/app_text_style.dart';
import 'package:harcapp_core/comm_classes/color_pack.dart';
import 'package:harcapp_core/comm_widgets/app_button.dart';
import 'package:harcapp_core/values/dimen.dart';
import 'package:provider/provider.dart';

import '../providers.dart';
import 'bar_switcher.dart';

/// [buttons], a na ich miejscu pasek rozmiaru tekstu, gdy otwarty
/// ([AutoHideBarController], szczypanie go wstrzymuje): `×` z odliczaniem do schowania paska, `−`, obecny
/// rozmiar ([TextSizeProvider] z drzewa), `+`. Pasek otwiera szczypanie
/// ([pinching]) albo [TextSizeBarSwitcherState.open].
class TextSizeBarSwitcher extends StatefulWidget{

  /// Trwa szczypanie — pasek otwarty, bez odliczania.
  final bool pinching;

  /// `−` i `+` (zmiana rozmiaru i powiadomienie gospodarza); `null` —
  /// przycisk nieaktywny. Potem odliczanie od nowa.
  final void Function(BuildContext context)? onMinus;
  final void Function(BuildContext context)? onPlus;

  final Widget buttons;

  const TextSizeBarSwitcher({required this.pinching, this.onMinus, this.onPlus, required this.buttons, super.key});

  @override
  State<TextSizeBarSwitcher> createState() => TextSizeBarSwitcherState();

}

class TextSizeBarSwitcherState extends State<TextSizeBarSwitcher> with SingleTickerProviderStateMixin{

  static const Key _sizeBarKey = ValueKey('sizeBar');
  static const Key _buttonsKey = ValueKey('buttons');

  late final AutoHideBarController _sizeBar;

  /// Pasek z odliczającym kółkiem (przycisk „Aa”).
  void open() => _sizeBar.open();

  /// Bez paska (np. gdy w jego miejscu otwiera się inny); w trakcie
  /// szczypania nic.
  void close(){
    if(!widget.pinching) _sizeBar.close();
  }

  @override
  void initState(){
    super.initState();
    _sizeBar = AutoHideBarController(vsync: this)..setHeld(widget.pinching);
  }

  @override
  void didUpdateWidget(covariant TextSizeBarSwitcher oldWidget){
    super.didUpdateWidget(oldWidget);
    _sizeBar.setHeld(widget.pinching);
  }

  @override
  void dispose(){
    _sizeBar.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _sizeBar,
    builder: (context, _) => BarSwitcher(
      child: _sizeBar.visible?
      KeyedSubtree(
        key: _sizeBarKey,
        child: _TextResizeWidget(
            countdown: _sizeBar.countdown,
            showCountdown: _sizeBar.countdownVisible,
            onCloseTap: _sizeBar.close,
            onMinusTap: widget.onMinus,
            onPlusTap: widget.onPlus,
            onResizeTap: _sizeBar.restart
        ),
      ):
      KeyedSubtree(key: _buttonsKey, child: widget.buttons),
    ),
  );

}

/// Pasek zmiany rozmiaru tekstu: `×` z odliczaniem do schowania paska
/// ([CountdownCloseButton]), `−`, obecny rozmiar ([_SizeDrum]), `+`.
/// [onResizeTap] — po `−`/`+`.
class _TextResizeWidget extends StatelessWidget{

  final Animation<double> countdown;
  final bool showCountdown;
  final void Function()? onCloseTap;
  final void Function(BuildContext context)? onMinusTap;
  final void Function(BuildContext context)? onPlusTap;
  final void Function()? onResizeTap;

  const _TextResizeWidget({required this.countdown, required this.showCountdown, this.onCloseTap, this.onMinusTap, this.onPlusTap, this.onResizeTap});

  @override
  Widget build(BuildContext context) => Row(
      mainAxisSize: MainAxisSize.max,
      children: [

        CountdownCloseButton(countdown: countdown, showCountdown: showCountdown, onTap: onCloseTap),

        Expanded(child: Container()),

        AppButton(icon: Icon(MdiIcons.minus, color: iconEnab_(context)),
            onTap: onMinusTap==null?null:(){
              onMinusTap!(context);
              onResizeTap?.call();
            }),

        SizedBox(
          width: 1.5*Dimen.iconFootprint,
          child: Consumer<TextSizeProvider>(
            builder: (context, prov, _){
              // Przed policzeniem rozmiaru (przy układaniu treści) — pusto.
              final double? size = prov.currentValue;
              return size == null? const SizedBox.shrink(): _SizeDrum(size);
            },
          ),
        ),

        AppButton(icon: Icon(MdiIcons.plus, color: iconEnab_(context)),
            onTap: onPlusTap==null?null:(){
              onPlusTap!(context);
              onResizeTap?.call();
            }
        ),

      ]
  );

}

class TextSizeIcon extends StatelessWidget{

  final Color? color;
  const TextSizeIcon({this.color});

  @override
  Widget build(BuildContext context) => Center(
    child: SizedBox(
        width: Dimen.iconSize,
        height: Dimen.iconSize,
        child: Padding(
          padding: EdgeInsets.only(bottom: 1.9),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [

              Align(
                alignment: Alignment.bottomCenter,
                child: Text(
                    'A',
                    style: TextStyle(
                      height: 1,
                      fontSize: 20.0,
                      color: color??iconEnab_(context),
                      fontFamily: 'packages/harcapp_core/RobotoFlex',
                      fontVariations: [
                        FontVariation('wght', 500),
                      ],
                    )
                ),
              ),

              Align(
                alignment: Alignment.bottomCenter,
                child: Text('A', style: TextStyle(
                  height: 1.17,
                  fontSize: 14.0,
                  color: color??iconEnab_(context),
                  fontFamily: 'packages/harcapp_core/RobotoFlex',
                  fontVariations: [
                    FontVariation('wght', 740),
                  ],
                )),
              ),

            ],
          ),
        )
    ),
  );

}

/// Rozmiar tekstu jako przewijany bęben liczb co 0,5: większe leżą niżej,
/// mniejsze wyżej. Przy zmianie bęben dojeżdża do nowej wartości, więc przy
/// szybkim szczypaniu przelatują po drodze wszystkie liczby; im dalej od
/// środka, tym bledsza liczba.
class _SizeDrum extends StatelessWidget{

  static const double step = TextSizeProvider.fontSizeStep;
  static const Duration duration = Duration(milliseconds: 120);

  final double value;

  const _SizeDrum(this.value);

  @override
  Widget build(BuildContext context) {
    TextStyle style = AppTextStyle(
      fontSize: Dimen.textSizeBig,
      fontWeight: weightHalfBold,
      color: textEnab_(context),
    );
    double lineHeight = 1.1*Dimen.textSizeBig;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: value),
      duration: duration,
      curve: Curves.easeOut,
      builder: (context, shown, _){
        // Siatka zaczepiona o docelową wartość, bo rozmiar dopasowany do
        // ekranu nie musi być wielokrotnością kroku.
        double dist(int k) => (value + k*step - shown)/step;
        int first = dist(0).floor() - 1;
        int last = dist(0).ceil() + 1;
        return Stack(
          alignment: Alignment.center,
          children: [
            for(int k = -last; k <= -first; k++)
              if(dist(k).abs() < 1)
                Transform.translate(
                  offset: Offset(0, dist(k)*lineHeight),
                  child: Opacity(
                    opacity: 1 - dist(k).abs(),
                    child: Text(
                      formatTextSize(value + k*step),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      softWrap: false,
                      style: style,
                    ),
                  ),
                ),
          ],
        );
      },
    );
  }

}

/// Rozmiar tekstu do pokazania: „18” albo „18,5”.
@visibleForTesting
String formatTextSize(double size){
  final String fixed = size.toStringAsFixed(1);
  return fixed.endsWith('.0')? fixed.substring(0, fixed.length - 2): fixed.replaceAll('.', ',');
}
