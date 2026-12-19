import 'dart:async';
import 'dart:math';

import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:harcapp_core/comm_classes/app_text_style.dart';
import 'package:harcapp_core/comm_classes/color_pack.dart';
import 'package:harcapp_core/comm_classes/date_to_str.dart';
import 'package:harcapp_core/comm_widgets/app_button.dart';
import 'package:harcapp_core/comm_widgets/app_card.dart';
import 'package:harcapp_core/chords/model/chord.dart';
import 'package:harcapp_core/chords/widgets/chord_draw_bar.dart';
import 'package:harcapp_core/comm_widgets/person_card.dart';
import 'package:harcapp_core/comm_widgets/separated_column.dart';
import 'package:harcapp_core/comm_widgets/simple_button.dart';
import 'package:harcapp_core/logger.dart';
import 'package:harcapp_core/song_book/playback/playback_source.dart';
import 'package:harcapp_core/song_book/playback/widgets/song_playback_bar.dart';
import 'package:harcapp_core/song_book/song_scroll_to_visible_lines.dart';
import 'package:harcapp_core/values/dimen.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:native_device_orientation/native_device_orientation.dart';
import 'package:provider/provider.dart';

import '../providers.dart';
import '../settings.dart';
import '../displayed_song.dart';
import '../song_user_state.dart';
import '../song_rate_widgets.dart';
import 'song_text_pinch.dart';
import 'inline_song_text.dart';
import 'chords_view_icon.dart';
import 'text_size_bar.dart';
import 'bar_switcher.dart';
import 'key_bar.dart';

part 'song_widget_template/autoscroll.dart';
part 'song_widget_template/title_card.dart';
part 'song_widget_template/buttons.dart';
part 'song_widget_template/content.dart';

class SongController{

  List<void Function()> _listeners = [];

  void addListener(void Function() listener) => _listeners.add(listener);

  void removeListener(void Function() listener) => _listeners.remove(listener);

  void dispose() => _listeners.clear();

  void notifySong(){
    for(void Function() listener in _listeners)
      listener.call();
  }

}

class SongWidgetTemplate extends StatefulWidget{

  static IconData iconSendSong = MdiIcons.sendCircleOutline;
  static IconData iconShareSong = MdiIcons.shareVariant;

  /// Czytać zawsze z widżetu, nie trzymać w stanie — podgląd w edytorze
  /// podaje nową przy każdej przebudowie.
  final DisplayedSong song;
  final SongBookSettingsTemplate settings;
  final SongController? controller;
  final ScrollPhysics? physics;
  final bool cacheSizes;

  final ValueNotifier? pageNotifier;
  final int index;

  final double topScreenPadding;

  final void Function(ScrollNotification scrollInfo, double? textHeight, double? textTopOffset, bool tapScrolling)? onScroll;

  final void Function(double)? onTitleTap;
  final void Function(String)? onAuthorTap;
  final void Function(String)? onPerformerTap;
  final void Function(String)? onComposerTap;
  final void Function(String tag)? onTagTap;

  final bool showSongExplanationButton;
  final void Function()? onSongExplanationTap;

  /// Pasek z nagraniami i filmem pod kartą tytułową. Domyślnie go nie ma.
  final PlaybackBarMode playbackBar;
  /// Nagranie skończyło się w trybie „następna” — gospodarz ma przeskoczyć
  /// do kolejnej piosenki. Tylko on zna swój `PageController`.
  final void Function(bool random)? onPlaybackContinue;

  final void Function(BuildContext context, bool changedSize)? onMinusTap;
  final void Function(BuildContext context, bool changedSize)? onPlusTap;
  /// `−` i `+` wciśnięte naraz ([TextSizeBarSwitcher.onMinusAndPlus]).
  final void Function(BuildContext context)? onMinusAndPlusTap;
  /// Szczypanie (nad tekstem i chwytami) zmieniło rozmiar tekstu — raz, po
  /// skończonym geście.
  /// Szczypania nie ma bez [onMinusTap] i [onPlusTap] (rozmiar zablokowany)
  /// ani na komputerze ([SongTextPinch.supported]).
  final void Function(BuildContext context)? onTextSizeChanged;

