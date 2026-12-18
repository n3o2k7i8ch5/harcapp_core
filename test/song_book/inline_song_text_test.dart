import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

// MaterialApp i motyw — jak w song_widget_template_test.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/chords/model/instrument.dart';
import 'package:harcapp_core/comm_classes/color_pack.dart';
import 'package:harcapp_core/song_book/playback/autoplay_mode.dart';
import 'package:harcapp_core/song_book/published_songs/tooling/published_songs_yaml.dart';
import 'package:harcapp_core/song_book/providers.dart';
import 'package:harcapp_core/song_book/settings.dart';
import 'package:harcapp_core/song_book/song.dart';
import 'package:harcapp_core/song_book/song_book.dart';
import 'package:harcapp_core/song_book/song_user_state.dart';
import 'package:harcapp_core/song_book/widgets/song_widget_template.dart';
import 'package:harcapp_core/song_book/widgets/inline_song_layout.dart';
import 'package:harcapp_core/song_book/widgets/inline_song_text.dart';
import 'package:harcapp_core/song_book/widgets/chords_view_icon.dart';

class _Settings extends SongBookSettingsTemplate{
  @override bool alwaysOnScreen = false;
  @override bool scrollText = false;
  @override double autoscrollTextSpeed = 0.1;
  @override bool showChords = true;
  @override bool chordsTrailing = false;
  @override bool chordsDrawShow = false;
  @override InstrumentType chordsDrawType = InstrumentType.GUITAR;
  @override AutoplayMode autoplayMode = AutoplayMode.one;
  @override bool autoplayRandom = false;
}

class _Shift implements SongUserStateStore{
  final int shift;
  _Shift(this.shift);
  @override
  SongUserState of(String id) => SongUserState(chordShift: shift);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Czcionki projektu zamiast testowej (kwadraty): wszystkie z FontManifest
/// (Ubuntu, ikony MDI…), a tekst piosenki — Roboto (RobotoFlex z projektu;
/// na telefonie Roboto jest systemowe).
Future<void> _loadFonts() async {
  final List manifest = jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
  for(final Map family in manifest.cast<Map>()){
    final String name = family['family'] as String;
    // W apce czcionki rdzenia mają przedrostek pakietu (np. ikona „Aa”).
    for(final String alias in [name, if(!name.startsWith('packages/')) 'packages/harcapp_core/$name']){
      final FontLoader loader = FontLoader(alias);
      for(final Map font in (family['fonts'] as List).cast<Map>())
        loader.addFont(rootBundle.load(font['asset'] as String));
      await loader.load();
    }
  }
  await (FontLoader(TextSizeProvider.songFontFamily)..addFont(rootBundle.load('fonts/RobotoFlex.ttf'))).load();
}

Song _pastempomat(){
  final (id, map) = songFromYaml(File('songs/official/o!_pastempomat.yaml').readAsStringSync());
  return Song.fromMap(id, map);
}

void main(){

  setUpAll(_loadFonts);

  final _Settings settings = _Settings();
  // Ustawienia wspólne dla testów — każdy zaczyna od domyślnego widoku.
  setUp(() => settings.chordsView = ChordsView.inline);

  Widget app(Widget child) => HarcAppSongBook(
    Builder(builder: (context) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: const ColorPackSimple().themeData(context),
      home: Material(child: child),
    )),
    settings,
  );

