import 'package:flutter/material.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:harcapp_core/comm_classes/app_text_style.dart';
import 'package:harcapp_core/comm_classes/color_pack.dart';
import 'package:harcapp_core/comm_widgets/app_button.dart';
import 'package:harcapp_core/values/dimen.dart';
import 'package:provider/provider.dart';

import '../providers.dart';

/// [buttons], a na ich miejscu pasek rozmiaru tekstu, gdy otwarty
/// ([_SizeBarController]): `×` z odliczaniem do schowania paska, `−`, obecny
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

  late final _SizeBarController _sizeBar;

  /// Pasek z odliczającym kółkiem (przycisk „Aa”).
  void open() => _sizeBar.open();

  @override
  void initState(){
    super.initState();
    _sizeBar = _SizeBarController(vsync: this)..setPinching(widget.pinching);
  }

  @override
  void didUpdateWidget(covariant TextSizeBarSwitcher oldWidget){
    super.didUpdateWidget(oldWidget);
    _sizeBar.setPinching(widget.pinching);
  }

  @override
  void dispose(){
    _sizeBar.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _sizeBar,
    builder: (context, _) => _BarSwitcher(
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

/// Pasek na wysokość przycisku. Zmiana [child] (na widżet z innym kluczem)
/// w obie strony z góry: nowy zjeżdża z góry i się pojawia, poprzedni
/// zjeżdża w dół i gaśnie.
class _BarSwitcher extends StatelessWidget{

  static const Duration duration = Duration(milliseconds: 300);

  final Widget child;

  const _BarSwitcher({required this.child});

  @override
  Widget build(BuildContext context) => SizedBox(
    height: Dimen.iconFootprint,
    child: ClipRect(
      child: AnimatedSwitcher(
        duration: duration,
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: _DropTransition(animation, child: child),
        ),
        child: child,
      ),
    ),
  );

}

/// Przesuw w dół: wchodzący ([animation] naprzód) zjeżdża z góry na swoje
/// miejsce, wychodzący ([animation] wstecz) — ze swojego miejsca w dół.
class _DropTransition extends AnimatedWidget{

  final Widget child;

  const _DropTransition(Animation<double> animation, {required this.child}): super(listenable: animation);

  @override
  Widget build(BuildContext context){
    final Animation<double> animation = listenable as Animation<double>;
    final bool leaving = animation.status == AnimationStatus.reverse || animation.status == AnimationStatus.dismissed;
    return FractionalTranslation(
      translation: Offset(0, leaving? 1 - animation.value: animation.value - 1),
      child: child,
    );
  }

}

/// Pasek rozmiaru tekstu: czy widoczny i odliczanie do jego schowania
/// ([countdown]: 0 → 1; kółko wokół `×`).
/// - Szczypanie otwiera pasek bez kółka; gdy pasek był już otwarty, kółko
///   najpierw doładowuje się do pełna, potem gaśnie. Po puszczeniu kółko się
///   pojawia i odlicza.
/// - [open] (przycisk „Aa”): pasek z kółkiem, które od razu odlicza.
/// - [restart] (`−`/`+`): kółko doładowuje się i odlicza od nowa; w trakcie
///   szczypania i przy zamkniętym pasku nic.
/// - [close] (`×`) albo koniec odliczania: pasek znika.
class _SizeBarController extends ChangeNotifier{

  /// Pasek znika po tym czasie bez ruchu.
  static const Duration autoHideDelay = Duration(seconds: 5);

  final AnimationController _countdown;
  bool _visible = false;
  bool _countdownVisible = false;
  bool _pinching = false;

  /// Rośnie przy każdym przejściu; doładowanie, w trakcie którego stan się
  /// zmienił, już nic nie robi.
  int _generation = 0;

  _SizeBarController({required TickerProvider vsync}):
    _countdown = AnimationController(vsync: vsync, duration: autoHideDelay){
    _countdown.addStatusListener((status){
      if(status == AnimationStatus.completed) close();
    });
  }

  Animation<double> get countdown => _countdown;
  bool get visible => _visible;
  bool get countdownVisible => _countdownVisible;

  void open(){
    _generation++;
    _visible = true;
    _countdownVisible = true;
    _countdown.forward(from: 0);
    notifyListeners();
  }

  void setPinching(bool pinching){
    if(pinching == _pinching) return;
    _pinching = pinching;
    _generation++;
    if(pinching){
      if(_visible && _countdownVisible){
        _refill((){
          _countdownVisible = false;
          notifyListeners();
        });
      }else{
        // Z zamkniętego: od razu bez kółka, pełne na później.
        _visible = true;
        _countdownVisible = false;
        _countdown.value = 0;
      }
    }else if(_visible){
      _countdownVisible = true;
      _countdown.forward(from: 0);
    }
    notifyListeners();
  }

  void restart(){
    if(_pinching || !_visible) return;
    _generation++;
    _refill(_countdown.forward);
  }

  /// Odliczanie stoi, gdzie było (wychodzący pasek go nie zmienia); otwarcie
  /// zaczyna od pełnego kółka.
  void close(){
    _generation++;
    _countdown.stop();
    _visible = false;
    _countdownVisible = false;
    notifyListeners();
  }

  /// Szybkie doładowanie kółka do pełna, potem [then] — o ile w międzyczasie
  /// nic się nie zmieniło.
  void _refill(VoidCallback then){
    if(_countdown.value == 0) return then();
    final int generation = _generation;
    _countdown.animateBack(0, duration: _CountdownCloseButton.ringDuration, curve: Curves.easeOut).then((_){
      if(generation == _generation) then();
    });
  }

  @override
  void dispose(){
    _countdown.dispose();
    super.dispose();
  }

}

/// Pasek zmiany rozmiaru tekstu: `×` z odliczaniem do schowania paska
/// ([_CountdownCloseButton]), `−`, obecny rozmiar ([_SizeDrum]), `+`.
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

        _CountdownCloseButton(countdown: countdown, showCountdown: showCountdown, onTap: onCloseTap),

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

/// `×` z bladym kółkiem, które odlicza do schowania paska ([countdown]:
/// 0 → 1, kółko pełne → puste). Kółko pojawia się i gaśnie ([showCountdown])
/// płynnie.
class _CountdownCloseButton extends StatelessWidget{

  /// Pojawianie się, gaśnięcie i doładowanie kółka.
  static const Duration ringDuration = Duration(milliseconds: 250);

  final Animation<double> countdown;
  final bool showCountdown;
  final void Function()? onTap;

  const _CountdownCloseButton({required this.countdown, required this.showCountdown, this.onTap});

  @override
  Widget build(BuildContext context) => AppButton(
    icon: Stack(
      alignment: Alignment.center,
      children: [
        AnimatedOpacity(
          opacity: showCountdown? 1: 0,
          duration: ringDuration,
          curve: Curves.easeOut,
          child: SizedBox.square(
            dimension: Dimen.iconSize + 10,
            child: AnimatedBuilder(
              animation: countdown,
              builder: (context, _) => CircularProgressIndicator(
                value: 1 - countdown.value,
                strokeWidth: 2,
                color: iconEnab_(context).withValues(alpha: 0.25),
                backgroundColor: Colors.transparent,
              ),
            ),
          ),
        ),
        Icon(MdiIcons.close, color: iconEnab_(context)),
      ],
    ),
    onTap: onTap,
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