  final void Function()? onAlbumsTap;

  final void Function(double position)? onRateTap;

  final void Function()? onDeleteTap;
  final void Function()? onDeleteLongPress;

  final void Function()? onReportTap;

  final void Function()? onEditTap;

  final void Function()? onSendSongTap;

  final void Function()? onShareTap;

  final void Function()? onCopyTap;

  final void Function(Chord chord)? onChordsTypeTap;
  final void Function(Chord chord)? onChordsTypeLongPress;

  /// Zmiana tonacji na pasku tonacji ([KeyBar]; otwiera go przycisk albo
  /// dotknięcie chwytów), gdy piosenka ma gdzie zapisać transpozycję
  /// ([DisplayedSong.canTranspose]). `false` — bez paska, chwyty nie reagują
  /// (podgląd).
  final bool transposeOnChordTap;
  /// Po zmianie tonacji — z nową transpozycją.
  final void Function(int chordShift)? onTransposed;

  final Widget Function(BuildContext, ScrollController)? header;
  final Widget Function(BuildContext, ScrollController)? titleCardFooter;
  final Widget Function(BuildContext, ScrollController)? contentFooter;
  final Widget Function(BuildContext, ScrollController)? footer;

  final ScrollController scrollController;
  final Color? accentColor;

  const SongWidgetTemplate(
      this.song,
      this.settings,
      { this.controller,
        this.physics,
        this.cacheSizes = true,
        this.pageNotifier,
        this.index = -1,

        this.topScreenPadding = 0,

        this.onScroll,

        this.onTitleTap,
        this.onAuthorTap,
        this.onPerformerTap,
        this.onComposerTap,
        this.onTagTap,

        this.showSongExplanationButton = false,
        this.onSongExplanationTap,

        this.playbackBar = PlaybackBarMode.hidden,
        this.onPlaybackContinue,

        this.onMinusTap,
        this.onPlusTap,
        this.onMinusAndPlusTap,
        this.onTextSizeChanged,

        this.onAlbumsTap,

        this.onRateTap,

        this.onDeleteTap,
        this.onDeleteLongPress,

        this.onReportTap,

        this.onEditTap,

        this.onSendSongTap,

        this.onShareTap,

        this.onCopyTap,

        this.onChordsTypeTap,
        this.onChordsTypeLongPress,

        this.transposeOnChordTap = true,
        this.onTransposed,

        this.header,
        this.titleCardFooter,
        this.contentFooter,
        this.footer,

        required this.scrollController,
        this.accentColor,

        Key? key
      }):super(key: key);

  @override
  State<StatefulWidget> createState() => SongWidgetTemplateState();

}

class SongWidgetTemplateState extends State<SongWidgetTemplate> with SingleTickerProviderStateMixin{

  DisplayedSong get song => widget.song;
  SongBookSettingsTemplate get settings => widget.settings;
  SongController get controller => widget.controller??_controller!;
  ScrollPhysics? get physics => widget.physics;
  bool get cacheSizes => widget.cacheSizes;

  ValueNotifier? get pageNotifier => widget.pageNotifier;
  int get index => widget.index;

  double get topScreenPadding => widget.topScreenPadding;

  void Function(ScrollNotification scrollInfo, double? textHeight, double? textTopOffset, bool tapScrolling)? get onScroll => widget.onScroll;

  void Function(double)? get onTitleTap => widget.onTitleTap;
  void Function(String)? get onAuthorTap => widget.onAuthorTap;
  void Function(String)? get onPerformerTap => widget.onPerformerTap;
  void Function(String)? get onComposerTap => widget.onComposerTap;
  void Function(String tag)? get onTagTap => widget.onTagTap;