  void phone(WidgetTester tester, {double height = 2000}){
    tester.view.physicalSize = Size(420, height);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  /// Chwyty nad tekstem: każdy chwyt zaczyna się tam, gdzie kawałek tekstu,
  /// na który wchodzi, i stoi nad nim; chwyty w linii nie nachodzą na siebie.
  void expectChordsOverSyllables(WidgetTester tester){
    final Iterable<Element> cells = find.descendant(of: find.byType(InlineSongText), matching: find.byType(SizedBox))
        .evaluate().where((e) => e.widget is SizedBox && (e.widget as SizedBox).child is Column);
    expect(cells, isNotEmpty);
    double? lastChordRight;
    double? lastTop;
    for(final Element cell in cells){
      final Column column = (cell.widget as SizedBox).child as Column;
      final Text chord = ((((column.children[0] as Transform).child as GestureDetector).child as SizedBox).child as Padding).child as Text;
      // Pauza: nutka na środku pod chwytem, potem tekst.
      final Widget below = column.children[1];
      final bool pause = below is Row;
      final Widget text = pause? below.children[0]: below;
      final Finder chordFinder = find.descendant(of: find.byWidget(cell.widget), matching: find.byWidget(chord));
      final Finder textFinder = find.descendant(of: find.byWidget(cell.widget), matching: find.byWidget(text));
      final Rect chordRect = tester.getRect(chordFinder);
      final Rect textRect = tester.getRect(textFinder);
      if(pause) expect(chordRect.center.dx, moreOrLessEquals(textRect.center.dx), reason: '„${chord.data}” nad nutką');
      else expect(chordRect.left - textRect.left, inInclusiveRange(0, 1), reason: '„${chord.data}” nad sylabą');
      expect(chordRect.bottom, lessThanOrEqualTo(textRect.top + InlineSongLayout.chordDrop*textRect.height), reason: '„${chord.data}” nad sylabą');
      if(chord.data!.isEmpty) continue;
      final RenderParagraph paragraph = tester.renderObject<RenderParagraph>(find.descendant(of: chordFinder, matching: find.byType(RichText)));
      final double chordWidth = paragraph.getMaxIntrinsicWidth(double.infinity);
      final double chordLeft = pause? chordRect.center.dx - chordWidth/2: chordRect.left;
      final double chordRight = chordLeft + chordWidth;
      if(lastTop == chordRect.top && lastChordRight != null)
        expect(chordLeft, greaterThan(lastChordRight), reason: '„${chord.data}” nachodzi na poprzedni');
      lastChordRight = chordRight;
      lastTop = chordRect.top;
    }
  }

  testWidgets('Pastempomat: chwyty nad sylabami, na których wchodzą', (tester) async {
    phone(tester);
    final Song song = _pastempomat();
    await tester.pumpWidget(app(SingleChildScrollView(child: InlineSongText(
      song.content,
      0,
      textStyle: TextSizeProvider.songTextStyle(16),
      numStyle: TextSizeProvider.songTextStyle(12),
      lighterColor: const Color(0xFF888888),
    ))));
    expectChordsOverSyllables(tester);

    // „[B]re[F]_js [a d]”: B nad „re”, F nad przedłużeniem, a i d nad pauzami.
    Rect rectOf(String text) => tester.getRect(find.text(text).first);
    expect(rectOf('re').right, lessThanOrEqualTo(rectOf('_js').left));
    expect(find.text('_js'), findsOneWidget);
    expect(find.byIcon(InlineSongLayout.pauseIcon), findsWidgets);
    expect(find.text('_st'), findsNWidgets(3), reason: 'refren trzy razy');
    // Przejście bez tekstu: same pauzy.
    expect(find.text('B'), findsWidgets);
  });

  testWidgets('transpozycja: nazwy nad tymi samymi sylabami', (tester) async {
    phone(tester);
    final Song song = _pastempomat();
    await tester.pumpWidget(app(SingleChildScrollView(child: InlineSongText(
      song.content,
      2,
      textStyle: TextSizeProvider.songTextStyle(16),
      numStyle: TextSizeProvider.songTextStyle(12),
      lighterColor: const Color(0xFF888888),
    ))));
    expectChordsOverSyllables(tester);
    // „Wpatrzony w [B]białe snopy światła [F]” → C i G.
    final InlineSongLayout layout = InlineSongLayout.of(song.content, 2, TextSizeProvider.songTextStyle(16), TextScaler.noScaling);
    expect([for(final placed in layout.rows.first.cells) placed.cell], [
      (chord: null, text: 'Wpatrzony w ', pause: false),
      (chord: 'C', text: 'białe snopy światła', pause: false),
      (chord: 'G', text: '', pause: true),
    ]);
    // Te same chwyty, co w kolumnie po transpozycji (`DisplayedSong.chords`).
    final String shifted = DisplayedSong(song, _Shift(2)).chords;
    expect(
      [for(final row in layout.rows) for(final placed in row.cells) if(placed.cell.chord case final chord?) ...chord.split(' ')],
      shifted.split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList(),
    );
  });

  testWidgets('w stronie piosenki: inline z chwytami nad tekstem, bez chwytów — sam tekst, format column bez zmian', (tester) async {
    phone(tester);
    final Song inline = _pastempomat();
    Future<void> pump(Song song) async {
      await tester.pumpWidget(app(SongWidgetTemplate(DisplayedSong(song), settings, scrollController: ScrollController())));
      await tester.pumpAndSettle();
    }

    settings.showChords = true;
    await pump(inline);
    expect(find.byType(InlineSongText), findsOneWidget);
    expectChordsOverSyllables(tester);

    settings.showChords = false;
    await pump(inline);
    expect(find.byType(InlineSongText), findsNothing);
    expect(find.text(inline.content.text), findsOneWidget);

    settings.showChords = true;
    final Song column = inline.inColumn;
    await pump(column);
    expect(find.byType(InlineSongText), findsNothing);
    expect(find.text(column.content.text), findsOneWidget);
    expect(find.text(column.content.chords), findsOneWidget);
  });

  Finder viewIcon(ChordsView view) => find.byWidgetPredicate((w) => w is ChordsViewIcon && w.view == view);

  testWidgets('przycisk „Widok akordów”: chwyty w kolumnie obok i z powrotem nad sylabami', (tester) async {
    phone(tester);
    settings.showChords = true;
    final Song inline = _pastempomat();
    await tester.pumpWidget(app(SongWidgetTemplate(DisplayedSong(inline), settings, scrollController: ScrollController())));
    await tester.pumpAndSettle();
    expect(find.byType(InlineSongText), findsOneWidget);

    await tester.tap(viewIcon(ChordsView.inline));
    await tester.pumpAndSettle();
    expect(settings.chordsView, ChordsView.column);
    expect(find.byType(InlineSongText), findsNothing);
    expect(find.text(inline.content.text), findsOneWidget);
    expect(find.text(inline.content.chords), findsOneWidget);

    await tester.tap(viewIcon(ChordsView.column));
    await tester.pumpAndSettle();
    expect(settings.chordsView, ChordsView.inline);
    expect(find.byType(InlineSongText), findsOneWidget);
  });

  testWidgets('przycisk „Widok akordów” tylko przy piosence w formacie inline', (tester) async {
    phone(tester);
    await tester.pumpWidget(app(SongWidgetTemplate(DisplayedSong(_pastempomat().inColumn), settings, scrollController: ScrollController())));
    await tester.pumpAndSettle();
    expect(find.byType(ChordsViewIcon), findsNothing);
  });

  testWidgets('przycisk „Widok akordów” schowany, gdy chwyty schowane', (tester) async {
    phone(tester);
    settings.showChords = false;
    await tester.pumpWidget(app(SongWidgetTemplate(DisplayedSong(_pastempomat()), settings, scrollController: ScrollController())));
    await tester.pumpAndSettle();
    expect(find.byType(ChordsViewIcon), findsNothing);
  });

  testWidgets('szybkie przełączanie widoku w trakcie przenikania — bez błędu', (tester) async {
    phone(tester);
    settings.showChords = true;
    await tester.pumpWidget(app(SongWidgetTemplate(DisplayedSong(_pastempomat()), settings, scrollController: ScrollController())));
    await tester.pumpAndSettle();
    for(int i = 0; i < 3; i++){
      await tester.tap(find.byType(ChordsViewIcon));
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.takeException(), isNull);
    }
    await tester.pumpAndSettle();
    expect(settings.chordsView, ChordsView.column);
    expect(find.byType(InlineSongText), findsNothing);
  });

