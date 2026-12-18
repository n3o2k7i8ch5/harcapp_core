import 'package:flutter/material.dart';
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
