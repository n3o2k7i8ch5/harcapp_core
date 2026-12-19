import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

/// Szczypanie dwoma palcami nad [child] ([TwoFingerPinchRecognizer]).
/// Wyłączony ([enabled] `false`) — bez udziału w gestach; [child] zostaje
/// w drzewie (bez przebudowy).
class PinchDetector extends StatelessWidget{

  final bool enabled;
  /// Jak [RawGestureDetector.behavior].
  final HitTestBehavior? behavior;
  final VoidCallback? onStart;
  final void Function(PinchUpdateDetails details)? onUpdate;
  final VoidCallback? onEnd;
  final Widget child;

  const PinchDetector({
    this.enabled = true,
    this.behavior,
    this.onStart,
    this.onUpdate,
    this.onEnd,
    required this.child,
    super.key,
  });

  @override
  Widget build(BuildContext context) => RawGestureDetector(
    behavior: behavior,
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

/// Ruch pary palców; pozycje we współrzędnych ekranu.
@immutable
class PinchUpdateDetails{

  /// Numer obecnej pary w tym szczypaniu (0 — pierwsza); rośnie, gdy palec
  /// z pary puszcza, a zostają co najmniej dwa.
  final int pairIndex;

  /// Palce obecnej pary na jej starcie i teraz (w tej samej kolejności).
  final (Offset, Offset) pairStart;
  final (Offset, Offset) pair;

  const PinchUpdateDetails({
    required this.pairIndex,
    required this.pairStart,
    required this.pair,
  });

}

/// Szczypanie dwoma palcami. Z jednym palcem bierny: oddaje go innym gestom
/// (przewijanie, dotknięcie); gdy inny gest go wygra — zapomina o nim. Drugi
/// palec zgłasza się tylko po siebie; dopiero gdy go wygra, zabiera innym
/// gestom pozostałe śledzone palce i zaczyna szczypanie — więc przy
/// szczypaniu nic się nie przewija ani nie odpala pod palcem, który stoi,
/// a przegrany drugi palec nie rusza pierwszego.
///
/// Para to dwa najwcześniej położone palce. Gdy któryś z pary puszcza,
/// a zostają co najmniej dwa — nowa para (kolejny
/// [PinchUpdateDetails.pairIndex]) od pozycji z chwili zmiany.
/// Przy usunięciu z drzewa [onEnd] się nie odpala.
class TwoFingerPinchRecognizer extends OneSequenceGestureRecognizer{

  TwoFingerPinchRecognizer({super.debugOwner});

  VoidCallback? onStart;
  void Function(PinchUpdateDetails details)? onUpdate;
  VoidCallback? onEnd;

  /// Śledzone palce: wskaźnik → pozycja, w kolejności dotknięcia.
  final Map<int, Offset> _positions = {};

  /// Para palców i ich pozycje na starcie pary; `null` — nie szczypie.
  ({int a, int b, Offset startA, Offset startB})? _pair;

  /// Numer obecnej pary w tym szczypaniu.
  int _pairIndex = 0;

  bool get _pinching => _pair != null;

  bool _inPair(int pointer) => pointer == _pair?.a || pointer == _pair?.b;

  /// Para z dwóch pierwszych palców; `null`, gdy jest ich mniej.
  void _pickPair(){
    if(_positions.length < 2){
      _pair = null;
      return;
    }
    final int a = _positions.keys.first;
    final int b = _positions.keys.elementAt(1);
    _pair = (a: a, b: b, startA: _positions[a]!, startB: _positions[b]!);
  }

  PinchUpdateDetails get _details{
    final pair = _pair!;
    return PinchUpdateDetails(
      pairIndex: _pairIndex,
      pairStart: (pair.startA, pair.startB),
      pair: (_positions[pair.a]!, _positions[pair.b]!),
    );
  }

  void _forget(int pointer){
    if(!_positions.containsKey(pointer)) return;
    final bool inPair = _inPair(pointer);
    _positions.remove(pointer);
    if(!inPair) return;
    _pickPair();
    if(_pinching){
      _pairIndex++;
    }else{
      _pairIndex = 0;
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
    _pairIndex = 0;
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
      if(pair.startA == pair.startB){
        _pickPair();
        return;
      }
      if(onUpdate != null){
        final PinchUpdateDetails details = _details;
        invokeCallback<void>('onUpdate', () => onUpdate!(details));
      }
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
    _pairIndex = 0;
  }

  @override
  String get debugDescription => 'TwoFingerPinchRecognizer';

}
