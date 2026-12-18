import 'dart:async';
import 'dart:math';

import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:harcapp_core/comm_classes/app_text_style.dart';
import 'package:harcapp_core/comm_classes/color_pack.dart';
import 'package:harcapp_core/comm_classes/date_to_str.dart';
import 'package:harcapp_core/comm_widgets/app_button.dart';
import 'package:harcapp_core/comm_widgets/app_card.dart';
import 'package:harcapp_core/chords/model/chord.dart';
import 'package:harcapp_core/chords/widgets/chord_draw_bar.dart';
import 'package:harcapp_core/comm_widgets/person_card.dart';
import 'package:harcapp_core/comm_widgets/pinch_detector.dart';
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
import '../song_rate_widgets.dart';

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

class SongAutoScrollController extends StatelessWidget{

  final SongBookSettingsTemplate settings;
  final FutureOr<void> Function(BuildContext context)? beforeAutoscrollStart;
  final FutureOr<void> Function(BuildContext context)? onAutoscrollStart;
  final FutureOr<void> Function(BuildContext context)? onAutoscrollEnd;
  final Widget Function(BuildContext context) builder;

  const SongAutoScrollController(this.settings, {required this.builder, this.beforeAutoscrollStart, this.onAutoscrollStart, this.onAutoscrollEnd});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (context) => AutoscrollProvider(
        settings,
        beforeAutoscrollStart: () => beforeAutoscrollStart?.call(context),
        onAutoscrollStart: () => onAutoscrollStart?.call(context),
        onAutoscrollEnd: () => onAutoscrollEnd?.call(context)
    ),
    builder: (context, child) => builder.call(context),
  );

}

class SongWidgetTemplate extends StatefulWidget{

  /// Czy rozmiar tekstu zmienia się szczypaniem. Na komputerze (także
  /// w przeglądarce) nie — tam przycisk „Aa”.
  static bool get supportsPinchToZoom => !const {TargetPlatform.macOS, TargetPlatform.windows, TargetPlatform.linux}.contains(defaultTargetPlatform);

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
  /// Szczypanie zmieniło rozmiar tekstu — raz, po skończonym geście.
  /// Szczypania nie ma bez [onMinusTap] i [onPlusTap] (rozmiar zablokowany)
  /// ani na komputerze ([supportsPinchToZoom]).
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

  final void Function(TextSizeProvider provider)? onChordsTap;
  final void Function(TextSizeProvider provider)? onChordsLongPress;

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

        this.onChordsTap,
        this.onChordsLongPress,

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

class SongWidgetTemplateState extends State<SongWidgetTemplate>{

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

  void Function(TextSizeProvider provider)? get onChordsTap => widget.onChordsTap;
  void Function(TextSizeProvider provider)? get onChordsLongPress => widget.onChordsLongPress;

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
  /// Słowa piosenki (bez chwytów i numerów linii).
  late GlobalKey _lyricsKey;

  late bool tapScrolling;

  /// Szczypanie: na telefonie, gdy rozmiar da się zmieniać (są `−`/`+`).
  bool get _pinchEnabled => SongWidgetTemplate.supportsPinchToZoom && (onMinusTap != null || onPlusTap != null);

  /// Szczypanie w toku; `null` — nie szczypie.
  _PinchResizeSession? _pinch;

  /// Lewy brzeg słów na ekranie; `null` przed ułożeniem treści.
  double? get _lyricsLeft{
    final RenderObject? box = _lyricsKey.currentContext?.findRenderObject();
    return box is RenderBox && box.hasSize? box.localToGlobal(Offset.zero).dx: null;
  }

  /// Przed policzeniem rozmiaru i ułożeniem treści szczypanie nic nie robi.
  void _onPinchStart(){
    final TextSizeSession? resize = _textSizeProvider?.startResize(song, chordsVisible: showChords, textScaler: MediaQuery.textScalerOf(context));
    final double? textLeft = _lyricsLeft;
    if(resize == null || textLeft == null) return;
    setState(() => _pinch = _PinchResizeSession(resize, textLeft: textLeft));
  }

  void _onPinchUpdate(PinchUpdateDetails details) => _pinch?.update(details);

  void _onPinchEnd(){
    final _PinchResizeSession? pinch = _pinch;
    if(pinch == null) return;
    setState(() => _pinch = null);
    if(pinch.changedSize) onTextSizeChanged?.call(context);
  }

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

  @override
  void initState() {
    if(widget.controller == null) _controller = SongController();
    controller.addListener(_notify);
    scrollviewKey = GlobalKey();
    contentCardsKey = GlobalKey();
    _lyricsKey = GlobalKey();
    tapScrolling = false;
    super.initState();
  }

  @override
  void didUpdateWidget(covariant SongWidgetTemplate oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Nowa wersja piosenki (edycja, synchronizacja). Szczypanie w toku
    // mierzyło starą treść — przestaje działać.
    if(!identical(oldWidget.song.content, widget.song.content)){
      _recalculateTextSize();
      _pinch = null;
    }
    // Wyłączone w trakcie — rozpoznawacz znika bez końca gestu.
    if(!_pinchEnabled) _pinch = null;
  }

