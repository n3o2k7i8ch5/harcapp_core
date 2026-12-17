import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

/// Szczypanie dwoma palcami nad [child] ([TwoFingerPinchRecognizer]).
/// Wyłączony ([enabled] `false`) — sam [child], bez udziału w gestach.
class PinchDetector extends StatelessWidget{

  final bool enabled;
  final VoidCallback? onStart;
  /// Skala od początku szczypania: odległość palców przez początkową.
  final void Function(double scale)? onUpdate;
  final VoidCallback? onEnd;
  final Widget child;

  const PinchDetector({
    this.enabled = true,
    this.onStart,
    this.onUpdate,
    this.onEnd,
    required this.child,
    super.key,
  });

  @override
  Widget build(BuildContext context){
    if(!enabled) return child;
    return RawGestureDetector(
      gestures: {
        TwoFingerPinchRecognizer: GestureRecognizerFactoryWithHandlers<TwoFingerPinchRecognizer>(
          () => TwoFingerPinchRecognizer(debugOwner: this),
          (recognizer) => recognizer
            ..onStart = onStart
            ..onUpdate = onUpdate
            ..onEnd = onEnd,
        ),
      },
      child: child,
    );
  }

}

/// Szczypanie dwoma palcami. Z jednym palcem bierny: oddaje go innym gestom
/// (przewijanie, dotknięcie); gdy inny gest go wygra — zapomina o nim. Drugi
/// palec zabiera innym gestom wszystkie śledzone palce, więc przy szczypaniu
/// nic się nie przewija ani nie odpala pod palcem, który stoi.
///
/// Skalę liczy z pary palców. Gdy palców się dokłada albo któryś z pary
/// puszcza, a zostają co najmniej dwa — nowa para startuje od dotychczasowej
/// skali, bez skoku. Przy usunięciu z drzewa [onEnd] się nie odpala.
class TwoFingerPinchRecognizer extends OneSequenceGestureRecognizer{

  TwoFingerPinchRecognizer({super.debugOwner});

  VoidCallback? onStart;
  void Function(double scale)? onUpdate;
  VoidCallback? onEnd;

  /// Śledzone palce: wskaźnik → pozycja, w kolejności dotknięcia.
  final Map<int, Offset> _positions = {};

  /// Para, z której liczona jest skala, i jej odległość na starcie pary;
  /// `null` — nie szczypie.
  ({int a, int b, double distance})? _pair;

  /// Skala z poprzednich par tego samego szczypania.
  double _scaleBefore = 1;

  bool get _pinching => _pair != null;

  double _distance(int a, int b) => (_positions[a]! - _positions[b]!).distance;

  double get _scale{
    final pair = _pair!;
    if(pair.distance == 0) return _scaleBefore;
    return _scaleBefore*_distance(pair.a, pair.b)/pair.distance;
  }

  /// Skala obecnej pary zostaje w [_scaleBefore] — przed zmianą palców.
  void _fold(){
    if(_pinching) _scaleBefore = _scale;
  }

  /// Para z dwóch pierwszych palców; `null`, gdy jest ich mniej.
  void _pickPair(){
    if(_positions.length < 2){
      _pair = null;
      return;
    }
    final int a = _positions.keys.first;
    final int b = _positions.keys.elementAt(1);
    _pair = (a: a, b: b, distance: _distance(a, b));
  }

  void _forget(int pointer){
    if(!_positions.containsKey(pointer)) return;
    final bool wasPinching = _pinching;
    _fold();
    _positions.remove(pointer);
    _pickPair();
    if(wasPinching && !_pinching){
      _scaleBefore = 1;
      onEnd?.call();
    }
  }

  @override
  void addAllowedPointer(PointerDownEvent event){
    startTrackingPointer(event.pointer, event.transform);
    _positions[event.pointer] = event.position;
    if(_positions.length < 2) return;
    final bool wasPinching = _pinching;
    _fold();
    _pickPair();
    // Wszystkie śledzone palce są odtąd tylko nasze.
    resolve(GestureDisposition.accepted);
    if(!wasPinching) onStart?.call();
  }

  @override
  void handleEvent(PointerEvent event){
    if(!_positions.containsKey(event.pointer)) return;
    if(event is PointerMoveEvent){
      _positions[event.pointer] = event.position;
      if(_pinching) onUpdate?.call(_scale);
    }else if(event is PointerUpEvent || event is PointerCancelEvent){
      // Puszczony jedyny palec — szczypania nie było.
      if(!_pinching) resolvePointer(event.pointer, GestureDisposition.rejected);
      _forget(event.pointer);
      stopTrackingPointer(event.pointer);
    }
  }

  @override
  void rejectGesture(int pointer){
    _forget(pointer);
    stopTrackingPointer(pointer);
  }

  @override
  void didStopTrackingLastPointer(int pointer){
    _positions.clear();
    _pair = null;
    _scaleBefore = 1;
  }

  @override
  String get debugDescription => 'TwoFingerPinchRecognizer';

}
