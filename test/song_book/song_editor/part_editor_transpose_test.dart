import 'package:flutter/material.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/song_book/song_editor/widgets/song_part_editor_template/song_part_editor_template.dart';

void main() {
  testWidgets('the key buttons move the chords a semitone up and down', (tester) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(cardTheme: const CardThemeData(color: Colors.white)),
      home: Scaffold(body: SizedBox(width: 700, height: 1100, child: SongPartEditorTemplate(
        isRefren: false,
        initText: 'Raz\nDwa',
        initChord: 'C a\nH x2',
        topBuilder: (context, state) => const ButtonsWidget(isRefren: false),
      ))),
    ));
    await tester.pumpAndSettle();

    String chords() => tester.widgetList<EditableText>(find.byType(EditableText)).last.controller.text;

    await tester.tap(find.byIcon(MdiIcons.chevronDoubleUp));
    await tester.pumpAndSettle();
    expect(chords(), 'Cis b\nC x2');

    await tester.tap(find.byIcon(MdiIcons.chevronDoubleDown));
    await tester.tap(find.byIcon(MdiIcons.chevronDoubleDown));
    await tester.pumpAndSettle();
    expect(chords(), 'H gis\nB x2');
  });
}