  @override
  void dispose() {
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
      // Szczypanie zmienia rozmiar tekstu; przy nim nic się nie przewija
      // pod palcami.
      builder: (context, child) => PinchDetector(
        enabled: _pinchEnabled,
        onStart: _onPinchStart,
        onUpdate: _onPinchUpdate,
        onEnd: _onPinchEnd,
        child: NotificationListener<ScrollNotification>(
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

                _ButtonsWidget(this, contentCardsKey, pinching: _pinch != null),

                _ContentWidget(this, scrollController, contentCardsKey, scrollviewKey, lyricsKey: _lyricsKey, key: contentCardsKey),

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

  static void _startAutoscroll(
      BuildContext context,
      DisplayedSong song,
      ScrollController scrollController,
      { bool restart = false,
        GlobalKey? scrollviewKey,
        GlobalKey? contentCardsKey,
      })async{

    assert(restart || (contentCardsKey != null && scrollviewKey != null));

    AutoscrollProvider autoscrollProvider = AutoscrollProvider.of(context);

    await autoscrollProvider.beforeAutoscrollStart?.call();

    late DeviceOrientation orientation;
    switch(await NativeDeviceOrientationCommunicator().orientation(useSensor: false)){
      case NativeDeviceOrientation.landscapeLeft: orientation = DeviceOrientation.landscapeLeft; break;
      case NativeDeviceOrientation.landscapeRight: orientation = DeviceOrientation.landscapeRight; break;
      case NativeDeviceOrientation.portraitDown: orientation = DeviceOrientation.portraitDown; break;
      case NativeDeviceOrientation.portraitUp: orientation = DeviceOrientation.portraitUp; break;
      case NativeDeviceOrientation.unknown: orientation = DeviceOrientation.portraitUp; break;
    }

    await SystemChrome.setPreferredOrientations([orientation]);

    double floatingButtonScrollHeight = Dimen.floatingButtonMarg + Dimen.floatingButtonSize;
    if(contentCardsKey != null && scrollviewKey != null){
      autoscrollProvider.scrollviewHeight = scrollViewHeight(scrollviewKey);

      final double _contentHeight = contentWidgetHeight(contentCardsKey);
      final double _textWidgetTopOffset = textWidgetTopOffset(contentCardsKey, scrollviewKey, scrollController.offset);
      final double _textWidgetHeight = textWidgetHeight(contentCardsKey);
      autoscrollProvider.scrollExtent = contentWidgetTopOffset(contentCardsKey, scrollviewKey, scrollController.offset) + _contentHeight - autoscrollProvider.scrollviewHeight! + floatingButtonScrollHeight;
      autoscrollProvider.textWidgetTopOffset = _textWidgetTopOffset;
      autoscrollProvider.textWidgetHeight = _textWidgetHeight;
    }

    SongBookSettingsTemplate settings = AutoscrollProvider.of(context).settings;

    double bottomVisibleLineIdx = songScrollToVisibleBottomLineIdx(
      context,
      song.content.lineCount,
      autoscrollProvider.textWidgetHeight! + floatingButtonScrollHeight,
      autoscrollProvider.textWidgetTopOffset!,
      scrollController,
    );

    double linesLeftCount = song.content.lineCount - bottomVisibleLineIdx - 1;

    double millisecondsLeft = 1000*linesLeftCount/settings.autoscrollTextSpeed;

    if(millisecondsLeft.round() <= 0) return;

    if(restart)
      autoscrollProvider.restart = true;
    else
      autoscrollProvider.isScrolling = true;

    Function() debugListener = () =>
        logger.d(
            'Autoscrolling: '
                '${scrollController.offset.toStringAsFixed(1)} / '
                '${autoscrollProvider.scrollExtent!.toStringAsFixed(1)}'
        );

    scrollController.addListener(debugListener);

    logger.d('Autoscrolling started for ${millisecondsLeft.round()} milliseconds (autoscrollTextSpeed: ${settings.autoscrollTextSpeed}, bottomVisibleLineIdx: ${bottomVisibleLineIdx}).');
    await scrollController.animateTo(
      // Don't use `scrollController.position.maxScrollExtent` - it changes it's value during scrolling.
        autoscrollProvider.scrollExtent!,
        duration: Duration(milliseconds: millisecondsLeft.round()),
        curve: Curves.linear
    );

    scrollController.removeListener(debugListener);

    autoscrollProvider.isScrolling = false;
    await SystemChrome.setPreferredOrientations(DeviceOrientation.values);
  }

  void _notify(){
    textSizeProvider.reinit(
        song,
        chordsVisible: ShowChordsProvider.of(context).showChords
    );
  }

}

class _TitleCard extends StatelessWidget{

  final DisplayedSong song;
  final int index;
  final void Function()? onTitleTap;
  final void Function(String)? onAuthorTap;
  final void Function(String)? onComposerTap;
  final void Function(String)? onPerformerTap;
  final void Function(String)? onTagTap;

  final ValueNotifier? pageNotifier;

  const _TitleCard({
    required this.song,
    required this.index,
    required this.onTitleTap,
    required this.onAuthorTap,
    required this.onComposerTap,
    required this.onPerformerTap,
    required this.onTagTap,

    required this.pageNotifier,
  });

  @override
  Widget build(BuildContext context) {

    Widget widgetTitle = SimpleButton(
      radius: AppCard.bigRadius,
      child: AutoSizeText(
        song.header.title,
        style: AppTextStyle(fontSize: 24.0, color: textEnab_(context), fontWeight: weightBold),
        maxLines: 1,
        textAlign: TextAlign.center,
      ),
      padding: const EdgeInsets.all(Dimen.iconMarg),
      margin: EdgeInsets.zero,
      onTap: onTitleTap,
    );

    // Pochodzenie pod tytułem, każde osobną linią: „Z bajki: Shrek”.
    Widget widgetOrigins = Padding(
      padding: const EdgeInsets.only(bottom: Dimen.defMarg),
      child: Column(
        children: [
          for(final origin in song.content.origins)
            Text.rich(
              TextSpan(children: [
                TextSpan(
                  text: '${origin.type.label}: ',
                  style: AppTextStyle(fontSize: Dimen.textSizeNormal, color: hintEnab_(context)),
                ),
                TextSpan(
                  text: origin.value,
                  style: AppTextStyle(fontSize: Dimen.textSizeNormal, color: textEnab_(context), fontWeight: weightHalfBold),
                ),
              ]),
              textAlign: TextAlign.center,
            ),
        ],
      ),
    );

    Widget widgetAuthor = Row(
        mainAxisSize: MainAxisSize.min,
        children:[

          SizedBox(width: Dimen.defMarg, height: Dimen.textSizeSmall + 3*Dimen.defMarg),

          Text(
            'Autor sł.: ',
            style: AppTextStyle(
              fontSize: Dimen.textSizeSmall,
              color: hintEnab_(context),
            ),
            textAlign: TextAlign.left,
          ),
          if(song.content.authors.isNotEmpty)
            Expanded(
              child: SingleChildScrollView(
                  physics: BouncingScrollPhysics(),
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: song.content.authors.map((author) => _ContribPersonWidget(
                      author,
                      onTap: () => onAuthorTap?.call(author),
                    )).toList(),
                  )
              ),
            )
        ]
    );

    Widget widgetComposer = Row(
        mainAxisSize: MainAxisSize.min,
        children:[

          SizedBox(width: Dimen.defMarg, height: Dimen.textSizeSmall + 3*Dimen.defMarg),

          Text(
            'Kompoz.: ',
            style: AppTextStyle(
              fontSize: Dimen.textSizeSmall,
              color: hintEnab_(context),
            ),
            textAlign: TextAlign.left,
          ),

          if(song.content.composers.isNotEmpty)
            Expanded(
              child: SingleChildScrollView(
                  physics: BouncingScrollPhysics(),
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: song.content.composers.map((composer) => _ContribPersonWidget(
                      composer,
                      onTap: () => onComposerTap?.call(composer),
                    )).toList(),
                  )
              ),
            )
        ]
    );

    Widget widgetPerformer = Row(
        mainAxisSize: MainAxisSize.min,
        children:[

          SizedBox(width: Dimen.defMarg, height: Dimen.textSizeSmall + 3*Dimen.defMarg),

          Text(
            'Wykona.: ',
            style: AppTextStyle(
              fontSize: Dimen.textSizeSmall,
              color: hintEnab_(context),
            ),
            textAlign: TextAlign.left,
          ),

          if(song.header.performers.isNotEmpty)
            Expanded(
              child: SingleChildScrollView(
                  physics: BouncingScrollPhysics(),
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: song.header.performers.map((performer) => _ContribPersonWidget(
                      performer,
                      onTap: () => onPerformerTap?.call(performer),
                    )).toList(),
                  )
              ),
            )
        ]
    );

    Widget widgetTags = Container(
        height: Dimen.textSizeSmall + 3*Dimen.defMarg,
        child: ListView.builder(
          physics: BouncingScrollPhysics(),
          scrollDirection: Axis.horizontal,
          shrinkWrap: true,
          itemCount: song.header.tags.length,
          itemBuilder: (BuildContext context, int index) => SimpleButton(
            padding: const EdgeInsets.all(Dimen.defMarg),
            radius: AppCard.bigRadius,
            child: Text(
              song.header.tags[index],
              style: AppTextStyle(fontSize: Dimen.textSizeSmall, color: textEnab_(context), fontWeight: weightHalfBold),
            ),
            onTap: () => onTagTap?.call(song.header.tags[index]),
          ),
        )
    );

    Widget appCard = AppCard(
        padding: EdgeInsets.zero,
        margin: const EdgeInsets.all(Dimen.defMarg),
        elevation: AppCard.bigElevation,
        radius: AppCard.bigRadius,
        child:

        Stack(
          children: <Widget>[

            Padding(
              padding: const EdgeInsets.all(Dimen.iconMarg - Dimen.defMarg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [

                  widgetTitle,

                  if(song.content.origins.isNotEmpty)
                    widgetOrigins,

                  widgetAuthor,

                  widgetComposer,

                  widgetPerformer,

                  widgetTags,

                ],
              ),
            ),
          ],
        )


    );

    if(pageNotifier == null) return appCard;
    else return AnimatedBuilder(
      animation: pageNotifier!,
      builder: (context, _) => Transform.translate(
          offset: Offset(-MediaQuery.of(context).size.width/3*(pageNotifier!.value - index), 0),
          child: appCard
      ),
    );
  }

}

class _ContribPersonWidget extends StatelessWidget{

