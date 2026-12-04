import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/comm_widgets/app_tooltip.dart';
import 'package:harcapp_core/song_book/song_editor/widgets/error_widget.dart';
import 'package:harcapp_core/song_book/song_editor/widgets/song_part_editor_template/errors.dart';
import 'package:harcapp_core/song_book/song_editor/widgets/song_part_editor_template/song_part_editor_template.dart';

/// The text fields of the editor: the words first, then the chords.
List<RenderEditable> _editables(WidgetTester tester) {
  final found = <RenderEditable>[];
  void visit(RenderObject o) {
    if (o is RenderEditable) found.add(o);
    o.visitChildren(visit);
  }
  visit(tester.binding.renderView);
  return found;
}

/// Where each line of [e] starts, top to bottom, on the screen.
List<double> _lineTops(RenderEditable e) {
  final text = e.text!.toPlainText();
  final tops = <double>[];
  int offset = 0;
  for (final line in text.split('\n')) {
    // The caret at the start of a line spans the whole line.
    final caret = e.getLocalRectForCaret(TextPosition(offset: offset));
    tops.add(e.localToGlobal(Offset(0, caret.top)).dy);
    offset += line.length + 1;
  }
  return tops;
}

Future<void> _pump(WidgetTester tester, {required String text, required String chords}) async {
  tester.view.physicalSize = const Size(900, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    theme: ThemeData(cardTheme: const CardThemeData(color: Colors.white)),
    home: Scaffold(body: SizedBox(width: 700, height: 1900, child: SongPartEditorTemplate(
      isRefren: false,
      initText: text,
      initChord: chords,
    ))),
  ));
  await tester.pumpAndSettle();
}

void main() {
  final text = List.generate(30, (i) => 'Linijka ${i + 1} żółć gęślą jaźń').join('\n');
  final chords = List.generate(30, (i) => i.isEven ? 'a C d E' : 'G').join('\n');

  testWidgets('words, chords and stripes stay lined up over many lines', (tester) async {
    await _pump(tester, text: text, chords: chords);

    final fields = _editables(tester);
    expect(fields, hasLength(2));
    final textTops = _lineTops(fields[0]);
    final chordTops = _lineTops(fields[1]);

    // The stripes: the coloured boxes of one line height, per field.
    final stripeTops = find
        .byWidgetPredicate((w) => w is Container && w.color != null && w.constraints?.maxHeight != null)
        .evaluate()
        .map((e) => (e.renderObject as RenderBox).localToGlobal(Offset.zero).dy)
        .toList();
    expect(stripeTops, hasLength(60));

    final lineHeight = stripeTops[1] - stripeTops[0];
    expect(fields[0].preferredLineHeight, lineHeight);
    for (int i = 0; i < 30; i++) {
      expect(stripeTops[i], stripeTops[0] + i * lineHeight, reason: 'line ${i + 1}: stripe');
      expect(textTops[i], stripeTops[i], reason: 'line ${i + 1}: words vs stripe');
      expect(chordTops[i], stripeTops[30 + i], reason: 'line ${i + 1}: chords vs stripe');
    }
  });

  testWidgets('an error tints its line and tells what is wrong on hover', (tester) async {
    // Line 2 is too long, line 3 has no chords.
    await _pump(tester, text: 'krótka\n${'x' * (MAX_TEXT_LINE_LENGTH + 1)}\nbez chwytów', chords: 'a\nC\n');

    final fields = _editables(tester);
    final tops = _lineTops(fields[0]);
    final textLeft = fields[0].localToGlobal(Offset.zero).dx;
    final chordsLeft = fields[1].localToGlobal(Offset.zero).dx;

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);

    // Over the too-long line of the words.
    await mouse.addPointer(location: Offset(textLeft + 5, tops[1] + 5));
    await tester.pump();
    // Not at once: like every tooltip, after a while.
    expect(find.text(TextTooLongError().text), findsNothing);
    await tester.pump(AppTooltipStyle.waitDuration);
    expect(find.text(TextTooLongError().text), findsOneWidget);
    expect(find.text(ChordsMissingError().text), findsNothing);

    // Over the missing chords of line 3.
    await mouse.moveTo(Offset(chordsLeft + 5, tops[2] + 5));
    await tester.pump(AppTooltipStyle.waitDuration);
    expect(find.text(TextTooLongError().text), findsNothing);
    expect(find.text(ChordsMissingError().text), findsOneWidget);

    // Over a line with nothing wrong.
    await mouse.moveTo(Offset(textLeft + 5, tops[0] + 5));
    await tester.pump();
    expect(find.text(TextTooLongError().text), findsNothing);
    expect(find.text(ChordsMissingError().text), findsNothing);
  });

  testWidgets('a highlighted line can still be clicked into', (tester) async {
    await _pump(tester, text: 'krótka\n${'x' * (MAX_TEXT_LINE_LENGTH + 1)}', chords: 'a\nC');

    final fields = _editables(tester);
    final tops = _lineTops(fields[0]);
    await tester.tapAt(Offset(fields[0].localToGlobal(Offset.zero).dx + 5, tops[1] + 5));
    await tester.pump();

    expect(fields[0].hasFocus, isTrue);
  });

  testWidgets('a click far to the right of a line puts the cursor at its end', (tester) async {
    await _pump(tester, text: 'krótka\nAla ma kota\nkoniec', chords: 'a\nC\nd');

    final fields = _editables(tester);
    final words = fields[0];
    final tops = _lineTops(words);
    final chordsLeft = fields[1].localToGlobal(Offset.zero).dx;

    // Just left of the chords card: far from the end of the words.
    await tester.tapAt(Offset(chordsLeft - 40, tops[1] + 5));
    await tester.pump();

    expect(words.hasFocus, isTrue);
    expect(words.selection, const TextSelection.collapsed(offset: 'krótka\nAla ma kota'.length, affinity: TextAffinity.upstream));
  });

  testWidgets('the legend has one row per problem, with its lines', (tester) async {
    // No chords on lines 1, 3, 4; line 2 too long.
    final long = 'x' * (MAX_TEXT_LINE_LENGTH + 1);
    tester.view.physicalSize = const Size(900, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(cardTheme: const CardThemeData(color: Colors.white)),
      home: Scaffold(body: SizedBox(width: 700, height: 1900, child: SongPartEditorTemplate(
        isRefren: false,
        initText: 'a\n$long\nc\nd',
        initChord: '\nC\n\n',
        bottomBuilder: (context, state) => const ErrorListWidget(true),
      ))),
    ));
    await tester.pumpAndSettle();

    expect(find.text(ChordsMissingError().text), findsOneWidget);
    expect(find.text('1, 3, …'), findsOneWidget);
    expect(find.text(TextTooLongError().text), findsOneWidget);
    expect(find.descendant(of: find.byType(ErrorInfoLine), matching: find.text('2')), findsOneWidget);
  });
}
