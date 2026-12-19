import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/comm_widgets/app_tooltip.dart';
import 'package:harcapp_core/song_book/song_editor/widgets/error_widget.dart';
import 'package:harcapp_core/song_book/song_editor/widgets/song_part_editor_template/errors.dart';
import 'package:harcapp_core/song_book/song_editor/widgets/song_part_editor_template/song_part_editor_template.dart';

/// Pola tekstowe edytora: najpierw słowa, potem chwyty.
List<RenderEditable> _editables(WidgetTester tester) {
  final List<RenderEditable> found = <RenderEditable>[];
  void visit(RenderObject o) {
    if (o is RenderEditable) found.add(o);
    o.visitChildren(visit);
  }
  visit(tester.binding.renderView);
  return found;
}

/// Górna krawędź każdego wersu [e] na ekranie, od góry w dół.
List<double> _lineTops(RenderEditable e) {
  final String text = e.text!.toPlainText();
  final List<double> tops = <double>[];
  int offset = 0;
  for (final String line in text.split('\n')) {
    // Karetka na początku linii obejmuje całą wysokość wiersza.
    final Rect caret = e.getLocalRectForCaret(TextPosition(offset: offset));
    tops.add(e.localToGlobal(Offset(0, caret.top)).dy);
    offset += line.length + 1;
  }
  return tops;
}

Future<void> _pump(
  WidgetTester tester, {
  required String text,
  required String chords,
  Size viewSize = const Size(700, 400),
  Widget Function(BuildContext, SongPartEditorTemplateState)? topBuilder,
  Widget Function(BuildContext, SongPartEditorTemplateState)? bottomBuilder,
}) async {
  tester.view.physicalSize = viewSize;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    theme: ThemeData(cardTheme: const CardThemeData(color: Colors.white)),
    home: Scaffold(body: SizedBox(
      width: viewSize.width - 40,
      height: viewSize.height - 40,
      child: SongPartEditorTemplate(
        isRefren: false,
        initText: text,
        initChord: chords,
        topBuilder: topBuilder,
        bottomBuilder: bottomBuilder,
      ),
    )),
  ));
  await tester.pumpAndSettle();
}