  final String text;
  final void Function()? onTap;

  const _ContribPersonWidget(this.text, {this.onTap});

  @override
  Widget build(BuildContext context) {
    return SimpleButton(
      padding: const EdgeInsets.all(Dimen.defMarg),
      radius: AppCard.bigRadius,
      child: Text(
        text,
        style: AppTextStyle(
          fontWeight: weightHalfBold,
          fontSize: Dimen.textSizeSmall,
          color: textEnab_(context),
        ),
        textAlign: TextAlign.left,
      ),
      onTap: onTap,
    );
  }

}

class _ButtonData{
  final String name;
  final IconData? _iconData;
  final Widget Function(BuildContext, SongWidgetTemplateState, _ButtonsWidgetState)? _iconWidgetBuilder;
  final void Function(BuildContext, SongWidgetTemplateState, _ButtonsWidgetState) onPressed;
  final void Function(BuildContext, SongWidgetTemplateState, _ButtonsWidgetState)? onLongPress;
  final bool Function(BuildContext, SongWidgetTemplateState, _ButtonsWidgetState) show;

  const _ButtonData({
    required this.name,
    IconData? iconData,
    Widget Function(BuildContext, SongWidgetTemplateState, _ButtonsWidgetState)? iconWidget,
    required this.onPressed,
    this.onLongPress,
    required this.show
  }):
        assert(iconData != null || iconWidget != null, 'Either iconData or iconWidget must be provided.'),
        _iconData = iconData,
        _iconWidgetBuilder = iconWidget;

  Widget icon(BuildContext context, SongWidgetTemplateState songWidget, _ButtonsWidgetState buttonsWidget) =>
      _iconWidgetBuilder == null ?
      Icon(_iconData, size: Dimen.iconSize):
      _iconWidgetBuilder.call(context, songWidget, buttonsWidget);

  Widget buildAppButton(
      BuildContext context,
      SongWidgetTemplateState songWidget,
      _ButtonsWidgetState buttonsWidget,
      {bool tappable = true}
      ) => AppButton(
    icon: icon(context, songWidget, buttonsWidget),

    onTap: tappable?
        () => onPressed.call(context, songWidget, buttonsWidget):
    null,

    onLongPress:
    onLongPress == null || !tappable?
    null:
        () => onLongPress?.call(context, songWidget, buttonsWidget),
  );