  bool get showSongExplanationButton => widget.showSongExplanationButton;
  void Function()? get onSongExplanationTap => widget.onSongExplanationTap;

  PlaybackBarMode get playbackBar => widget.playbackBar;
  void Function(bool random)? get onPlaybackContinue => widget.onPlaybackContinue;

  void Function(BuildContext context, bool changedSize)? get onMinusTap => widget.onMinusTap;
  void Function(BuildContext context, bool changedSize)? get onPlusTap => widget.onPlusTap;
  void Function(BuildContext context)? get onMinusAndPlusTap => widget.onMinusAndPlusTap;
  void Function(BuildContext context)? get onTextSizeChanged => widget.onTextSizeChanged;

  void Function()? get onAlbumsTap => widget.onAlbumsTap;

  void Function(double position)? get onRateTap => widget.onRateTap;

  void Function()? get onDeleteTap => widget.onDeleteTap;
  void Function()? get onDeleteLongPress => widget.onDeleteLongPress;

  void Function()? get onReportTap => widget.onReportTap;

  void Function()? get onEditTap => widget.onEditTap;

  void Function()? get onSendSongTap => widget.onSendSongTap;

  void Function()? get onShareTap => widget.onShareTap;

  void Function()? get onCopyTap => widget.onCopyTap;

  void Function(Chord chord)? get onChordsTypeTap => widget.onChordsTypeTap;
  void Function(Chord chord)? get onChordsTypeLongPress => widget.onChordsTypeLongPress;

  /// Czy tonację można zmienić (pasek tonacji, dotknięcie chwytów).
  bool get _canChangeKey => widget.transposeOnChordTap && song.canTranspose && song.content.hasChords;

  Widget Function(BuildContext, ScrollController)? get header => widget.header;
  Widget Function(BuildContext, ScrollController)? get titleCardFooter => widget.titleCardFooter;
  Widget Function(BuildContext, ScrollController)? get contentFooter => widget.contentFooter;
  Widget Function(BuildContext, ScrollController)? get footer => widget.footer;

  ScrollController get scrollController => widget.scrollController;
  Color? get accentColor => widget.accentColor;

  bool get showChords => settings.showChords && song.content.hasChords;

  SongController? _controller;

  /// Tworzony przy pierwszym odczycie z drzewa (`ChangeNotifierProvider`).
  TextSizeProvider? _textSizeProvider;
  TextSizeProvider get textSizeProvider => _textSizeProvider!;
  late GlobalKey scrollviewKey;
  late GlobalKey contentCardsKey;
  /// Słowa piosenki (bez chwytów i numerów linii) w obecnym widoku. Każda
  /// zmiana widoku dostaje nowy klucz: znikający widok przez chwilę zostaje
  /// na ekranie (przenikanie) ze swoim, także przy szybkim przełączaniu tam
  /// i z powrotem.
  GlobalKey _lyricsKey = GlobalKey();
  /// Czy [_lyricsKey] jest na słowach z chwytami nad sylabami.
  bool? _lyricsInline;

  /// [_lyricsKey] dla widoku z chwytami nad sylabami ([inline]) albo bez.
  GlobalKey _lyricsKeyFor(bool inline){
    if(_lyricsInline != inline){
      if(_lyricsInline != null) _lyricsKey = GlobalKey();
      _lyricsInline = inline;
    }
    return _lyricsKey;
  }

  late bool tapScrolling;

  /// Lewy górny róg słów na ekranie — od niego liczone jest szczypanie;
  /// `null` przed ułożeniem treści.
  Offset? get _lyricsOrigin{
    final RenderObject? box = _lyricsKey.currentContext?.findRenderObject();
    return box is RenderBox && box.hasSize? box.localToGlobal(Offset.zero): null;
  }

