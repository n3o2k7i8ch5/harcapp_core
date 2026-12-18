import 'dart:async';
import 'dart:math';

import 'package:auto_size_text/auto_size_text.dart';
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
import 'song_text_pinch.dart';
import 'text_size_bar.dart';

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
  /// Szczypanie zmieniło rozmiar tekstu — raz, po skończonym geście.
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

  /// Dotknięcie chwytów transponuje o półton w górę, przytrzymanie — w dół,
  /// gdy piosenka ma gdzie zapisać transpozycję
  /// ([DisplayedSong.canTranspose]). `false` — chwyty nie reagują (podgląd).
  final bool transposeOnChordTap;
  /// Po transpozycji z chwytów — z nową transpozycją (np. na komunikat).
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

  bool get _chordTapTransposes => widget.transposeOnChordTap && song.canTranspose;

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

  /// Lewy brzeg słów na ekranie — od niego liczone jest szczypanie; `null`
  /// przed ułożeniem treści.
  double? get _lyricsLeft{
    final RenderObject? box = _lyricsKey.currentContext?.findRenderObject();
    return box is RenderBox && box.hasSize? box.localToGlobal(Offset.zero).dx: null;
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

  /// Transpozycja z chwytów: zapis, rozmiar tekstu od nowa (inne chwyty
  /// bywają szersze), przerysowanie chwytów i powiadomienie gospodarza.
  void _transposeBy(BuildContext context, int semitones){
    final int chordShift = song.transposeBy(semitones);
    textSizeProvider.recalculate(
      song,
      chordsVisible: ShowChordsProvider.of(context).showChords,
      textScaler: MediaQuery.textScalerOf(context),
    );
    ChordShiftProvider.of(context).notify();
    widget.onTransposed?.call(chordShift);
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
    // Nowa wersja piosenki (edycja, synchronizacja).
    if(!identical(oldWidget.song.content, widget.song.content)) _recalculateTextSize();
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
      // Szczypanie zmienia rozmiar tekstu, gdy da się go zmieniać (są `−`/`+`).
      builder: (context, child) => SongTextPinch(
        enabled: onMinusTap != null || onPlusTap != null,
        song: song,
        chordsVisible: showChords,
        textLeft: () => _lyricsLeft,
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

                _ButtonsWidget(this, contentCardsKey, pinching: pinching),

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