  Widget buildSimpleButton(
      BuildContext context,
      SongWidgetTemplateState songWidget,
      _ButtonsWidgetState buttonsWidget,
      {bool tappable = true}
      ) => SimpleButton.from(
    context: context,
    text: name,
    iconWidget: icon(context, songWidget, buttonsWidget),
    fontWeight: weightNormal,
    margin: EdgeInsets.zero,

    onTap:
    tappable?
        () => onPressed.call(context, songWidget, buttonsWidget):
    null,

    onLongPress: onLongPress == null || !tappable?
    null:
        () => onLongPress?.call(context, songWidget, buttonsWidget),
  );

}

class _ButtonsWidget extends StatefulWidget{

  final SongWidgetTemplateState fragmentState;
  final GlobalKey contentCardsKey;
  /// Trwa szczypanie — pasek rozmiaru otwarty ([_SizeBarController.setPinching]).
  final bool pinching;

  const _ButtonsWidget(this.fragmentState, this.contentCardsKey, {this.pinching = false});

  @override
  State<StatefulWidget> createState() => _ButtonsWidgetState();

}

/// Przyciski piosenki (nadmiar w menu), a na ich miejscu pasek rozmiaru
/// tekstu, gdy otwarty ([_SizeBarController]).
class _ButtonsWidgetState extends State<_ButtonsWidget> with SingleTickerProviderStateMixin{

  // Reversed order of buttons to show them from right to left.
  static List<_ButtonData> getButtonData() => [

    _ButtonData(
      name: 'Ocena',
      iconWidget: (_, songWidget, _) => SongRateIcon(songWidget.song.state.rate),
      onPressed: (_, songWidget, _){
        if(songWidget.onRateTap == null) return;

        final RenderBox renderBox = songWidget.contentCardsKey.currentContext!.findRenderObject() as RenderBox;
        final position = renderBox.localToGlobal(Offset.zero).dy;// - parent.widget.topScreenPadding;
        songWidget.onRateTap!(position);
      },
      show: (_, songWidget, _) => songWidget.onRateTap != null,
    ),

    // Bez dotyku (komputer) nie ma szczypania — rozmiar z przycisku.
    _ButtonData(
        name: 'Rozmiar czcionki',
        iconWidget: (_, _, _) => TextSizeIcon(),
        onPressed: (_, _, buttonsWidget) => buttonsWidget._sizeBar.open(),
        show: (_, _, _) => !SongWidgetTemplate.supportsPinchToZoom,
    ),

    _ButtonData(
        name: 'Albumy',
        iconData: MdiIcons.bookmarkOutline,
        onPressed: (_, songWidget, _) => songWidget.onAlbumsTap?.call(),
        show: (_, songWidget, _) => songWidget.onAlbumsTap != null
    ),

    _ButtonData(
        name: 'Trudne słowa',
        iconData: MdiIcons.timelineTextOutline,
        onPressed: (_, songWidget, _) => songWidget.onSongExplanationTap?.call(),
        show: (_, songWidget, _) => songWidget.showSongExplanationButton
    ),

    _ButtonData(
        name: 'Modyfikuj',
        iconData: MdiIcons.pencilOutline,
        onPressed: (context, parent, _) => parent.onEditTap?.call(),
        show: (_, songWidget, _) => songWidget.onEditTap != null
    ),

    _ButtonData(
        name: 'Kopiuj treść',
        iconData: MdiIcons.contentCopy,
        onPressed: (_, songWidget, _) => songWidget.onCopyTap?.call(),
        show: (_, songWidget, _) => songWidget.onCopyTap != null
    ),


    _ButtonData(
        name: 'Wyślij do HarcAppa',
        iconData: SongWidgetTemplate.iconSendSong,
        onPressed: (_, songWidget, _) => songWidget.onSendSongTap?.call(),
        show: (_, songWidget, _) => songWidget.song.header.isOwn
    ),

    _ButtonData(
        name: 'Udostępnij',
        iconData: SongWidgetTemplate.iconShareSong,
        onPressed: (_, songWidget, _) => songWidget.onShareTap?.call(),
        show: (_, songWidget, _) => songWidget.song.header.isOwn
    ),

    _ButtonData(
        name: 'Usuń',
        iconData: MdiIcons.trashCanOutline,
        onPressed: (_, songWidget, _) => songWidget.onDeleteTap?.call(),
        onLongPress: (_, songWidget, _) => songWidget.onDeleteLongPress,
        show: (_, songWidget, _) => songWidget.song.header.isOwn
    ),

  ];

  static const Key _sizeBarKey = ValueKey('sizeBar');
  static const Key _buttonsKey = ValueKey('buttons');

  SongWidgetTemplateState get fragmentState => widget.fragmentState;
  GlobalKey get contentCardsKey => widget.contentCardsKey;

  late final _SizeBarController _sizeBar;

  late List<_ButtonData> buttonData;

  @override
  void initState() {
    _sizeBar = _SizeBarController(vsync: this)..setPinching(widget.pinching);

    buttonData = getButtonData();

    super.initState();
  }

  @override
  void didUpdateWidget(covariant _ButtonsWidget oldWidget){
    super.didUpdateWidget(oldWidget);
    _sizeBar.setPinching(widget.pinching);
  }