  testWidgets('wąski ekran: czcionka zmniejszona, aż najszersza linia z chwytami się mieści', (tester) async {
    tester.view.physicalSize = const Size(260, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    settings.showChords = true;
    await tester.pumpWidget(app(SongWidgetTemplate(DisplayedSong(_pastempomat()), settings, scrollController: ScrollController())));
    await tester.pumpAndSettle();
    final double size = tester.state<SongWidgetTemplateState>(find.byType(SongWidgetTemplate)).textSizeProvider.value;
    expect(size, lessThan(TextSizeProvider.defFontSize));
    final Rect content = tester.getRect(find.byType(InlineSongText));
    for(final Element row in find.descendant(of: find.byType(InlineSongText), matching: find.byType(FittedBox)).evaluate()){
      final RenderBox box = row.renderObject as RenderBox;
      final RenderBox child = (box as RenderProxyBox).child!;
      expect(child.size.width, lessThanOrEqualTo(box.size.width + 0.5), reason: 'linia zmniejszona przez FittedBox');
    }
    expect(content.width, lessThanOrEqualTo(260));
  });

  test('szczypanie w górę nie dalej, niż mieści się linia z chwytami nad sylabami', (){
    final DisplayedSong song = DisplayedSong(_pastempomat());
    const double width = 300;
    final TextSizeProvider prov = TextSizeProvider(TextScaler.noScaling)
      ..tryInit(song, width, chordsVisible: true);
    final double fitted = prov.value;
    final TextSizeSession session = prov.startResize(song, chordsVisible: true)!;
    session.set(TextSizeProvider.maxFontSize);
    expect(prov.value, fitted, reason: 'dopasowany rozmiar to już najszersza linia z chwytami');
    final double inlineWidth = InlineSongLayout.of(song.content, 0, TextSizeProvider.songTextStyle(prov.value), TextScaler.noScaling).width;
    expect(inlineWidth, lessThanOrEqualTo(width));

    // W widoku z kolumną mierzy się tekst obok kolumny chwytów.
    final TextSizeProvider column = TextSizeProvider(TextScaler.noScaling)
      ..updateChordsView(song, ChordsView.column, chordsVisible: true)
      ..tryInit(song, width, chordsVisible: true);
    expect(column.value, TextSizeProvider.fitsSong(width, TextScaler.noScaling, song, TextSizeProvider.defFontSize, chordsVisible: true, chordsView: ChordsView.column)*TextSizeProvider.defFontSize);
  });

  test('zmiana widoku chwytów zostawia rozmiar wybrany ręcznie', (){
    final DisplayedSong song = DisplayedSong(_pastempomat());
    const double width = 600;
    final TextSizeProvider prov = TextSizeProvider(TextScaler.noScaling)
      ..tryInit(song, width, chordsVisible: true);
    prov.down();
    final double chosen = prov.value;

    prov
      ..updateChordsView(song, ChordsView.column, chordsVisible: true)
      ..tryInit(song, width, chordsVisible: true);
    expect(prov.value, lessThanOrEqualTo(chosen), reason: 'nie większy niż wybrany');
    prov
      ..updateChordsView(song, ChordsView.inline, chordsVisible: true)
      ..tryInit(song, width, chordsVisible: true);
    expect(prov.value, chosen);
  });

  // Zrzut ekranu Pastempomatu: INLINE_SCREENSHOT=ścieżka.png flutter test …
  final String? screenshot = Platform.environment['INLINE_SCREENSHOT'];
  testWidgets('zrzut: Pastempomat w formacie inline', (tester) async {
    tester.view.physicalSize = const Size(840, 3320);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    settings.showChords = true;
    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(key: key, child: app(SongWidgetTemplate(
      DisplayedSong(_pastempomat()),
      settings,
      scrollController: ScrollController(),
    ))));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      final RenderRepaintBoundary boundary = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final ui.Image image = await boundary.toImage(pixelRatio: 2);
      final ByteData? png = await image.toByteData(format: ui.ImageByteFormat.png);
      File(screenshot!)..createSync(recursive: true)..writeAsBytesSync(png!.buffer.asUint8List());
    });
  }, skip: screenshot == null);


  for(final bool inline in [true, false])
  testWidgets('szczypanie w układzie apki: linia między palcami zostaje na miejscu (${inline? 'inline': 'column'})', (tester) async {
    tester.view.physicalSize = const Size(400, 500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final Song song = inline? _pastempomat(): _pastempomat().inColumn;
    final GlobalKey<NestedScrollViewState> nested = GlobalKey();
    // Jak w śpiewniku apki: strony w zagnieżdżonym przewijaniu z paskiem.
    await tester.pumpWidget(app(NestedScrollView(
      key: nested,
      floatHeaderSlivers: true,
      headerSliverBuilder: (context, _) => [const SliverAppBar(floating: true, title: Text('Śpiewnik'))],
      body: PageView(children: [
        Builder(builder: (context) => SongWidgetTemplate(DisplayedSong(song), settings,
          scrollController: nested.currentState!.innerController, onPlusTap: (_, _){}, onMinusTap: (_, _){})),
      ]),
    )));
    await tester.pumpAndSettle();
    await tester.dragFrom(const Offset(200, 450), const Offset(0, -300));
    await tester.pumpAndSettle();

    const double fingersY = 250;
    final TextSizeProvider sizes = tester.state<SongWidgetTemplateState>(find.byType(SongWidgetTemplate)).textSizeProvider;
    final Finder lyrics = inline? find.byType(InlineSongText): find.text(song.content.text);
    // Miejsce w słowach na wysokości palców, w rozmiarach czcionki.
    double lineUnderFingers() => (fingersY - tester.getRect(lyrics).top)/sizes.value;
    final double line = lineUnderFingers();

    // Najpierw w dół (dopasowany rozmiar to zwykle największy, który się
    // mieści), ale nie tak, żeby cała piosenka zmieściła się bez przewijania.
    for(final double spread in [-30.0, 80.0]){
      final double before = sizes.value;
      final TestGesture a = await tester.startGesture(const Offset(150, fingersY), pointer: 1);
      final TestGesture b = await tester.startGesture(const Offset(250, fingersY), pointer: 2);
      for(int k = 1; k <= 10; k++){
        await a.moveTo(Offset(150 - spread*k/20, fingersY));
        await b.moveTo(Offset(250 + spread*k/20, fingersY));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await a.up();
      await b.up();
      await tester.pumpAndSettle();
      expect(sizes.value, spread > 0? greaterThan(before): lessThan(before));
      expect(lineUnderFingers(), moreOrLessEquals(line, epsilon: .05));
    }
  });
}
