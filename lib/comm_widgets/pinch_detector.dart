import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

/// Szczypanie dwoma palcami nad [child] ([TwoFingerPinchRecognizer]).
/// Wyłączony ([enabled] `false`) — bez udziału w gestach; [child] zostaje
/// w drzewie (bez przebudowy).
class PinchDetector extends StatelessWidget{

  final bool enabled;
  /// Punkt ogniskowy (środek pary palców) we współrzędnych ekranu.
  final void Function(Offset focalPoint)? onStart;
  final void Function(PinchUpdateDetails details)? onUpdate;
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

/// Ruch szczypania; pozycje we współrzędnych ekranu.
@immutable
class PinchUpdateDetails{

  /// Skala od początku szczypania: odległość palców przez początkową (przez
  /// zmiany pary — bez skoku).
  final double scale;

  /// Środek pary palców; po zmianie pary jedzie dalej od miejsca, w którym
  /// był, bez skoku.
  final Offset focalPoint;

  /// Numer obecnej pary w tym szczypaniu (0 — pierwsza); rośnie, gdy palec
  /// z pary puszcza, a zostają co najmniej dwa.
  final int pairIndex;

  /// Palce obecnej pary na jej starcie i teraz (w tej samej kolejności).
  final (Offset, Offset) pairStart;
  final (Offset, Offset) pair;

  const PinchUpdateDetails({
    required this.scale,
    required this.focalPoint,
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
/// Skalę i punkt ogniskowy liczy z pary palców. Gdy któryś z pary puszcza,
/// a zostają co najmniej dwa — nowa para startuje od dotychczasowej skali
/// i punktu ogniskowego, bez skoku.
/// Przy usunięciu z drzewa [onEnd] się nie odpala.
class TwoFingerPinchRecognizer extends OneSequenceGestureRecognizer{

  TwoFingerPinchRecognizer({super.debugOwner});

  void Function(Offset focalPoint)? onStart;
  void Function(PinchUpdateDetails details)? onUpdate;
  VoidCallback? onEnd;

  /// Śledzone palce: wskaźnik → pozycja, w kolejności dotknięcia.
  final Map<int, Offset> _positions = {};

  /// Para, z której liczona jest skala, jej pozycje i odległość na starcie
  /// pary; `null` — nie szczypie.
  ({int a, int b, Offset startA, Offset startB, double distance})? _pair;

  /// Numer obecnej pary w tym szczypaniu.
  int _pairIndex = 0;

  /// Skala z poprzednich par tego samego szczypania.
  double _scaleBefore = 1;

  /// Przesunięcie punktu ogniskowego względem środka obecnej pary — po zmianie
  /// pary punkt ogniskowy jedzie dalej od miejsca, w którym był.
  Offset _focalShift = Offset.zero;

  bool get _pinching => _pair != null;

  bool _inPair(int pointer) => pointer == _pair?.a || pointer == _pair?.b;

  double _distance(int a, int b) => (_positions[a]! - _positions[b]!).distance;

  double get _scale{
    final pair = _pair!;
    if(pair.distance == 0) return _scaleBefore;
    return _scaleBefore*_distance(pair.a, pair.b)/pair.distance;
  }

  /// Środek obecnej pary.
  Offset get _mid{
    final pair = _pair!;
    return (_positions[pair.a]! + _positions[pair.b]!)/2;
  }

  Offset get _focal => _mid + _focalShift;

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
    _pair = (a: a, b: b, startA: _positions[a]!, startB: _positions[b]!, distance: _distance(a, b));
  }

  PinchUpdateDetails get _details{
    final pair = _pair!;
    return PinchUpdateDetails(
      scale: _scale,
      focalPoint: _focal,
      pairIndex: _pairIndex,
      pairStart: (pair.startA, pair.startB),
      pair: (_positions[pair.a]!, _positions[pair.b]!),
    );
  }

  void _forget(int pointer){
    if(!_positions.containsKey(pointer)) return;
    if(!_inPair(pointer)){
      _positions.remove(pointer);
      return;
    }
    final Offset focal = _focal;
    _fold();
    _positions.remove(pointer);
    _pickPair();
    if(_pinching){
      _focalShift = focal - _mid;
      _pairIndex++;
    }else{
      _scaleBefore = 1;
      _focalShift = Offset.zero;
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
    _focalShift = Offset.zero;
    _pairIndex = 0;
    // Wszystkie śledzone palce są odtąd tylko nasze (wraca tu dla każdego).
    resolve(GestureDisposition.accepted);
    if(onStart != null){
      final Offset focal = _focal;
      invokeCallback<void>('onStart', () => onStart!(focal));
    }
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
    _scaleBefore = 1;
    _focalShift = Offset.zero;
    _pairIndex = 0;
  }

  @override
  String get debugDescription => 'TwoFingerPinchRecognizer';

}