  @override
  void dispose(){
    _sizeBar.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context){

    Widget buttonWidget = LayoutBuilder(
      builder: (context, constraints) {

        List<_ButtonData> buttonToShow = buttonData.where((button) => button.show(context, fragmentState, this)).toList();

        if (constraints.maxWidth > Dimen.iconFootprint * buttonToShow.length)
          return Row(
            mainAxisSize: MainAxisSize.max,
            mainAxisAlignment: MainAxisAlignment.end,
            children: buttonToShow.reversed.map((button) => button.buildAppButton(context, fragmentState, this)).toList(),
          );

        double widthToShow = constraints.maxWidth - 1.5*Dimen.iconFootprint;
        int nButtonsToShow = (widthToShow / Dimen.iconFootprint).floor();

        Iterable<_ButtonData> visibleButtons = buttonToShow.sublist(0, nButtonsToShow).reversed;
        List<_ButtonData> hiddenButtons = buttonToShow.sublist(nButtonsToShow);

        return Row(
          children: [

            PopupMenuButton<_ButtonData>(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppCard.bigRadius),
              ),
              menuPadding: EdgeInsets.zero,
              padding: EdgeInsets.zero,
              icon: Icon(MdiIcons.dotsVertical),
              color: cardEnab_(context),
              clipBehavior: Clip.hardEdge,
              onSelected: (_ButtonData item) => item.onPressed(context, fragmentState, this),
              itemBuilder: (BuildContext context) => hiddenButtons.map(
                      (button) => PopupMenuItem<_ButtonData>(
                      value: button,
                      padding: EdgeInsets.zero,
                      child: button.buildSimpleButton(
                        context,
                        fragmentState,
                        this,
                        tappable: false,
                      )
                  )
              ).toList(),
            ),

            Expanded(
              child: Row(
                mainAxisSize: MainAxisSize.max,
                mainAxisAlignment: MainAxisAlignment.end,
                children: visibleButtons.map((button) => button.buildAppButton(context, fragmentState, this)).toList(),
              ),
            )

          ],
        );

      },
    );

    return ListenableBuilder(
      listenable: _sizeBar,
      builder: (context, _) => _BarSwitcher(
        child: _sizeBar.visible?
        KeyedSubtree(
          key: _sizeBarKey,
          child: _TextResizeWidget(
              fragmentState,
              countdown: _sizeBar.countdown,
              showCountdown: _sizeBar.countdownVisible,
              onCloseTap: _sizeBar.close,
              onResizeTap: _sizeBar.restart
          ),
        ):
        KeyedSubtree(key: _buttonsKey, child: buttonWidget),
      ),
    );
  }

}

/// Pasek na wysokość przycisku. Zmiana [child] (na widżet z innym kluczem)
/// w obie strony z góry: nowy zjeżdża z góry i się pojawia, poprzedni
/// zjeżdża w dół i gaśnie.
class _BarSwitcher extends StatelessWidget{

  static const Duration duration = Duration(milliseconds: 300);

  final Widget child;

  const _BarSwitcher({required this.child});

  @override
  Widget build(BuildContext context) => SizedBox(
    height: Dimen.iconFootprint,
    child: ClipRect(
      child: AnimatedSwitcher(
        duration: duration,
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: _DropTransition(animation, child: child),
        ),
        child: child,
      ),
    ),
  );

}

/// Przesuw w dół: wchodzący ([animation] naprzód) zjeżdża z góry na swoje
/// miejsce, wychodzący ([animation] wstecz) — ze swojego miejsca w dół.
class _DropTransition extends AnimatedWidget{

  final Widget child;

  const _DropTransition(Animation<double> animation, {required this.child}): super(listenable: animation);

  @override
  Widget build(BuildContext context){
    final Animation<double> animation = listenable as Animation<double>;
    final bool leaving = animation.status == AnimationStatus.reverse || animation.status == AnimationStatus.dismissed;
    return FractionalTranslation(
      translation: Offset(0, leaving? 1 - animation.value: animation.value - 1),
      child: child,
    );
  }

}

/// Jedno szczypanie: rozmiar tekstu z ruchu pary palców ([textScale]),
/// ustawiany co klatkę ([TextSizeSession]).
class _PinchResizeSession{

  /// Rozstaw palców (px) w poziomie, od którego skala idzie z poziomu; przy
  /// węższym — z pionu.
  static const double minSpan = 40;

  final TextSizeSession _resize;

  /// Lewy brzeg słów na ekranie ze startu. Tekst wyrównany do lewej, więc
  /// w trakcie stoi.
  final double textLeft;

  /// Rozmiar (przed zaokrągleniem) na starcie obecnej pary palców i ostatni
  /// wyliczony.
  double _baseSize;
  double _rawSize;

  /// Para, od której liczony jest [_baseSize].
  int _pairIndex = 0;

  _PinchResizeSession(this._resize, {required this.textLeft}):
    _baseSize = _resize.start,
    _rawSize = _resize.start;

  /// Czy rozmiar jest inny niż na starcie.
  bool get changedSize => _resize.changed;

  void update(PinchUpdateDetails details){
    // Nowa para (trzeci palec) liczy od obecnego rozmiaru — w granicach, więc
    // bez martwej strefy po wyjściu za nie.
    if(details.pairIndex != _pairIndex){
      _pairIndex = details.pairIndex;
      _baseSize = _rawSize.clamp(Dimen.textSizeLimit, TextSizeProvider.maxFontSize);
    }
    _rawSize = _baseSize*textScale(start: details.pairStart, now: details.pair, textLeft: textLeft);
    _resize.set(_rawSize);
  }

  /// Skala tekstu z ruchu pary palców ([start] → [now]), tak żeby litera pod
  /// ruchomym palcem została pod nim. Tekst jest wyrównany do lewej, więc po
  /// zmianie rozmiaru litera z `x` trafia do `textLeft + s·(x − textLeft)`.
  /// Rozstaw palców w poziomie rośnie o `Δ` — tyle przesuwa się litera pod
  /// palcem dalszym od lewego brzegu: `s = 1 + Δ/(x − textLeft)`, `x` — jego
  /// start. Gdy bliższy stoi, to `s = (x' − textLeft)/(x − textLeft)`; gdy
  /// stoi dalszy, a bliższy jedzie od niego — też powiększa.
  /// Palce prawie jeden nad drugim (w poziomie bliżej niż [minSpan]) — `s`
  /// z odległości w pionie; gdy i ta za mała — z odległości palców.
  static double textScale({required (Offset, Offset) start, required (Offset, Offset) now, required double textLeft}){
    final (Offset a0, Offset b0) = start;
    final (Offset a, Offset b) = now;
    final double span0 = (a0.dx - b0.dx).abs();
    if(span0 >= minSpan){
      final double from = max(a0.dx, b0.dx) - textLeft;
      final double span = a0.dx >= b0.dx? a.dx - b.dx: b.dx - a.dx;
      if(from >= minSpan) return max(0, 1 + (span - span0)/from);
    }
    final double vertical = (a0.dy - b0.dy).abs();
    if(vertical >= minSpan) return (a.dy - b.dy).abs()/vertical;
    final double distance = (a0 - b0).distance;
    return distance == 0? 1: (a - b).distance/distance;
  }

}