  /// Pozycja przewijania słów tej strony (w apce kontroler bywa wspólny dla
  /// kilku stron); `null` przed ułożeniem treści.
  ScrollPosition? get _lyricsScrollPosition => switch(_lyricsKey.currentContext){
    final BuildContext context => Scrollable.maybeOf(context)?.position,
    null => null,
  };

  /// Nowa treść piosenki: rozmiar tekstu od nowa — dla obecnej szerokości od
  /// razu (pasek rozmiaru pokazuje go już w tej klatce), dla innych przy ich
  /// ułożeniu.
  void _recalculateTextSize(){
    final TextSizeProvider? sizes = _textSizeProvider;
    if(sizes == null) return;
    final bool laidOut = sizes.currentValue != null;
    sizes.forgetSizes();
    if(laidOut) sizes.tryInit(song, sizes.maxWidth, chordsVisible: settings.showChords);
  }

  /// Nowa tonacja z paska: zapis, rozmiar tekstu od nowa (inne chwyty bywają
  /// szersze), przerysowanie chwytów i powiadomienie gospodarza.
  void _transposeTo(BuildContext context, int chordShift){
    final int current = song.state.chordShift;
    if(normalizedChordShift(chordShift) == normalizedChordShift(current)) return;
    song.transposeBy(chordShift - current);
    textSizeProvider.recalculate(
      song,
      chordsVisible: ShowChordsProvider.of(context).showChords,
      textScaler: MediaQuery.textScalerOf(context),
    );
    ChordShiftProvider.of(context).notify();
    widget.onTransposed?.call(chordShift);
  }

  /// Pasek tonacji otwarty (w miejscu przycisków). Tu, nie w przyciskach —
  /// otwiera go też dotknięcie chwytów w treści. Chowa się sam jak pasek
  /// rozmiaru; schowany wraca do miejsca czytania ([_keyBarReveal]).
  late final AutoHideBarController _keyBar = AutoHideBarController(vsync: this)..addListener(_onKeyBarChanged);
  bool _keyBarVisible = false;

  /// Przyciski są w drzewie i ułożone także po przewinięciu daleko w dół
  /// (`cacheExtent` widoku) — od nich liczone jest przewijanie do paska.
  final GlobalKey<_ButtonsWidgetState> _buttonsKey = GlobalKey<_ButtonsWidgetState>();

  /// Miejsce czytania sprzed przewinięcia do paska tonacji i przesunięcie,
  /// do którego przewinięto; `null` — bez przewijania.
  ({double from, double to})? _keyBarReveal;

  /// Trwa przewijanie do paska — kolejne dotknięcie nie zmienia miejsca
  /// czytania na pośrednie.
  bool _keyBarRevealing = false;

  static const Duration _keyBarScrollDuration = Duration(milliseconds: 400);

  ScrollPosition? get _buttonsScrollPosition => switch(_buttonsKey.currentContext){
    final BuildContext context => Scrollable.maybeOf(context)?.position,
    null => null,
  };

  /// Dotknięcie chwytów: pasek tonacji (także spod paska rozmiaru), a gdy
  /// przyciski są nad ekranem — przewinięcie do nich (zamknięcie paska wraca
  /// do miejsca czytania).
  void _openKeyBar(){
    _keyBar.open();
    _buttonsKey.currentState?._closeSizeBar();
    if(_keyBarRevealing) return;

    final RenderObject? box = _buttonsKey.currentContext?.findRenderObject();
    final ScrollPosition? position = _buttonsScrollPosition;
    if(box == null || position == null) return;
    // Przesunięcie, przy którym przyciski są tuż pod przyklejonymi paskami.
    final double revealed = max(
      RenderAbstractViewport.of(box).getOffsetToReveal(box, 0).offset,
      position.minScrollExtent,
    );
    // Przyciski na ekranie — miejsce czytania z poprzedniego otwarcia zostaje.
    if(position.pixels <= revealed + 1) return;
    _keyBarReveal = (from: position.pixels, to: revealed);
    _keyBarRevealing = true;
    position.animateTo(revealed, duration: _keyBarScrollDuration, curve: Curves.easeInOutCubic)
        .whenComplete(() => _keyBarRevealing = false);
  }

