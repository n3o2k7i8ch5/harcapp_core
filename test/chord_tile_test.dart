import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/comm_widgets/chord.dart';
import 'package:harcapp_core/comm_widgets/chord_tile.dart';
import 'package:harcapp_core/comm_widgets/instrument_button.dart';
import 'package:harcapp_core/comm_widgets/instrument_type.dart';
import 'package:harcapp_core/song_book/providers.dart';
import 'package:harcapp_core/song_book/settings.dart';
import 'package:oktoast/oktoast.dart';
import 'package:provider/provider.dart';

Widget app(Widget child) => OKToast(
  child: MaterialApp(
    theme: ThemeData(
      cardTheme: const CardThemeData(color: Colors.white),
      hintColor: Colors.grey,
      textTheme: const TextTheme(bodySmall: TextStyle(color: Colors.black)),
    ),
    home: Scaffold(body: SingleChildScrollView(child: child)),
  ),
);

/// Only the instrument is read; the rest of the settings are never touched.
class _Settings extends SongBookSettTempl {
  @override
  InstrumentType chordsDrawType = InstrumentType.GUITAR;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('a chord tile plays on tap and on hold', (tester) async {
    final played = <String>[];
    await tester.pumpWidget(
      app(
        ChordTile(
          chord: GChord.chordDrawableMap['C']!.first,
          stringCount: 6,
          onPlay: (style) => played.add(style.name),
        ),
      ),
    );
    await tester.tap(find.byType(ChordTile));
    await tester.pump();
    await tester.longPress(find.byType(ChordTile));
    await tester.pump(const Duration(seconds: 1));
    expect(played, ['down', 'arpeggio']);
    // Let the hint toast run out.
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('the instrument button moves to the next instrument', (
    tester,
  ) async {
    final settings = _Settings();
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => ChordsDrawTypeProvider(settings),
        child: app(const InstrumentButton()),
      ),
    );
    expect(find.text('GITARA'), findsOneWidget);

    await tester.tap(find.byType(InstrumentButton));
    await tester.pump();
    expect(settings.chordsDrawType, InstrumentType.UKULELE);
    expect(find.text('UKULELE'), findsOneWidget);

    await tester.tap(find.byType(InstrumentButton));
    await tester.tap(find.byType(InstrumentButton));
    await tester.pump();
    expect(settings.chordsDrawType, InstrumentType.GUITAR);

    await tester.pump(const Duration(seconds: 10));
  });
}