/// [_PinchResizeSession.textScale] do testów.
@visibleForTesting
const pinchTextScale = _PinchResizeSession.textScale;

/// Pasek rozmiaru tekstu: czy widoczny i odliczanie do jego schowania
/// ([countdown]: 0 → 1; kółko wokół `×`).
/// - Szczypanie otwiera pasek bez kółka; gdy pasek był już otwarty, kółko
///   najpierw doładowuje się do pełna, potem gaśnie. Po puszczeniu kółko się
///   pojawia i odlicza.
/// - [open] (przycisk „Aa”): pasek z kółkiem, które od razu odlicza.
/// - [restart] (`−`/`+`): kółko doładowuje się i odlicza od nowa; w trakcie
///   szczypania i przy zamkniętym pasku nic.
/// - [close] (`×`) albo koniec odliczania: pasek znika.
class _SizeBarController extends ChangeNotifier{

  /// Pasek znika po tym czasie bez ruchu.
  static const Duration autoHideDelay = Duration(seconds: 5);

  final AnimationController _countdown;
  bool _visible = false;
  bool _countdownVisible = false;
  bool _pinching = false;

  /// Rośnie przy każdym przejściu; doładowanie, w trakcie którego stan się
  /// zmienił, już nic nie robi.
  int _generation = 0;

  _SizeBarController({required TickerProvider vsync}):
    _countdown = AnimationController(vsync: vsync, duration: autoHideDelay){
    _countdown.addStatusListener((status){
      if(status == AnimationStatus.completed) close();
    });
  }

  Animation<double> get countdown => _countdown;
  bool get visible => _visible;
  bool get countdownVisible => _countdownVisible;

  void open(){
    _generation++;
    _visible = true;
    _countdownVisible = true;
    _countdown.forward(from: 0);
    notifyListeners();
  }

  void setPinching(bool pinching){
    if(pinching == _pinching) return;
    _pinching = pinching;
    _generation++;
    if(pinching){
      if(_visible && _countdownVisible){
        _refill((){
          _countdownVisible = false;
          notifyListeners();
        });
      }else{
        // Z zamkniętego: od razu bez kółka, pełne na później.
        _visible = true;
        _countdownVisible = false;
        _countdown.value = 0;
      }
    }else if(_visible){
      _countdownVisible = true;
      _countdown.forward(from: 0);
    }
    notifyListeners();
  }

  void restart(){
    if(_pinching || !_visible) return;
    _generation++;
    _refill(_countdown.forward);
  }

  /// Odliczanie stoi, gdzie było (wychodzący pasek go nie zmienia); otwarcie
  /// zaczyna od pełnego kółka.
  void close(){
    _generation++;
    _countdown.stop();
    _visible = false;
    _countdownVisible = false;
    notifyListeners();
  }

  /// Szybkie doładowanie kółka do pełna, potem [then] — o ile w międzyczasie
  /// nic się nie zmieniło.
  void _refill(VoidCallback then){
    if(_countdown.value == 0) return then();
    final int generation = _generation;
    _countdown.animateBack(0, duration: _CountdownCloseButton.ringDuration, curve: Curves.easeOut).then((_){
      if(generation == _generation) then();
    });
  }

  @override
  void dispose(){
    _countdown.dispose();
    super.dispose();
  }

}

/// Pasek zmiany rozmiaru tekstu: `×` z odliczaniem do schowania paska
/// ([_CountdownCloseButton]), `−`, obecny rozmiar ([_SizeDrum]), `+`.
/// [onResizeTap] — po `−`/`+`.
class _TextResizeWidget extends StatelessWidget{

  final SongWidgetTemplateState fragmentState;
  final Animation<double> countdown;
  final bool showCountdown;
  final void Function()? onCloseTap;
  final void Function()? onResizeTap;

  const _TextResizeWidget(this.fragmentState, {required this.countdown, required this.showCountdown, this.onCloseTap, this.onResizeTap});

  @override
  Widget build(BuildContext context) => Row(
      mainAxisSize: MainAxisSize.max,
      children: [

        _CountdownCloseButton(countdown: countdown, showCountdown: showCountdown, onTap: onCloseTap),

        Expanded(child: Container()),

        AppButton(icon: Icon(MdiIcons.minus, color: iconEnab_(context)),
            onTap: fragmentState.onMinusTap==null?null:(){
              bool changedSize = TextSizeProvider.of(context).down();
              fragmentState.onMinusTap!(context, changedSize);
              onResizeTap?.call();
            }),

        SizedBox(
          width: 1.5*Dimen.iconFootprint,
          child: Consumer<TextSizeProvider>(
            builder: (context, prov, _){
              // Przed policzeniem rozmiaru (przy układaniu treści) — pusto.
              final double? size = prov.currentValue;
              return size == null? const SizedBox.shrink(): _SizeDrum(size);
            },
          ),
        ),

        AppButton(icon: Icon(MdiIcons.plus, color: iconEnab_(context)),
            onTap: fragmentState.onPlusTap==null?null:(){
              bool changedSize = TextSizeProvider.of(context).up(
                  fragmentState.song,
                  chordsVisible: fragmentState.showChords,
                  textScaler: MediaQuery.textScalerOf(context)
              );
              fragmentState.onPlusTap!(context, changedSize);
              onResizeTap?.call();
            }
        ),

      ]
  );

}

/// `×` z bladym kółkiem, które odlicza do schowania paska ([countdown]:
/// 0 → 1, kółko pełne → puste). Kółko pojawia się i gaśnie ([showCountdown])
/// płynnie.
class _CountdownCloseButton extends StatelessWidget{