void main() {
  final String text = List<String>.generate(30, (int i) => 'Linijka ${i + 1} żółć gęślą jaźń').join('\n');
  final String chords = List<String>.generate(30, (int i) => i.isEven ? 'a C d E' : 'G').join('\n');

  testWidgets('słowa, chwyty i paski w tle trzymają równy poziom na wielu liniach', (WidgetTester tester) async {
    await _pump(tester, text: text, chords: chords, viewSize: const Size(740, 1200));

    final List<RenderEditable> fields = _editables(tester);
    expect(fields, hasLength(2));
    final List<double> textTops = _lineTops(fields[0]);
    final List<double> chordTops = _lineTops(fields[1]);

    // Paski w tle: kolorowe prostokąty wysokości jednej linii, dla obu pól.
    final List<double> stripeTops = find
        .byWidgetPredicate((Widget w) => w is Container && w.color != null && w.constraints?.maxHeight != null)
        .evaluate()
        .map((Element e) => (e.renderObject! as RenderBox).localToGlobal(Offset.zero).dy)
        .toList();
    expect(stripeTops, hasLength(60));

    final double lineHeight = stripeTops[1] - stripeTops[0];
    expect(fields[0].preferredLineHeight, lineHeight);
    for (int i = 0; i < 30; i++) {
      expect(stripeTops[i], stripeTops[0] + i * lineHeight, reason: 'linia ${i + 1}: pasek');
      expect(textTops[i], stripeTops[i], reason: 'linia ${i + 1}: słowa vs pasek');
      expect(chordTops[i], stripeTops[30 + i], reason: 'linia ${i + 1}: chwyty vs pasek');
    }
  });

  testWidgets('błąd podświetla linię i pokazuje opis po najechaniu myszą', (WidgetTester tester) async {
    // Linia 2 za długa, linia 3 bez chwytów.
    await _pump(tester, text: 'krótka\n${'x' * (MAX_TEXT_LINE_LENGTH + 1)}\nbez chwytów', chords: 'a\nC\n');

    final List<RenderEditable> fields = _editables(tester);
    final List<double> tops = _lineTops(fields[0]);
    final double textLeft = fields[0].localToGlobal(Offset.zero).dx;
    final double chordsLeft = fields[1].localToGlobal(Offset.zero).dx;

    final TestGesture mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);

    // Nad za długim wersem słów.
    await mouse.addPointer(location: Offset(textLeft + 5, tops[1] + 5));
    await tester.pump();
    // Nie od razu: jak każdy tooltip, po chwili.
    expect(find.text(TextTooLongError().text), findsNothing);
    await tester.pump(AppTooltipStyle.waitDuration);
    expect(find.text(TextTooLongError().text), findsOneWidget);
    expect(find.text(ChordsMissingError().text), findsNothing);

    // Nad brakującymi chwytami w linii 3.
    await mouse.moveTo(Offset(chordsLeft + 5, tops[2] + 5));
    await tester.pump(AppTooltipStyle.waitDuration);
    expect(find.text(TextTooLongError().text), findsNothing);
    expect(find.text(ChordsMissingError().text), findsOneWidget);

    // Nad poprawną linią.
    await mouse.moveTo(Offset(textLeft + 5, tops[0] + 5));
    await tester.pump();
    expect(find.text(TextTooLongError().text), findsNothing);
    expect(find.text(ChordsMissingError().text), findsNothing);
  });

  testWidgets('w podświetloną linię dalej da się kliknąć', (WidgetTester tester) async {
    await _pump(tester, text: 'krótka\n${'x' * (MAX_TEXT_LINE_LENGTH + 1)}', chords: 'a\nC');

    final List<RenderEditable> fields = _editables(tester);
    final List<double> tops = _lineTops(fields[0]);
    await tester.tapAt(Offset(fields[0].localToGlobal(Offset.zero).dx + 5, tops[1] + 5));
    await tester.pump();

    expect(fields[0].hasFocus, isTrue);
  });

  testWidgets('klik daleko na prawo od wersu stawia kursor na jego końcu', (WidgetTester tester) async {
    await _pump(tester, text: 'krótka\nAla ma kota\nkoniec', chords: 'a\nC\nd');

    final List<RenderEditable> fields = _editables(tester);
    final RenderEditable words = fields[0];
    final List<double> tops = _lineTops(words);
    final double chordsLeft = fields[1].localToGlobal(Offset.zero).dx;

    // Tuż na lewo od karty chwytów: daleko za końcem słów.
    await tester.tapAt(Offset(chordsLeft - 40, tops[1] + 5));
    await tester.pump();

    expect(words.hasFocus, isTrue);
    expect(words.selection, const TextSelection.collapsed(offset: 'krótka\nAla ma kota'.length, affinity: TextAffinity.upstream));
  });

  testWidgets('legenda błędów ma wiersz na rodzaj błędu z numerami linii', (WidgetTester tester) async {
    // Brak chwytów w liniach 1, 3, 4; linia 2 za długa.
    final String long = 'x' * (MAX_TEXT_LINE_LENGTH + 1);
    await _pump(
      tester,
      text: 'a\n$long\nc\nd',
      chords: '\nC\n\n',
      bottomBuilder: (BuildContext context, SongPartEditorTemplateState state) => const ErrorListWidget(true),
    );

    expect(find.text(ChordsMissingError().text), findsOneWidget);
    expect(find.text('1, 3, …'), findsOneWidget);
    expect(find.text(TextTooLongError().text), findsOneWidget);
    expect(find.descendant(of: find.byType(ErrorInfoLine), matching: find.text('2')), findsOneWidget);
  });

  testWidgets('przyciski tonacji przesuwają chwyty o półton w górę i w dół', (WidgetTester tester) async {
    await _pump(
      tester,
      text: 'Raz\nDwa',
      chords: 'C a\nH x2',
      topBuilder: (BuildContext context, SongPartEditorTemplateState state) => const ButtonsWidget(isRefren: false),
    );

    String chordsText() => tester.widgetList<EditableText>(find.byType(EditableText)).last.controller.text;

    await tester.tap(find.byIcon(MdiIcons.chevronDoubleUp));
    await tester.pump();
    expect(chordsText(), 'Cis b\nC x2');

    await tester.tap(find.byIcon(MdiIcons.chevronDoubleDown));
    await tester.tap(find.byIcon(MdiIcons.chevronDoubleDown));
    await tester.pump();
    expect(chordsText(), 'H gis\nB x2');
  });
}
