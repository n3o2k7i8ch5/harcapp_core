import 'dart:async';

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

  /// `−` i `+` (zmiana rozmiaru i powiadomienie gospodarza); zwraca, czy
  /// rozmiar się zmienił (przytrzymanie staje na granicy). `null` — przycisk
  /// nieaktywny.
  final bool Function(BuildContext context)? onMinus;
  final bool Function(BuildContext context)? onPlus;

  /// `−` i `+` wciśnięte naraz — raz na takie zdarzenie; kroków wtedy nie ma
  /// ([_SizeBarController.minusAndPlusHeld]).
  final void Function(BuildContext context)? onMinusAndPlus;

  final Widget buttons;

  const TextSizeBarSwitcher({required this.pinching, this.onMinus, this.onPlus, this.onMinusAndPlus, required this.buttons, super.key});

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

  /// Krok [onResize] i odliczanie od nowa; `null`, gdy przycisk nieaktywny.
  /// Nic nie robi (i kończy powtarzanie), gdy pasek z [session] już się
  /// chowa, trwa szczypanie albo `−` i `+` są wciśnięte naraz.
  bool Function()? _step(int session, bool Function(BuildContext context)? onResize){
    if(onResize == null) return null;
    return (){
      if(!_sizeBar.stepsAllowed(session)) return false;
      final bool changed = onResize(context);
      _sizeBar.restart();
      return changed;
    };
  }

  /// [_SizeBarController.setHeld]; gdy właśnie wciśnięto `−` i `+` naraz —
  /// [TextSizeBarSwitcher.onMinusAndPlus].
  void _setHeld(int session, _SizeButton button, bool held){
    if(_sizeBar.setHeld(session, button, held)) widget.onMinusAndPlus?.call(context);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _sizeBar,
    builder: (BuildContext context, Widget? _){
      // Wychodzący pasek zostaje ze swoją sesją — jego palce nie ruszają nowego.
      final int session = _sizeBar.session;
      return _BarSwitcher(
        child: _sizeBar.visible?
        KeyedSubtree(
          key: _sizeBarKey,
          child: _TextResizeWidget(
            countdown: _sizeBar.countdown,
            showCountdown: _sizeBar.countdownVisible,
            onCloseTap: _sizeBar.close,
            onMinus: _step(session, widget.onMinus),
            onPlus: _step(session, widget.onPlus),
            onHeldChanged: (_SizeButton button, bool held) => _setHeld(session, button, held),
          ),
        ):
        KeyedSubtree(key: _buttonsKey, child: widget.buttons),
      );
    },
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
        transitionBuilder: (Widget child, Animation<double> animation) => FadeTransition(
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
/// Wychodzący nie przyjmuje nowych palców.
class _DropTransition extends AnimatedWidget{

  final Widget child;

  const _DropTransition(Animation<double> animation, {required this.child}): super(listenable: animation);

  @override
  Widget build(BuildContext context){
    final Animation<double> animation = listenable as Animation<double>;
    final bool leaving = animation.status == AnimationStatus.reverse || animation.status == AnimationStatus.dismissed;
    return FractionalTranslation(
      translation: Offset(0, leaving? 1 - animation.value: animation.value - 1),
      child: IgnorePointer(ignoring: leaving, child: child),
    );
  }

}

/// Przycisk paska rozmiaru, który może trzymać palec.
enum _SizeButton{minus, plus}

/// Pasek rozmiaru tekstu: czy widoczny i odliczanie do jego schowania
/// ([countdown]: 0 → 1; kółko wokół `×`).
/// - Szczypanie otwiera pasek bez kółka; gdy pasek był już otwarty, kółko
///   najpierw doładowuje się do pełna, potem gaśnie. Po puszczeniu kółko się
///   pojawia i odlicza.
/// - [open] (przycisk „Aa”): pasek z kółkiem, które od razu odlicza.
/// - [setHeld] (palec na `−`/`+`): kółko doładowuje się i stoi pełne, póki
///   palec trzyma; potem odlicza od nowa. `−` i `+` naraz —
///   [minusAndPlusHeld].
/// - [restart] (krok `−`/`+`): kółko doładowuje się i odlicza od nowa; w
///   trakcie szczypania, trzymania i przy zamkniętym pasku nic.
/// - [close] (`×`) albo koniec odliczania: pasek znika.
/// Każde otwarcie to nowa [session]; zdarzenia ze starej nic nie robią.
class _SizeBarController extends ChangeNotifier{

  /// Pasek znika po tym czasie bez ruchu.
  static const Duration autoHideDelay = Duration(seconds: 5);

  final AnimationController _countdown;
  bool _visible = false;
  bool _countdownVisible = false;
  bool _pinching = false;
  int _session = 0;

  /// Przyciski, które trzyma palec.
  final Set<_SizeButton> _held = <_SizeButton>{};

  /// `−` i `+` wciśnięte naraz. Trwa, póki trzyma choć jeden palec, i jeszcze
  /// przez obsługę puszczenia ostatniego — wyzwolone nim stuknięcie też nie
  /// daje kroku.
  bool _minusAndPlusHeld = false;

  /// Co zrobić, gdy doładowanie kółka dojdzie do pełna (`dismissed`);
  /// `null` — kółko się nie doładowuje.
  VoidCallback? _afterRefill;

  _SizeBarController({required TickerProvider vsync}):
    _countdown = AnimationController(vsync: vsync, duration: autoHideDelay){
    _countdown.addStatusListener(_onCountdownStatus);
  }

  Animation<double> get countdown => _countdown;
  bool get visible => _visible;
  bool get countdownVisible => _countdownVisible;
  int get session => _session;
  bool get pinching => _pinching;
  bool get minusAndPlusHeld => _minusAndPlusHeld;

  /// Czy krok `−`/`+` z paska otwartego w [session] może zmienić rozmiar.
  bool stepsAllowed(int session) => _visible && session == _session && !_pinching && !_minusAndPlusHeld;

  void open(){
    _newSession();
    _visible = true;
    _countdownVisible = true;
    _countFromFull();
    notifyListeners();
  }

  void setPinching(bool pinching){
    if(pinching == _pinching) return;
    _pinching = pinching;
    if(pinching){
      if(!_visible){
        // Z zamkniętego: od razu bez kółka, pełne na później.
        _newSession();
        _visible = true;
        _countdownVisible = false;
        _afterRefill = null;
        _countdown.value = 0;
      }else if(_countdownVisible){
        _refill((){
          _countdownVisible = false;
          notifyListeners();
        });
      }
    }else if(_visible){
      _countdownVisible = true;
      _refill(_resumeCountdown);
    }
    notifyListeners();
  }

  /// Palec na [button] ([held]) albo zejście ostatniego z niego. Zwraca, czy
  /// właśnie wciśnięto `−` i `+` naraz. Przy zamkniętym pasku i ze starej
  /// [session] nic.
  bool setHeld(int session, _SizeButton button, bool held){
    if(!_visible || session != _session) return false;
    final bool wasHeld = _held.isNotEmpty;
    if(!(held? _held.add(button): _held.remove(button))) return false;
    bool minusAndPlus = false;
    if(_held.length == _SizeButton.values.length && !_minusAndPlusHeld){
      _minusAndPlusHeld = minusAndPlus = true;
    }else if(_held.isEmpty && _minusAndPlusHeld){
      // Po obsłudze tego puszczenia (i stuknięcia z niego) — klawiatura
      // i czytnik ekranu znów dają kroki.
      final int heldSession = _session;
      scheduleMicrotask((){
        if(heldSession == _session && _held.isEmpty) _minusAndPlusHeld = false;
      });
    }
    if(!_pinching && _held.isNotEmpty != wasHeld) _refill(_resumeCountdown);
    return minusAndPlus;
  }

  void restart(){
    if(_pinching || _held.isNotEmpty || !_visible) return;
    _refill(_resumeCountdown);
  }

  /// Odliczanie stoi, gdzie było (wychodzący pasek go nie zmienia); otwarcie
  /// zaczyna od pełnego kółka.
  void close(){
    _newSession();
    _afterRefill = null;
    _countdown.stop();
    _visible = false;
    _countdownVisible = false;
    notifyListeners();
  }

  void _newSession(){
    _session++;
    _held.clear();
    _minusAndPlusHeld = false;
  }

  void _countFromFull(){
    _afterRefill = null;
    _countdown.forward(from: 0);
  }

  /// Kółko pełne: odliczanie, o ile nic go nie wstrzymuje.
  void _resumeCountdown(){
    if(_visible && !_pinching && _held.isEmpty) _countdown.forward();
  }

  /// Szybkie doładowanie kółka do pełna, potem [then]. Trwające doładowanie
  /// jedzie dalej (bez startu od nowa), tylko z nowym [then].
  void _refill(VoidCallback then){
    if(_countdown.value == 0){
      _afterRefill = null;
      _countdown.stop();
      then();
      return;
    }
    final bool refilling = _afterRefill != null;
    _afterRefill = then;
    if(!refilling) _countdown.animateBack(0, duration: _CountdownCloseButton.ringDuration, curve: Curves.easeOut);
  }

  void _onCountdownStatus(AnimationStatus status){
    if(status == AnimationStatus.completed) return close();
    if(status != AnimationStatus.dismissed) return;
    final VoidCallback? after = _afterRefill;
    _afterRefill = null;
    after?.call();
  }

  @override
  void dispose(){
    _countdown.dispose();
    super.dispose();
  }

}

/// Pasek zmiany rozmiaru tekstu: `×` z odliczaniem do schowania paska
/// ([_CountdownCloseButton]), `−`, obecny rozmiar ([_SizeDrum]), `+`.
/// `−`/`+` przytrzymane powtarzają krok ([_RepeatingButton]).
class _TextResizeWidget extends StatelessWidget{

  final Animation<double> countdown;
  final bool showCountdown;
  final void Function()? onCloseTap;
  final bool Function()? onMinus;
  final bool Function()? onPlus;
  final void Function(_SizeButton button, bool held) onHeldChanged;

  const _TextResizeWidget({required this.countdown, required this.showCountdown, this.onCloseTap, this.onMinus, this.onPlus, required this.onHeldChanged});

  @override
  Widget build(BuildContext context) => Row(
      mainAxisSize: MainAxisSize.max,
      children: [

        _CountdownCloseButton(countdown: countdown, showCountdown: showCountdown, onTap: onCloseTap),

        Expanded(child: Container()),

        _RepeatingButton(
          icon: Icon(MdiIcons.minus, color: iconEnab_(context)),
          onStep: onMinus,
          onHeldChanged: (bool held) => onHeldChanged(_SizeButton.minus, held),
        ),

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

        _RepeatingButton(
          icon: Icon(MdiIcons.plus, color: iconEnab_(context)),
          onStep: onPlus,
          onHeldChanged: (bool held) => onHeldChanged(_SizeButton.plus, held),
        ),

      ]
  );

}

/// [AppButton], który przytrzymany powtarza krok jak klawisz na klawiaturze.
/// - Stuknięcie: jeden krok.
/// - Przytrzymanie: krok, gdy przytrzymanie zostaje rozpoznane, potem co
///   [repeatInterval]. Przestaje po zejściu ostatniego palca, kroku bez zmiany
///   ([onStep] zwraca `false`, granica rozmiaru), wyłączeniu przycisku albo
///   usunięciu z drzewa.
/// - Przytrzymanie bez palca (czytnik ekranu): jeden krok.
/// - Wyłączony ([onStep] `null`) palców nie liczy.
class _RepeatingButton extends StatefulWidget{

  static const Duration repeatInterval = Duration(milliseconds: 100);

  final Widget icon;

  /// Zwraca, czy krok coś zmienił; `null` — przycisk nieaktywny.
  final bool Function()? onStep;

  /// Pierwszy palec na przycisku (`true`) i zejście ostatniego (`false`).
  final void Function(bool held) onHeldChanged;

  const _RepeatingButton({required this.icon, this.onStep, required this.onHeldChanged});

  @override
  State<_RepeatingButton> createState() => _RepeatingButtonState();

}

class _RepeatingButtonState extends State<_RepeatingButton>{

  /// Palce na przycisku.
  final Set<int> _pointers = <int>{};
  Timer? _repeatTimer;

  void _startRepeat(){
    _stopRepeat();
    if(widget.onStep?.call() != true || _pointers.isEmpty) return;
    _repeatTimer = Timer.periodic(_RepeatingButton.repeatInterval, (Timer _){
      if(widget.onStep?.call() != true) _stopRepeat();
    });
  }

  void _stopRepeat(){
    _repeatTimer?.cancel();
    _repeatTimer = null;
  }

  void _pointerDown(PointerDownEvent event){
    if(widget.onStep == null) return;
    _pointers.add(event.pointer);
    if(_pointers.length == 1) widget.onHeldChanged(true);
  }

  void _pointerGone(PointerEvent event){
    // Puszczenie po usunięciu z drzewa też tu trafia (stała ścieżka trafienia).
    if(!mounted || !_pointers.remove(event.pointer) || _pointers.isNotEmpty) return;
    _stopRepeat();
    widget.onHeldChanged(false);
  }

  @override
  void didUpdateWidget(covariant _RepeatingButton oldWidget){
    super.didUpdateWidget(oldWidget);
    if(widget.onStep != null) return;
    // Wyłączony: koniec powtarzania i trzymania (palce się już nie liczą).
    _stopRepeat();
    if(_pointers.isEmpty) return;
    _pointers.clear();
    widget.onHeldChanged(false);
  }

  // Bez [onHeldChanged]: zamknięcie paska i tak zeruje trzymanie, a palce
  // zdjęte później należą do starej sesji.
  @override
  void dispose(){
    _stopRepeat();
    super.dispose();
  }

  // [AppButton] nie zgłasza końca przytrzymania (ani przerwania po jego
  // rozpoznaniu), więc palce liczy [Listener].
  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: _pointerDown,
    onPointerUp: _pointerGone,
    onPointerCancel: _pointerGone,
    child: AppButton(
      icon: widget.icon,
      onTap: widget.onStep,
      onLongPress: widget.onStep == null? null: _startRepeat,
    ),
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
/// szybkim szczypaniu albo przytrzymanym `−`/`+` przelatują po drodze
/// wszystkie liczby; im dalej od środka, tym bledsza liczba. Jedzie ze stałą
/// prędkością: przy krokach co [_RepeatingButton.repeatInterval] (odstęp
/// krótszy niż [duration]) każdy kolejny cel przejmuje ruch bez szarpnięcia.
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
