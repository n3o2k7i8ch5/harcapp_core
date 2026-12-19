import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/chords/widgets/text_field_chords.dart';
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
  group('TextFieldChords', () {
    testWidgets('da się wpisać C+ i rozdzielić kolejny chwyt', (
      WidgetTester tester,
    ) async {
      final TextEditingController controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(_app(TextFieldChords(controller: controller)));
      await tester.tap(find.byType(TextField));
      await tester.pump();
      await tester.enterText(find.byType(TextField), 'C');
      await tester.enterText(find.byType(TextField), 'C+');
      expect(controller.text, 'C+');
      await tester.enterText(find.byType(TextField), 'C+G');
      expect(controller.text, 'C+ G');
    });
  });

  group('TextFieldFitChords', () {
    testWidgets('textAlign trafia do pola', (WidgetTester tester) async {
      await tester.pumpWidget(
        _app(const TextFieldFitChords(textAlign: TextAlign.center)),
      );
      expect(_field(tester).textAlign, TextAlign.center);
    });

    testWidgets('własny kontroler jest zwalniany z widżetem', (WidgetTester tester) async {
      await tester.pumpWidget(_app(const TextFieldFitChords()));
      final TextEditingController own = _field(tester).controller!;
      await tester.pumpWidget(_app(const SizedBox()));
      expect(_disposed(own), isTrue);
    });

    testWidgets('odebrany kontroler zostawia tekst i może wrócić', (
      WidgetTester tester,
    ) async {
      final TextEditingController given = TextEditingController(text: 'C G');
      addTearDown(given.dispose);
      await tester.pumpWidget(_app(TextFieldFitChords(controller: given)));

      await tester.pumpWidget(_app(const TextFieldFitChords()));
      final TextEditingController own = _field(tester).controller!;
      expect(own, isNot(same(given)));
      expect(own.text, 'C G');

      await tester.pumpWidget(_app(TextFieldFitChords(controller: given)));
      expect(_field(tester).controller, same(given));
      expect(_disposed(own), isTrue);
      expect(_disposed(given), isFalse);
    });
  });
}