  /// Schowany pasek tonacji (`×`, koniec odliczania): jeśli otwarcie
  /// przewinęło do przycisków i nikt potem nie przewijał — powrót do miejsca
  /// czytania.
  void _onKeyBarChanged(){
    final bool hidden = _keyBarVisible && !_keyBar.visible;
    _keyBarVisible = _keyBar.visible;
    if(!hidden) return;
    final ({double from, double to})? reveal = _keyBarReveal;
    _keyBarReveal = null;
    final ScrollPosition? position = _buttonsScrollPosition;
    if(reveal == null || position == null) return;
    if((position.pixels - reveal.to).abs() > 1) return;
    position.animateTo(
      min(reveal.from, position.maxScrollExtent),
      duration: _keyBarScrollDuration,
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  void initState() {
    if(widget.controller == null) _controller = SongController();
    controller.addListener(_notify);
    scrollviewKey = GlobalKey();
    contentCardsKey = GlobalKey();
    tapScrolling = false;
    super.initState();
  }

  @override
  void didUpdateWidget(covariant SongWidgetTemplate oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Nowa wersja piosenki (edycja, synchronizacja).
    if(!identical(oldWidget.song.content, widget.song.content)) _recalculateTextSize();
    // Inna piosenka — bez paska tonacji poprzedniej.
    if(oldWidget.song.id != widget.song.id){
      _keyBarReveal = null;
      _keyBar.close();
    }
  }

  @override
  void dispose() {
    _keyBar.dispose();
    controller.removeListener(_notify);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {

    TextScaler textScaler = MediaQuery.textScalerOf(context);

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context){
          return _textSizeProvider = TextSizeProvider(textScaler, cacheSizes: cacheSizes);
        }),
        ChangeNotifierProvider(create: (context) => ChordShiftProvider()),
      ],
      // Szczypanie nad tekstem i chwytami ([SongTextPinchArea] w
      // [_ContentWidget]) zmienia rozmiar tekstu, gdy da się go zmieniać (są `−`/`+`).
      builder: (context, child) => SongTextPinch(
        enabled: onMinusTap != null || onPlusTap != null,
        song: song,
        chordsVisible: showChords,
        textLeft: () => _lyricsOrigin?.dx,
        textTop: () => _lyricsOrigin?.dy,
        scrollPosition: () => _lyricsScrollPosition,
        onSizeChanged: () => onTextSizeChanged?.call(this.context),
        builder: (context, pinching) => NotificationListener<ScrollNotification>(
        child: CustomScrollView(
          key: scrollviewKey,
          shrinkWrap: true,
          physics: physics??BouncingScrollPhysics(),
          cacheExtent: 999999999999999,
          slivers: [

            SliverList(
              delegate: SliverChildListDelegate([

                if(song.header.isOwn)
                  Padding(
                    padding: const EdgeInsets.all(Dimen.defMarg),
                    child: Text(
                      'Tylko Ty widzisz tę piosenkę',
                      style: AppTextStyle(
                          color: accentColor??accent_(context),
                          fontWeight: weightHalfBold
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),

                if(header!=null) header!.call(context, scrollController),

                _TitleCard(
                  song: song,
                  index: index,
                  onTitleTap: (){
                    final textTop = contentWidgetTopPos(contentCardsKey);
                    onTitleTap?.call(textTop);
                  },
                  onAuthorTap: onAuthorTap,
                  onPerformerTap: onPerformerTap,
                  onComposerTap: onComposerTap,
                  onTagTap: onTagTap,
                  pageNotifier: pageNotifier,
                ),

                if(titleCardFooter!=null) titleCardFooter!.call(context, scrollController),

              ]),
            ),

            // Pasek odtwarzania tylko, gdy piosenka ma czym grać — pusty
            // sliver i tak nic by nie pokazał, a zajmowałby miejsce w drzewie.
            if(playbackBar.isShown && playbackSourcesOf(song.header).isNotEmpty)
              SongPlaybackBar(
                song.header,
                settings: settings,
                mode: playbackBar,
                onContinue: onPlaybackContinue,
              ),

            Consumer3<ShowChordsProvider, ChordsDrawShowProvider, ChordsDrawTypeProvider>(
              builder: (context, prov1, chordsDrawShowProv, prov3, child) => settings.isDrawChordsBarVisible&&song.content.hasChords?SliverPersistentHeader(
                delegate: _SliverPersistentHeaderDelegate(
                    child: Consumer<ChordShiftProvider>(
                      builder: (context, prov, child) => ChordDrawBar(
                        song.chords,
                        onTap: onChordsTypeTap,
                        onLongPress: onChordsTypeLongPress,
                        elevation: 0,
                        instrumentType: prov3.chordsDrawType,
                      ),
                    ),
                    height: ChordDrawBar.barHeight(prov3.chordsDrawType)
                ),
                // Bez `floating`: taki sliver liczy `paintOrigin` jako
                // `min(overlap, 0)`, czyli ignoruje przyklejone paski nad sobą
                // i maluje po nich. Przy stałej wysokości (minExtent ==
                // maxExtent) `floating` i tak niczego nie wnosiło.
                pinned: true,
              ):SliverList(delegate: SliverChildListDelegate([])),
            ),

            SliverList(
              delegate: SliverChildListDelegate([

                _ButtonsWidget(this, contentCardsKey, pinching: pinching, key: _buttonsKey),

                _ContentWidget(this, scrollController, contentCardsKey, scrollviewKey, key: contentCardsKey),

                if(song.content.releaseDate != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2*Dimen.defMarg, bottom: 2*Dimen.defMarg, right: Dimen.defMarg),
                    child: Row(
                      children: [
                        Expanded(child: Container()),
                        Icon(MdiIcons.draw, color: hintEnab_(context), size: Dimen.textSizeNormal + 2),
                        SizedBox(width: 6.0),
                        Text(
                            dateToString(song.content.releaseDate!, showMonth: song.content.showRelDateMonth, showDay: song.content.showRelDateMonth && song.content.showRelDateDay, yearAbbr: 'A.D.'),
                            style: AppTextStyle(color: hintEnab_(context), fontWeight: weightHalfBold)
                        ),
                      ],
                    ),
                  ),

                if(contentFooter!=null) contentFooter!.call(context, scrollController),

                if(song.content.contribRefs.isNotEmpty)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(width: Dimen.defMarg),
                      Icon(MdiIcons.accountEdit, size: Dimen.textSizeNormal + 2, color: hintEnab_(context)),
                      const SizedBox(width: Dimen.defMarg),
                      Expanded(child: Text(song.content.contribRefs.length <=1 ? 'Osoba dodająca' : 'Osoby dodające', style: AppTextStyle(fontSize: Dimen.textSizeNormal, color: hintEnab_(context))))
                    ],
                  ),

                if(song.content.contribRefs.isNotEmpty)
                  Padding(
                      padding: const EdgeInsets.only(top: Dimen.defMarg, bottom: Dimen.defMarg, left: 2*Dimen.defMarg + Dimen.textSizeNormal + 2),
                      child: SeparatedColumn(
                        separator: SizedBox(height: Dimen.defMarg),
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: song.content.contribRefs.map((contribRefs) {
                          final person = contribRefs.resolve();
                          if(person == null) return const SizedBox.shrink();
                          return PersonCard(person);
                        }).toList(),
                      )
                  ),

                if(footer!=null) footer!.call(context, scrollController),

              ]),
            ),

          ],
        ),
        onNotification: (ScrollNotification scrollInfo) {

          if(onScroll == null) return true;

          if(contentCardsKey.currentContext == null){
            onScroll?.call(scrollInfo, null, null, tapScrolling);
            return true;
          }

          // The constant distance between the text widget's top and the scrollview's top.
          final double _textTopOffset = textWidgetTopOffset(contentCardsKey, scrollviewKey, scrollInfo.metrics.pixels);

          final double _textHeight = textWidgetHeight(contentCardsKey);

          onScroll?.call(scrollInfo, _textHeight, _textTopOffset, tapScrolling);
          return true;
        },
        ),
      ),
    );

  }

  static double screenTopPadding(BuildContext context) {
    BuildContext rootContext = Navigator.of(context, rootNavigator: true).context;
    return MediaQuery.of(rootContext).padding.top;
  }

  static double screenBottomPadding(BuildContext context) {
    BuildContext rootContext = Navigator.of(context, rootNavigator: true).context;
    return MediaQuery.of(rootContext).padding.bottom;
  }

  static double outerScrollOffset(GlobalKey scrollviewKey, BuildContext context) => kToolbarHeight - (scrollViewTop(scrollviewKey) - screenTopPadding(context));

  static double scrollViewHeight(GlobalKey scrollviewKey){
    final RenderBox renderBoxScrollview = scrollviewKey.currentContext!.findRenderObject() as RenderBox;
    return renderBoxScrollview.size.height;
  }

  static double scrollViewTop(GlobalKey scrollviewKey){
    final RenderBox renderBoxScrollview = scrollviewKey.currentContext!.findRenderObject() as RenderBox;
    return renderBoxScrollview.localToGlobal(Offset.zero).dy;
  }

  static double contentWidgetHeight(GlobalKey contentCardsKey){
    final RenderBox renderBoxText = contentCardsKey.currentContext!.findRenderObject() as RenderBox;
    return renderBoxText.size.height;
  }

  static double contentWidgetTopPos(GlobalKey contentCardsKey){
    final RenderBox renderBoxText = contentCardsKey.currentContext!.findRenderObject() as RenderBox;
    return renderBoxText.localToGlobal(Offset.zero).dy;
  }

  static double contentWidgetTopOffset(GlobalKey contentCardsKey, GlobalKey scrollviewKey, double innerScrollOffset) =>
      contentWidgetTopPos(contentCardsKey) - scrollViewTop(scrollviewKey) + innerScrollOffset;

  static double textWidgetHeight(GlobalKey contentCardsKey) =>
      contentWidgetHeight(contentCardsKey) - 2*_ContentWidget.vertMargVal - 2*_ContentWidget.vertPaddVal;

  static double textWidgetTopPos(GlobalKey contentCardsKey) =>
      contentWidgetTopPos(contentCardsKey) + _ContentWidget.vertMargVal + _ContentWidget.vertPaddVal;

  static double textWidgetTopOffset(GlobalKey contentCardsKey, GlobalKey scrollviewKey, double innerScrollOffset){
    // The constant distance between the text widget's top and the scrollview's top.
    return textWidgetTopPos(contentCardsKey) - scrollViewTop(scrollviewKey) + innerScrollOffset;
  }

  void _notify(){
    textSizeProvider.reinit(
        song,
        chordsVisible: ShowChordsProvider.of(context).showChords
    );
  }

}

class _SliverPersistentHeaderDelegate extends SliverPersistentHeaderDelegate{

  final Widget? child;
  final height;

  const _SliverPersistentHeaderDelegate({this.child, this.height});

  @override
  double get maxExtent => height;// + Dimen.defMarg.toInt();

  @override
  double get minExtent => height;// + Dimen.defMarg.toInt();

  @override
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate oldDelegate) => true;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {

    bool overlaps = shrinkOffset!=0 || overlapsContent;

    return Material(
      animationDuration: Duration.zero,
      color: overlaps?background_(context):Colors.transparent,
      child: child,
      elevation: overlaps?AppCard.bigElevation:0,
    );
  }

}
