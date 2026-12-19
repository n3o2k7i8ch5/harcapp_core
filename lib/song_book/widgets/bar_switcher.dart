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

/// Pasek, który sam się chowa (rozmiar tekstu, tonacja): czy widoczny
/// i odliczanie do jego schowania ([countdown]: 0 → 1; kółko wokół `×`,
/// [CountdownCloseButton]).
/// - [open]: pasek z kółkiem, które od razu odlicza; przy otwartym — jak
///   [restart].
/// - [restart] (ruch na pasku): kółko doładowuje się i odlicza od nowa;
///   przy wstrzymanym ([setHeld]) i zamkniętym pasku nic.
/// - [setHeld] (np. szczypanie): pasek otwarty, bez kółka; gdy był już
///   otwarty, kółko najpierw doładowuje się do pełna, potem gaśnie. Po
///   puszczeniu kółko się pojawia i odlicza.
/// - [close] (`×`) albo koniec odliczania: pasek znika.
class AutoHideBarController extends ChangeNotifier{

  /// Pasek znika po tym czasie bez ruchu.
  static const Duration autoHideDelay = Duration(seconds: 5);

  final AnimationController _countdown;
  bool _visible = false;
  bool _countdownVisible = false;
  bool _held = false;

  /// Rośnie przy każdym przejściu; doładowanie, w trakcie którego stan się
  /// zmienił, już nic nie robi.
  int _generation = 0;

  AutoHideBarController({required TickerProvider vsync}):
    _countdown = AnimationController(vsync: vsync, duration: autoHideDelay){
    _countdown.addStatusListener((AnimationStatus status){
      if(status == AnimationStatus.completed) close();
    });
  }

  Animation<double> get countdown => _countdown;
  bool get visible => _visible;
  bool get countdownVisible => _countdownVisible;

  void open(){
    if(_visible) return restart();
    _generation++;
    _visible = true;
    _countdownVisible = true;
    _countdown.forward(from: 0);
    notifyListeners();
  }

  void setHeld(bool held){
    if(held == _held) return;
    _held = held;
    _generation++;
    if(held){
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
    if(_held || !_visible) return;
    _generation++;
    _refill(_countdown.forward);
  }

  /// Odliczanie stoi, gdzie było (wychodzący pasek go nie zmienia); otwarcie
  /// zaczyna od pełnego kółka.
  void close(){
    if(!_visible) return;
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
    _countdown.animateBack(0, duration: CountdownCloseButton.ringDuration, curve: Curves.easeOut).then((_){
      if(generation == _generation) then();
    });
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
