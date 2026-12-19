import 'package:flutter/material.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:harcapp_core/comm_classes/color_pack.dart';
import 'package:harcapp_core/comm_widgets/app_button.dart';
import 'package:harcapp_core/values/dimen.dart';

/// Pasek na wysokość przycisku. Zmiana [child] (na widżet z innym kluczem)
/// w obie strony z góry: nowy zjeżdża z góry i się pojawia, poprzedni
/// zjeżdża w dół i gaśnie.
class BarSwitcher extends StatelessWidget{

  static const Duration duration = Duration(milliseconds: 300);

  final Widget child;

  const BarSwitcher({required this.child, super.key});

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

/// Pasek, który sam się chowa (rozmiar tekstu, tonacja): czy widoczny
/// i odliczanie do jego schowania ([countdown]: 0 → 1; kółko wokół `×`,
/// [CountdownCloseButton]).
/// - [open]: pasek z kółkiem, które od razu odlicza; przy otwartym — jak
///   [restart].
/// - [restart] (ruch na pasku): kółko doładowuje się i odlicza od nowa;
///   przy wstrzymanym ([paused]) i zamkniętym pasku nic.
/// - [close] (`×`) albo koniec odliczania: pasek znika.
/// Każde otwarcie to nowa [session]; zdarzenia ze starej nic nie robią.
/// Podklasy wstrzymują odliczanie ([paused]) i otwierają pasek bez kółka
/// ([openWithoutCountdown], [hideCountdown], [showCountdown]).
class AutoHideBarController extends ChangeNotifier{

  /// Pasek znika po tym czasie bez ruchu.
  static const Duration autoHideDelay = Duration(seconds: 5);

  final AnimationController _countdown;
  bool _visible = false;
  bool _countdownVisible = false;
  int _session = 0;

  /// Co zrobić, gdy doładowanie kółka dojdzie do pełna (`dismissed`);
  /// `null` — kółko się nie doładowuje.
  VoidCallback? _afterRefill;

  AutoHideBarController({required TickerProvider vsync}):
    _countdown = AnimationController(vsync: vsync, duration: autoHideDelay){
    _countdown.addStatusListener(_onCountdownStatus);
  }

  Animation<double> get countdown => _countdown;
  bool get visible => _visible;
  bool get countdownVisible => _countdownVisible;
  int get session => _session;

  /// Czy coś (np. palec na pasku) wstrzymuje odliczanie.
  @protected
  bool get paused => false;

  void open(){
    if(_visible) return restart();
    newSession();
    _visible = true;
    _countdownVisible = true;
    _afterRefill = null;
    _countdown.forward(from: 0);
    notifyListeners();
  }

  void restart(){
    if(paused || !_visible) return;
    refill(resumeCountdown);
  }

  /// Odliczanie stoi, gdzie było (wychodzący pasek go nie zmienia); otwarcie
  /// zaczyna od pełnego kółka.
  void close(){
    if(!_visible) return;
    newSession();
    _afterRefill = null;
    _countdown.stop();
    _visible = false;
    _countdownVisible = false;
    notifyListeners();
  }

  /// Otwarcie od razu bez kółka, pełnego na później (np. szczypanie).
  @protected
  void openWithoutCountdown(){
    newSession();
    _visible = true;
    _countdownVisible = false;
    _afterRefill = null;
    _countdown.value = 0;
  }

  /// Kółko doładowuje się do pełna, potem gaśnie.
  @protected
  void hideCountdown() => refill((){
    _countdownVisible = false;
    notifyListeners();
  });

  /// Kółko się pojawia, doładowuje i odlicza.
  @protected
  void showCountdown(){
    _countdownVisible = true;
    refill(resumeCountdown);
  }

  @protected
  @mustCallSuper
  void newSession() => _session++;

  /// Kółko pełne: odliczanie, o ile nic go nie wstrzymuje.
  @protected
  void resumeCountdown(){
    if(_visible && !paused) _countdown.forward();
  }

  /// Szybkie doładowanie kółka do pełna, potem [then]. Trwające doładowanie
  /// jedzie dalej (bez startu od nowa), tylko z nowym [then].
  @protected
  void refill(VoidCallback then){
    if(_countdown.value == 0){
      _afterRefill = null;
      _countdown.stop();
      then();
      return;
    }
    final bool refilling = _afterRefill != null;
    _afterRefill = then;
    if(!refilling) _countdown.animateBack(0, duration: CountdownCloseButton.ringDuration, curve: Curves.easeOut);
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

/// `×` z bladym kółkiem, które odlicza do schowania paska ([countdown]:
/// 0 → 1, kółko pełne → puste). Kółko pojawia się i gaśnie ([showCountdown])
/// płynnie.
class CountdownCloseButton extends StatelessWidget{

  /// Pojawianie się, gaśnięcie i doładowanie kółka.
  static const Duration ringDuration = Duration(milliseconds: 250);

  final Animation<double> countdown;
  final bool showCountdown;
  final void Function()? onTap;

  const CountdownCloseButton({required this.countdown, required this.showCountdown, this.onTap, super.key});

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
              builder: (BuildContext context, Widget? _) => CircularProgressIndicator(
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