  /// Pojawianie się, gaśnięcie i doładowanie kółka.
  static const Duration ringDuration = Duration(milliseconds: 250);

  final Animation<double> countdown;
  final bool showCountdown;
  final void Function()? onTap;

  const _CountdownCloseButton({required this.countdown, required this.showCountdown, this.onTap});

  @override
  Widget build(BuildContext context) => AppButton(
    icon: Stack(
      alignment: Alignment.center,
      children: [
        AnimatedOpacity(
          opacity: showCountdown? 1: 0,
          duration: ringDuration,
          curve: Curves.easeOut,
          child: SizedBox.square(
            dimension: Dimen.iconSize + 10,
            child: AnimatedBuilder(
              animation: countdown,
              builder: (context, _) => CircularProgressIndicator(
                value: 1 - countdown.value,
                strokeWidth: 2,
                color: iconEnab_(context).withValues(alpha: 0.25),
                backgroundColor: Colors.transparent,
              ),
            ),
          ),
        ),
        Icon(MdiIcons.close, color: iconEnab_(context)),
      ],
    ),
    onTap: onTap,
  );

}

class TextSizeIcon extends StatelessWidget{

  final Color? color;
  const TextSizeIcon({this.color});

  @override
  Widget build(BuildContext context) => Center(
    child: SizedBox(
        width: Dimen.iconSize,
        height: Dimen.iconSize,
        child: Padding(
          padding: EdgeInsets.only(bottom: 1.9),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [

              Align(
                alignment: Alignment.bottomCenter,
                child: Text(
                    'A',
                    style: TextStyle(
                      height: 1,
                      fontSize: 20.0,
                      color: color??iconEnab_(context),
                      fontFamily: 'packages/harcapp_core/RobotoFlex',
                      fontVariations: [
                        FontVariation('wght', 500),
                      ],
                    )
                ),
              ),

              Align(
                alignment: Alignment.bottomCenter,
                child: Text('A', style: TextStyle(
                  height: 1.17,
                  fontSize: 14.0,
                  color: color??iconEnab_(context),
                  fontFamily: 'packages/harcapp_core/RobotoFlex',
                  fontVariations: [
                    FontVariation('wght', 740),
                  ],
                )),
              ),

            ],
          ),
        )
    ),
  );

}

/// Rozmiar tekstu jako przewijany bęben liczb co 0,5: większe leżą niżej,
/// mniejsze wyżej. Przy zmianie bęben dojeżdża do nowej wartości, więc przy
/// szybkim szczypaniu przelatują po drodze wszystkie liczby; im dalej od
/// środka, tym bledsza liczba.
class _SizeDrum extends StatelessWidget{

  static const double step = TextSizeProvider.fontSizeStep;
  static const Duration duration = Duration(milliseconds: 120);

  final double value;

  const _SizeDrum(this.value);

  @override
  Widget build(BuildContext context) {
    TextStyle style = AppTextStyle(
      fontSize: Dimen.textSizeBig,
      fontWeight: weightHalfBold,
      color: textEnab_(context),
    );
    double lineHeight = 1.1*Dimen.textSizeBig;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: value),
      duration: duration,
      curve: Curves.easeOut,
      builder: (context, shown, _){
        // Siatka zaczepiona o docelową wartość, bo rozmiar dopasowany do
        // ekranu nie musi być wielokrotnością kroku.
        double dist(int k) => (value + k*step - shown)/step;
        int first = dist(0).floor() - 1;
        int last = dist(0).ceil() + 1;
        return Stack(
          alignment: Alignment.center,
          children: [
            for(int k = -last; k <= -first; k++)
              if(dist(k).abs() < 1)
                Transform.translate(
                  offset: Offset(0, dist(k)*lineHeight),
                  child: Opacity(
                    opacity: 1 - dist(k).abs(),
                    child: Text(
                      formatTextSize(value + k*step),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      softWrap: false,
                      style: style,
                    ),
                  ),
                ),
          ],
        );
      },
    );
  }

}

/// Rozmiar tekstu do pokazania: „18” albo „18,5”.
@visibleForTesting
String formatTextSize(double size){
  final String fixed = size.toStringAsFixed(1);
  return fixed.endsWith('.0')? fixed.substring(0, fixed.length - 2): fixed.replaceAll('.', ',');
}

class _ContentWidget extends StatelessWidget{

  static const double vertMargVal = SimpleButton.defMargVal;
  static const double vertPaddVal = SimpleButton.defPaddVal;

  final SongWidgetTemplateState parent;
  final ScrollController scrollController;
  final GlobalKey contentCardsKey;
  final GlobalKey scrollviewKey;
  /// Na słowach — od ich lewego brzegu liczone jest szczypanie.
  final GlobalKey lyricsKey;

  DisplayedSong get song => parent.song;
  SongBookSettingsTemplate get settings => parent.settings;

  String get text => song.content.text;
  String get chords => song.chords;
  String get lineNum => song.content.lineNumStr;

