import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

/// Szczypanie dwoma palcami nad [child] ([TwoFingerPinchRecognizer]).
/// Wyłączony ([enabled] `false`) — bez udziału w gestach; [child] zostaje
/// w drzewie (bez przebudowy).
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
  Widget build(BuildContext context) => RawGestureDetector(
    gestures: enabled? {
      TwoFingerPinchRecognizer: GestureRecognizerFactoryWithHandlers<TwoFingerPinchRecognizer>(
        () => TwoFingerPinchRecognizer(debugOwner: this),
        (recognizer) => recognizer
          ..onStart = onStart
          ..onUpdate = onUpdate
          ..onEnd = onEnd,
      ),
    }: const {},
    child: child,
  );

}

/// Szczypanie dwoma palcami. Z jednym palcem bierny: oddaje go innym gestom
/// (przewijanie, dotknięcie); gdy inny gest go wygra — zapomina o nim. Drugi
/// palec zgłasza się tylko po siebie; dopiero gdy go wygra, zabiera innym
/// gestom pozostałe śledzone palce i zaczyna szczypanie — więc przy
/// szczypaniu nic się nie przewija ani nie odpala pod palcem, który stoi,
/// a przegrany drugi palec nie rusza pierwszego.
///
/// Skalę liczy z pary palców. Gdy któryś z pary puszcza, a zostają co
/// najmniej dwa — nowa para startuje od dotychczasowej skali, bez skoku.
/// Przy usunięciu z drzewa [onEnd] się nie odpala.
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

  bool _inPair(int pointer) => pointer == _pair?.a || pointer == _pair?.b;

  double _distance(int a, int b) => (_positions[a]! - _positions[b]!).distance;

  double get _scale{
    final pair = _pair!;
    if(pair.distance == 0) return _scaleBefore;
    return _scaleBefore*_distance(pair.a, pair.b)/pair.distance;
  }

  /// Skala obecnej pary zostaje w [_scaleBefore] — przed zmianą pary. Skala 0
  /// (palce w jednym punkcie) się nie utrwala — dalej byłoby już tylko 0.
  void _fold(){
    if(!_pinching) return;
    final double scale = _scale;
    if(scale > 0) _scaleBefore = scale;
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
    if(!_inPair(pointer)){
      _positions.remove(pointer);
      return;
    }
    _fold();
    _positions.remove(pointer);
    _pickPair();
    if(!_pinching){
      _scaleBefore = 1;
      if(onEnd != null) invokeCallback<void>('onEnd', onEnd!);
    }
  }

  @override
  void addAllowedPointer(PointerDownEvent event){
    startTrackingPointer(event.pointer, event.transform);
    _positions[event.pointer] = event.position;
    // Kolejny palec chce tylko siebie; resztę bierze po wygranej ([acceptGesture]).
    if(_positions.length >= 2) resolvePointer(event.pointer, GestureDisposition.accepted);
  }

  @override
  void acceptGesture(int pointer){
    if(_pinching || _positions.length < 2) return;
    _pickPair();
    // Wszystkie śledzone palce są odtąd tylko nasze (wraca tu dla każdego).
    resolve(GestureDisposition.accepted);
    if(onStart != null) invokeCallback<void>('onStart', onStart!);
  }

  @override
  void handleEvent(PointerEvent event){
    if(!_positions.containsKey(event.pointer)) return;
    if(event is PointerMoveEvent){
      _positions[event.pointer] = event.position;
      if(!_inPair(event.pointer)) return;
      final pair = _pair!;
      // Para wystartowała z palców w jednym punkcie — liczy od pierwszego rozsunięcia.
      if(pair.distance == 0){
        _pair = (a: pair.a, b: pair.b, distance: _distance(pair.a, pair.b));
        return;
      }
      if(onUpdate != null) invokeCallback<void>('onUpdate', () => onUpdate!(_scale));
    }else if(event is PointerUpEvent || event is PointerCancelEvent){
      // Puszczony palec bez szczypania — nie nasz.
      if(!_pinching) resolvePointer(event.pointer, GestureDisposition.rejected);
      _forget(event.pointer);
      stopTrackingPointer(event.pointer);
    }
  }

  @override
  void rejectGesture(int pointer){
    _forget(pointer);
    // Bez wpisu po przegranej (inaczej wisiałby do następnego `resolve`).
    resolvePointer(pointer, GestureDisposition.rejected);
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
