import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/chords/widgets/text_field_fit_chords.dart';

Widget _app(Widget child) => MaterialApp(home: Material(child: child));

TextField _field(WidgetTester tester) =>
    tester.widget<TextField>(find.byType(TextField));

bool _disposed(TextEditingController controller) {
  try {
    controller.addListener(() {});
    return false;
  } on FlutterError {
    return true;
  }
}

void main() {
  testWidgets('textAlign reaches the field', (tester) async {
    await tester.pumpWidget(
      _app(const TextFieldFitChords(textAlign: TextAlign.center)),
    );
    expect(_field(tester).textAlign, TextAlign.center);
  });

  testWidgets('its own controller is disposed with it', (tester) async {
    await tester.pumpWidget(_app(const TextFieldFitChords()));
    final own = _field(tester).controller!;
    await tester.pumpWidget(_app(const SizedBox()));
    expect(_disposed(own), isTrue);
  });

  testWidgets('a controller taken away leaves its text, and comes back', (
    tester,
  ) async {
    final given = TextEditingController(text: 'C G');
    addTearDown(given.dispose);
    await tester.pumpWidget(_app(TextFieldFitChords(controller: given)));

    await tester.pumpWidget(_app(const TextFieldFitChords()));
    final own = _field(tester).controller!;
    expect(own, isNot(same(given)));
    expect(own.text, 'C G');

    await tester.pumpWidget(_app(TextFieldFitChords(controller: given)));
    expect(_field(tester).controller, same(given));
    expect(_disposed(own), isTrue);
    expect(_disposed(given), isFalse);
  });
}