  const _ContentWidget(this.parent, this.scrollController, this.contentCardsKey, this.scrollviewKey, {required this.lyricsKey, Key? key}):super(key: key);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) => OrientationBuilder(
          builder: (BuildContext context, Orientation orientation) {

            // To po to, żeby tekst został zresetowany po zmianie orientacji.
            // if (parent.oldOrientation != MediaQuery.of(context).orientation)
            // parent.oldOrientation = orientation;

            return Consumer3<TextSizeProvider, ShowChordsProvider, ChordsTrailingProvider>(
                builder: (context, textSizeProv, showChordsProv, chordsTrailProv, _){

                  textSizeProv.tryInit(
                      song, constraints.maxWidth,
                      chordsVisible: showChordsProv.showChords
                  );

                  Widget chordsWidget = Builder(
                      builder: (context){

                        if(!showChordsProv.showChords)
                          return Container();

                        return SimpleButton(
                            margin: EdgeInsets.all(SimpleButton.defMargVal),
                            padding: EdgeInsets.all(SimpleButton.defPaddVal),
                            child: Text(
                              chords,
                              style: TextSizeProvider.songTextStyle(
                                textSizeProv.value,
                                color: textEnab_(context),
                              ),
                            ),
                            onTap: parent.onChordsTap==null?null:(){
                              parent.onChordsTap!(textSizeProv);
                              ChordShiftProvider.of(context).notify();
                            },
                            onLongPress: parent.onChordsLongPress==null?null:(){
                              parent.onChordsLongPress!(textSizeProv);
                              ChordShiftProvider.of(context).notify();
                            }
                        );

                      }
                  );

                  Widget numWidget = Text(
                    lineNum,
                    textAlign: TextAlign.end,
                    style: TextSizeProvider.songTextStyle(
                      min(textSizeProv.value, Dimen.textSizeTiny),
                      color: hintEnab_(context),
                      height: textSizeProv.value<Dimen.textSizeTiny?
                        TextSizeProvider.songLineHeight:
                        TextSizeProvider.songLineHeight*(textSizeProv.value / Dimen.textSizeTiny),
                    ),
                  );

                  bool chordsTrailing = settings.chordsTrailing;
                  // bool numTrailing = settings.chordsTrailing || !settings.showChords;

                  return Row(
                    mainAxisSize: MainAxisSize.max,
                    children: <Widget>[

                      if(!chordsTrailing) chordsWidget,

                      Expanded(
                        child: SimpleButton(
                            margin: EdgeInsets.all(SimpleButton.defMargVal),
                            padding: EdgeInsets.all(SimpleButton.defPaddVal),
                            child: Row(
                              mainAxisSize: MainAxisSize.max,
                              children: <Widget>[
                                Expanded(
                                    child: Text(
                                      text,
                                      key: lyricsKey,
                                      style: TextSizeProvider.songTextStyle(
                                        textSizeProv.value,
                                        color: textEnab_(context),
                                      ),
                                    )
                                ),
                                numWidget
                              ],
                            ),
                            onTap: () async {
                              if(settings.scrollText) {

                                double scrollDefDelta = MediaQuery.of(context).size.height / 2;

                                double scrollableContentHeight = (
                                    SongWidgetTemplateState.contentWidgetTopOffset(contentCardsKey, scrollviewKey, scrollController.offset)
                                        + SongWidgetTemplateState.contentWidgetHeight(contentCardsKey)
                                        + Dimen.floatingButtonMarg + Dimen.floatingButtonSize
                                );

                                double scrollableAmount = scrollableContentHeight - SongWidgetTemplateState.scrollViewHeight(scrollviewKey);

                                double scrollDelta = min(
                                    scrollDefDelta,
                                    scrollableAmount - scrollController.offset
                                );

                                int scrollDuration = (1200*scrollDelta/scrollDefDelta).round();

                                if(scrollDuration > 0) {
                                  parent.tapScrolling = true;
                                  await scrollController.animateTo(
                                      scrollController.offset + scrollDelta,
                                      duration: Duration(
                                          milliseconds: scrollDuration),
                                      curve: Curves.ease
                                  );
                                  parent.tapScrolling = false;
                                }
                              }
                            },
                            onLongPress: () => SongWidgetTemplateState._startAutoscroll(
                                context,
                                song,
                                scrollController,
                                contentCardsKey: contentCardsKey,
                                scrollviewKey: scrollviewKey
                            )
                        ),
                      ),

                      if(chordsTrailing) chordsWidget

                    ],
                  );
                }
            );
          }));

}

class AutoScrollSpeedWidget extends StatelessWidget{

  /// Piosenka otwarta w chwili zmiany prędkości; `null`, gdy jeszcze się
  /// nie wczytała — wtedy przewijanie nie rusza od nowa.
  final DisplayedSong? Function() songBuilder;
  final ScrollController Function() scrollControllerBuilder;
  final Color? accentColor;
  final Color? accentIconColor;

  const AutoScrollSpeedWidget({
    required this.songBuilder,
    required this.scrollControllerBuilder,
    this.accentColor,
    this.accentIconColor,
  });

  @override
  Widget build(BuildContext context) => Consumer<AutoscrollProvider>(
      builder: (context, prov, child) => prov.isScrolling?AppCard(
        elevation: AppCard.bigElevation,
        radius: AppCard.bigRadius,
        child: Row(
          children: [

            Padding(
              padding: const EdgeInsets.all(Dimen.iconMarg),
              child: Icon(MdiIcons.speedometer),
            ),

            Expanded(
              child: SliderTheme(
                child: Slider(
                  value: prov.speed,
                  divisions: 10,
                  min: 0.05,
                  max: 0.5,
                  activeColor: accentColor??accent_(context),
                  inactiveColor: hintEnab_(context),
                  onChanged: (value){
                    prov.speed = value;
                    final DisplayedSong? song = songBuilder();
                    if(song == null) return;
                    SongWidgetTemplateState._startAutoscroll(
                        context,
                        song,
                        scrollControllerBuilder(),
                        restart: true
                    );
                  },
                  label: 'Jedna linijka co ${(10/prov.speed).ceil()/10} sek.',
                ),
                data: SliderTheme.of(context).copyWith(
                    valueIndicatorTextStyle: AppTextStyle(color: accentIconColor??background_(context), fontWeight: weightHalfBold),
                    valueIndicatorColor: accentColor??accent_(context)
                ),
              ),
            ),

          ],
        ),
      ):Container()
  );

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

class _AlwaysAliveNode extends StatefulWidget{

  final Widget child;
  const _AlwaysAliveNode({required this.child});

  @override
  State<StatefulWidget> createState() => _AlwaysAliveNodeState();

}

class _AlwaysAliveNodeState extends State<_AlwaysAliveNode> with AutomaticKeepAliveClientMixin{

  @override
  Widget build(BuildContext context){
    super.build(context);
    return widget.child;
  }

  @override
  bool get wantKeepAlive => true;

}
