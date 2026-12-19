import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/chords/widgets/text_field_chords.dart';

void main() {
  testWidgets('C+ can be typed into the field', (tester) async {
    final controller = TextEditingController();
    await tester.pumpWidget(
      MaterialApp(
        home: Material(child: TextFieldChords(controller: controller)),
      ),
    );
    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'C');
    await tester.enterText(find.byType(TextField), 'C+');
    expect(controller.text, 'C+');
    await tester.enterText(find.byType(TextField), 'C+G');
    expect(controller.text, 'C+ G');
  });
}
