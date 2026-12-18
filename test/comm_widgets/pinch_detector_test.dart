import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/comm_widgets/pinch_detector.dart';

/// Wewnętrzny gest, który od razu bierze drugi palec, a pierwszego nie
/// rozstrzyga; zapisuje, które palce przegrał.
class _SecondPointerEager extends OneSequenceGestureRecognizer{

  final List<int> rejected = [];
  int _pointers = 0;

  @override
  void addAllowedPointer(PointerDownEvent event){
    startTrackingPointer(event.pointer, event.transform);
    if(++_pointers == 2) resolvePointer(event.pointer, GestureDisposition.accepted);
  }

  @override
  void handleEvent(PointerEvent event){
    if(event is PointerUpEvent || event is PointerCancelEvent) stopTrackingPointer(event.pointer);
  }

  @override
  void rejectGesture(int pointer){
    rejected.add(pointer);
    stopTrackingPointer(pointer);
  }

  @override
  void didStopTrackingLastPointer(int pointer) => _pointers = 0;

  @override
  String get debugDescription => '_SecondPointerEager';

}

/// Pole, które łapie dotyk w całości.
const Widget _area = ColoredBox(color: Color(0xFFFFFFFF), child: SizedBox.expand());

class _Counter extends StatefulWidget{
  const _Counter();
  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter>{
  int value = 0;
  @override
  Widget build(BuildContext context) => _area;
}

void main(){

  late int starts;
  late int ends;
  late List<double> scales;
  late List<Offset> focals;
  late List<PinchUpdateDetails> updates;

  setUp((){
    starts = 0;
    ends = 0;
    scales = [];
    focals = [];
    updates = [];
  });

  Widget detector(Widget child, {bool enabled = true}) => Directionality(
    textDirection: TextDirection.ltr,
    child: PinchDetector(
      enabled: enabled,
      onStart: (focal){
        starts++;
        focals.add(focal);
      },
      onUpdate: (details){
        scales.add(details.scale);
        focals.add(details.focalPoint);
        updates.add(details);
      },
      onEnd: () => ends++,
      child: child,
    ),
  );

  testWidgets('przewijanie jednym palcem już wygrało: drugi palec nie zaczyna szczypania, przewijanie trwa', (tester) async {
    final ScrollController scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(detector(ListView(
      controller: scroll,
      children: [for(int i = 0; i < 100; i++) SizedBox(height: 50, child: Text('$i'))],
    )));
    final Offset center = tester.getCenter(find.byType(ListView));

    final TestGesture a = await tester.startGesture(center, pointer: 1);
    await a.moveBy(const Offset(0, -40));
    await a.moveBy(const Offset(0, -40));
    await tester.pump();
    final double scrolled = scroll.offset;
    expect(scrolled, greaterThan(0));

    final TestGesture b = await tester.startGesture(center + const Offset(0, 100), pointer: 2);
    await tester.pump();
    for(int i = 0; i < 3; i++){
      await a.moveBy(const Offset(0, -30));
      await b.moveBy(const Offset(0, -30));
      await tester.pump();
    }
    expect(scroll.offset, greaterThan(scrolled));
    await a.up();
    await b.up();
    await tester.pumpAndSettle();
    expect((starts, scales.length, ends), (0, 0, 0));
  });

  testWidgets('drugi palec wygrany przez wewnętrzny gest: bez szczypania, pierwszy palec nietknięty', (tester) async {
    final _SecondPointerEager inner = _SecondPointerEager();
    await tester.pumpWidget(detector(RawGestureDetector(
      gestures: {
        _SecondPointerEager: GestureRecognizerFactoryWithHandlers<_SecondPointerEager>(() => inner, (_){}),
      },
      child: _area,
    )));
    final Offset center = tester.getCenter(find.byType(ColoredBox));

    final TestGesture a = await tester.startGesture(center - const Offset(50, 0), pointer: 1);
    final TestGesture b = await tester.startGesture(center + const Offset(50, 0), pointer: 2);
    await tester.pump();
    await b.moveBy(const Offset(50, 0));
    await tester.pump();
    expect(inner.rejected, isEmpty);
    expect(starts, 0);

    await b.up();
    await a.up();
    await tester.pump();
    expect((starts, scales.length, ends), (0, 0, 0));
    expect(inner.rejected, isNot(contains(1)));
  });

  testWidgets('po puszczeniu jednego palca nowy drugi palec zaczyna nowe szczypanie od skali 1', (tester) async {
    await tester.pumpWidget(detector(_area));
    final Offset center = tester.getCenter(find.byType(ColoredBox));

    final TestGesture a = await tester.startGesture(center - const Offset(50, 0), pointer: 1);
    final TestGesture b = await tester.startGesture(center + const Offset(50, 0), pointer: 2);
    await b.moveBy(const Offset(100, 0));
    await tester.pump();
    expect(starts, 1);
    expect(scales.last, closeTo(2, 1e-9));

    await b.up();
    await tester.pump();
    expect(ends, 1);
    scales.clear();

    final TestGesture c = await tester.startGesture(center + const Offset(50, 0), pointer: 3);
    await c.moveBy(const Offset(10, 0));
    await tester.pump();
    expect(starts, 2);
    expect(scales.single, closeTo(1.1, 1e-9));

    await a.up();
    await c.up();
    await tester.pump();
    expect(ends, 2);
  });

  testWidgets('trzeci palec poza parą: bez onUpdate, gdy rusza się tylko on', (tester) async {
    await tester.pumpWidget(detector(_area));
    final Offset center = tester.getCenter(find.byType(ColoredBox));

    final TestGesture a = await tester.startGesture(center - const Offset(50, 0), pointer: 1);
    final TestGesture b = await tester.startGesture(center + const Offset(50, 0), pointer: 2);
    final TestGesture c = await tester.startGesture(center + const Offset(0, 100), pointer: 3);
    await c.moveBy(const Offset(0, 50));
    await tester.pump();
    expect(scales, isEmpty);

    await b.moveBy(const Offset(50, 0));
    await tester.pump();
    expect(scales.single, closeTo(1.5, 1e-9));

    for(final g in [a, b, c]) await g.up();
    await tester.pump();
    expect((starts, ends), (1, 1));
  });

  testWidgets('para startuje z palców w jednym punkcie: skala od pierwszego rozsunięcia', (tester) async {
    await tester.pumpWidget(detector(_area));
    final Offset center = tester.getCenter(find.byType(ColoredBox));

    final TestGesture a = await tester.startGesture(center, pointer: 1);
    final TestGesture b = await tester.startGesture(center, pointer: 2);
    await b.moveBy(const Offset(40, 0));
    await b.moveBy(const Offset(40, 0));
    await tester.pump();
    expect(scales.single, closeTo(2, 1e-9));

    await a.up();
    await b.up();
    await tester.pump();
  });

  testWidgets('punkt ogniskowy: środek pary, na ekranie', (tester) async {
    await tester.pumpWidget(detector(_area));
    final Offset center = tester.getCenter(find.byType(ColoredBox));

    final TestGesture a = await tester.startGesture(center - const Offset(50, 0), pointer: 1);
    final TestGesture b = await tester.startGesture(center + const Offset(50, 20), pointer: 2);
    await tester.pump();
    expect(focals.single, center + const Offset(0, 10));

    await b.moveBy(const Offset(40, 0));
    await tester.pump();
    expect(focals.last, center + const Offset(20, 10));

    await a.up();
    await b.up();
    await tester.pump();
  });

  testWidgets('pozycje pary: na jej starcie i teraz; numer pary rośnie przy zmianie', (tester) async {
    await tester.pumpWidget(detector(_area));
    final Offset center = tester.getCenter(find.byType(ColoredBox));
    final Offset pa = center - const Offset(50, 0);
    final Offset pb = center + const Offset(50, 0);
    final Offset pc = center + const Offset(0, 100);

    final TestGesture a = await tester.startGesture(pa, pointer: 1);
    final TestGesture b = await tester.startGesture(pb, pointer: 2);
    final TestGesture c = await tester.startGesture(pc, pointer: 3);
    await b.moveBy(const Offset(30, 0));
    await tester.pump();
    expect(updates.last.pairIndex, 0);
    expect(updates.last.pairStart, (pa, pb));
    expect(updates.last.pair, (pa, pb + const Offset(30, 0)));

    // Puszczony palec z pary: para (a, c) od pozycji z chwili zmiany.
    await b.up();
    await c.moveBy(const Offset(0, 20));
    await tester.pump();
    expect(updates.last.pairIndex, 1);
    expect(updates.last.pairStart, (pa, pc));
    expect(updates.last.pair, (pa, pc + const Offset(0, 20)));

    await a.up();
    await c.up();
    await tester.pump();

    // Następne szczypanie znów od pierwszej pary.
    final TestGesture d = await tester.startGesture(pa, pointer: 4);
    final TestGesture e = await tester.startGesture(pb, pointer: 5);
    await e.moveBy(const Offset(10, 0));
    await tester.pump();
    expect(updates.last.pairIndex, 0);
    await d.up();
    await e.up();
    await tester.pump();
  });

  testWidgets('zmiana pary (trzeci palec): punkt ogniskowy i skala bez skoku', (tester) async {
    await tester.pumpWidget(detector(_area));
    final Offset center = tester.getCenter(find.byType(ColoredBox));

    final TestGesture a = await tester.startGesture(center - const Offset(50, 0), pointer: 1);
    final TestGesture b = await tester.startGesture(center + const Offset(50, 0), pointer: 2);
    final TestGesture c = await tester.startGesture(center + const Offset(0, 100), pointer: 3);
    await b.moveBy(const Offset(50, 0));
    await tester.pump();
    final Offset focal = focals.last;
    final double scale = scales.last;

    // Puszczony palec z pary: para (a, c), punkt ogniskowy jedzie dalej od starego.
    await b.up();
    await c.moveBy(const Offset(0, 1));
    await tester.pump();
    expect(focals.last.dx, closeTo(focal.dx, 1e-9));
    expect(focals.last.dy, closeTo(focal.dy + 0.5, 1e-9));
    expect(scales.last, closeTo(scale*(Offset(50, 101).distance/Offset(50, 100).distance), 1e-9));

    await a.up();
    await c.up();
    await tester.pump();
    expect((starts, ends), (1, 1));
  });

  testWidgets('włączanie i wyłączanie nie przebudowuje dziecka', (tester) async {
    _CounterState counter() => tester.state<_CounterState>(find.byType(_Counter));
    await tester.pumpWidget(detector(const _Counter()));
    counter().value = 7;

    await tester.pumpWidget(detector(const _Counter(), enabled: false));
    expect(counter().value, 7);

    // Wyłączony — dwa palce nic nie robią.
    final Offset center = tester.getCenter(find.byType(_Counter));
    final TestGesture a = await tester.startGesture(center - const Offset(50, 0), pointer: 1);
    final TestGesture b = await tester.startGesture(center + const Offset(50, 0), pointer: 2);
    await b.moveBy(const Offset(50, 0));
    await a.up();
    await b.up();
    await tester.pump();
    expect((starts, scales.length, ends), (0, 0, 0));

    await tester.pumpWidget(detector(const _Counter()));
    expect(counter().value, 7);
  });

}
