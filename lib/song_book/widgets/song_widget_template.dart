import 'dart:async';
import 'dart:math';

import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/foundation.dart';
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
  static bool get pinchToZoom => !const {TargetPlatform.macOS, TargetPlatform.windows, TargetPlatform.linux}.contains(defaultTargetPlatform);

  /// Rozmiar tekstu do pokazania: „18” albo „18,5”.
  static String textSizeLabel(double size){
    final String fixed = size.toStringAsFixed(1);
    return fixed.endsWith('.0')? fixed.substring(0, fixed.length - 2): fixed.replaceAll('.', ',');
  }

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
  /// ani na komputerze ([pinchToZoom]).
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

  late bool tapScrolling;

  /// Szczypanie: na telefonie, gdy rozmiar da się zmieniać (są `−`/`+`).
  bool get _pinchEnabled => SongWidgetTemplate.pinchToZoom && (onMinusTap != null || onPlusTap != null);

  /// Podgląd rozmiaru na czas szczypania; `null` — nie szczypie.
  TextSizePreview? _pinch;

  /// Rozmiar, który ustawi puszczenie palców (bęben w pasku); `null` — nie
  /// szczypie.
  final ValueNotifier<double?> _pinchSize = ValueNotifier(null);

  /// Treść na ekranie w trakcie szczypania i dojeżdżania po nim — samo
  /// rysowanie, bez układania tekstu od nowa.
  final ValueNotifier<_Zoom> _zoom = ValueNotifier(_Zoom.identity);
  final GlobalKey _zoomKey = GlobalKey();

  /// Dojeżdżanie treści po szczypaniu do nowego układu.
  late final AnimationController _settle = AnimationController(vsync: this, duration: const Duration(milliseconds: 220))
    ..addListener(() => _zoom.value = _Zoom.lerp(_settleFrom, Curves.easeOut.transform(_settle.value)));
  _Zoom _settleFrom = _Zoom.identity;

  /// Na starcie szczypania: pole treści na ekranie, powiększenie, punkt
  /// ogniskowy (w polu treści); w trakcie — punkt ogniskowy i skala palców.
  Offset _pinchOrigin = Offset.zero;
  _Zoom _zoomBefore = _Zoom.identity;
  Offset _startFocal = Offset.zero;
  Offset _focal = Offset.zero;
  double _scale = 1;

  /// Rozmiar, który ustawi puszczenie palców; `null` — nie szczypie.
  @visibleForTesting
  double? get pinchSize => _pinchSize.value;

  /// Treść pod palcami: powiększenie od startu gestu, wokół punktu
  /// ogniskowego, przesunięte za nim; na wcześniejszym powiększeniu.
  _Zoom get _pinchZoom => _zoomBefore.then(_Zoom(
    scale: _scale,
    offset: _focal - _startFocal*_scale,
    anchor: _pinchOrigin,
  ));

  /// Przed policzeniem rozmiaru i ułożeniem treści szczypanie nic nie robi.
  void _onPinchStart(Offset focalPoint){
    final TextSizePreview? preview = _textSizeProvider?.preview(song, chordsVisible: showChords, textScaler: MediaQuery.textScalerOf(context));
    final RenderBox? box = _zoomKey.currentContext?.findRenderObject() as RenderBox?;
    if(preview == null || box == null || !box.hasSize) return;
    _settle.stop();
    _pinchOrigin = box.localToGlobal(Offset.zero);
    _zoomBefore = _zoom.value.at(_pinchOrigin);
    _startFocal = _focal = focalPoint - _pinchOrigin;
    _scale = 1;
    _zoom.value = _pinchZoom;
    _pinchSize.value = preview.sizeFor(preview.start*_zoomBefore.scale);
    setState(() => _pinch = preview);
  }

  void _onPinchUpdate(double scale, Offset focalPoint){
    final TextSizePreview? preview = _pinch;
    if(preview == null) return;
    _scale = scale;
    _focal = focalPoint - _pinchOrigin;
    final _Zoom zoom = _pinchZoom;
    _zoom.value = zoom;
    _pinchSize.value = preview.sizeFor(preview.start*zoom.scale);
  }

  /// Ustawia rozmiar (jedno układanie tekstu), przewija tak, żeby wiersz pod
  /// palcami został na swojej wysokości, i dojeżdża treścią do nowego układu.
  void _onPinchEnd(){
    final TextSizePreview? preview = _pinch;
    if(preview == null) return;
    setState(() => _pinch = null);
    _pinchSize.value = null;
    final _Zoom zoom = _zoom.value;
    final bool changed = preview.commit(preview.start*zoom.scale);
    final double layoutScale = (_textSizeProvider?.currentValue ?? preview.start)/preview.start;
    // Nowy układ to w przybliżeniu stary w skali [layoutScale].
    final Offset under = zoom.invert(_focal);
    _scrollBy(layoutScale*under.dy - _focal.dy);
    _settleFrom = _Zoom(scale: zoom.scale/layoutScale, offset: zoom.offset, anchor: zoom.anchor);
    _settle.forward(from: 0);
    if(changed) onTextSizeChanged?.call(context);
  }

  /// Przewija o [delta]; poza zakres przewijania wraca po ułożeniu (treść
  /// na ekranie trzyma [_Zoom.anchor], więc bez skoku).
  void _scrollBy(double delta){
    final BuildContext? zoomContext = _zoomKey.currentContext;
    final ScrollPosition? position = zoomContext == null? null: Scrollable.maybeOf(zoomContext)?.position;
    if(position == null || !position.hasPixels || delta.abs() < 0.5) return;
    position.jumpTo(position.pixels + delta);
    WidgetsBinding.instance.addPostFrameCallback((_){
      if(!position.hasPixels || !position.hasContentDimensions) return;
      final double clamped = position.pixels.clamp(position.minScrollExtent, position.maxScrollExtent);
      if(clamped != position.pixels) position.jumpTo(clamped);
    });
  }

  void _stopPinch(){
    _pinch = null;
    _pinchSize.value = null;
    _settle.stop();
    _zoom.value = _Zoom.identity;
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
    // Nowa wersja piosenki (edycja, synchronizacja): rozmiar tekstu liczony
    // od nowa, przy najbliższym rysowaniu.
    if(!identical(oldWidget.song.content, widget.song.content)) _textSizeProvider?.forgetSizes();
    // Wyłączone w trakcie — rozpoznawacz znika bez końca gestu.
    if(!_pinchEnabled && _pinch != null) _stopPinch();
  }

  @override
  void dispose() {
    controller.removeListener(_notify);
    _settle.dispose();
    _zoom.dispose();
    _pinchSize.dispose();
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
      // Szczypanie powiększa treść pod palcami, a po puszczeniu ustawia
      // rozmiar tekstu; przy nim nic się nie przewija.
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

                _Zoomed(
                  _zoom,
                  key: _zoomKey,
                  child: _ContentWidget(this, scrollController, contentCardsKey, scrollviewKey, key: contentCardsKey),
                ),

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
  /// Trwa szczypanie: pasek rozmiaru widoczny; po nim sam znika.
  final bool pinching;

  const _ButtonsWidget(this.fragmentState, this.contentCardsKey, {this.pinching = false});

  @override
  State<StatefulWidget> createState() => _ButtonsWidgetState();

}

class _ButtonsWidgetState extends State<_ButtonsWidget>{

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
        onPressed: (_, _, buttonsWidget) => buttonsWidget.showChangeSize(),
        show: (_, _, _) => !SongWidgetTemplate.pinchToZoom,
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

  SongWidgetTemplateState get fragmentState => widget.fragmentState;
  GlobalKey get contentCardsKey => widget.contentCardsKey;

  /// Pasek rozmiaru znika po tym czasie bez ruchu.
  static const Duration _autoHideDelay = Duration(seconds: 5);

  static const Duration _barSwitchDuration = Duration(milliseconds: 300);
  static const Key _sizeBarKey = ValueKey('sizeBar');
  static const Key _buttonsKey = ValueKey('buttons');

  late bool changeSizeVisible;
  Timer? _autoHideTimer;

  late List<_ButtonData> buttonData;

  @override
  void initState() {
    changeSizeVisible = widget.pinching;

    buttonData = getButtonData();

    super.initState();
  }

  @override
  void didUpdateWidget(covariant _ButtonsWidget oldWidget){
    super.didUpdateWidget(oldWidget);
    if(widget.pinching == oldWidget.pinching) return;
    if(widget.pinching){
      _autoHideTimer?.cancel();
      changeSizeVisible = true;
    }else
      scheduleAutoHide();
  }

  @override
  void dispose(){
    _autoHideTimer?.cancel();
    super.dispose();
  }

  void scheduleAutoHide(){
    _autoHideTimer?.cancel();
    _autoHideTimer = Timer(_autoHideDelay, (){
      if(mounted) setState(() => changeSizeVisible = false);
    });
  }

  void showChangeSize(){
    setState(() => changeSizeVisible = true);
    scheduleAutoHide();
  }

  void hideChangeSize(){
    _autoHideTimer?.cancel();
    setState(() => changeSizeVisible = false);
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

    // Pasek rozmiaru wjeżdża z góry i się pojawia, wraca w górę i gaśnie;
    // przyciski gasną, lekko jadąc w tę samą stronę.
    return SizedBox(
      height: Dimen.iconFootprint,
      child: ClipRect(
        child: AnimatedSwitcher(
          duration: _barSwitchDuration,
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: child.key == _sizeBarKey? const Offset(0, -1): const Offset(0, 0.25),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          ),
          child: changeSizeVisible?
          KeyedSubtree(
            key: _sizeBarKey,
            child: _TextResizeWidget(
                fragmentState,
                onCloseTap: hideChangeSize,
                onResizeTap: scheduleAutoHide
            ),
          ):
          KeyedSubtree(key: _buttonsKey, child: buttonWidget),
        ),
      ),
    );
  }

}



/// Zmiana rozmiaru tekstu: `−`, obecny rozmiar, `+`, z `×` do zamknięcia.
/// Pokazywana zamiast przycisków przy szczypaniu; znika sama ([onResizeTap]
/// odracza) albo po [onCloseTap].
class _TextResizeWidget extends StatelessWidget{

  final SongWidgetTemplateState fragmentState;
  final void Function()? onCloseTap;
  final void Function()? onResizeTap;

  const _TextResizeWidget(this.fragmentState, {this.onCloseTap, this.onResizeTap});

  @override
  Widget build(BuildContext context) => Row(
      mainAxisSize: MainAxisSize.max,
      children: [

        AppButton(
          icon: Icon(MdiIcons.close, color: iconEnab_(context)),
          onTap: onCloseTap,
        ),

        Expanded(child: Container()),

        AppButton(icon: Icon(MdiIcons.minus, color: iconEnab_(context)),
            onTap: fragmentState.onMinusTap==null?null:(){
              bool changedSize = TextSizeProvider.of(context).down();
              fragmentState.onMinusTap!(context, changedSize);
              onResizeTap?.call();
            }),

        SizedBox(
          width: 1.5*Dimen.iconFootprint,
          // W trakcie szczypania — rozmiar, który ustawi puszczenie palców.
          child: ValueListenableBuilder<double?>(
            valueListenable: fragmentState._pinchSize,
            builder: (context, pinchSize, _) => Consumer<TextSizeProvider>(
              builder: (context, prov, _) => _SizeDrum(pinchSize ?? prov.value),
            ),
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
                      SongWidgetTemplate.textSizeLabel(value + k*step),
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

/// Powiększenie treści na ekranie, bez zmiany układu: punkt `p` pola treści
/// rysowany w `offset + scale·p`. [anchor] — gdzie na ekranie stało pole, gdy
/// liczono [offset]; gdy pole się przesunie (przewinięcie), rysunek zostaje
/// w miejscu w części [pin] (1 — cały, 0 — jedzie z polem).
@immutable
class _Zoom{

  static const _Zoom identity = _Zoom();

  final double scale;
  final Offset offset;
  final Offset? anchor;
  final double pin;

  const _Zoom({this.scale = 1, this.offset = Offset.zero, this.anchor, this.pin = 1});

  bool get isIdentity => scale == 1 && offsetAt(Offset.zero) == Offset.zero && (anchor == null || pin == 0);

  /// Przesunięcie rysunku, gdy pole stoi w [origin] na ekranie.
  Offset offsetAt(Offset origin) => anchor == null || pin == 0? offset: offset + (anchor! - origin)*pin;

  /// To samo na ekranie dla pola stojącego w [origin], już bez kotwicy.
  _Zoom at(Offset origin) => _Zoom(scale: scale, offset: offsetAt(origin));

  /// Punkt pola, który jest rysowany w [p] (bez kotwicy).
  Offset invert(Offset p) => (p - offset)/scale;

  /// Najpierw to, potem [outer]; kotwica z [outer].
  _Zoom then(_Zoom outer) => _Zoom(
    scale: outer.scale*scale,
    offset: outer.offset + offset*outer.scale,
    anchor: outer.anchor,
    pin: outer.pin,
  );

  /// Od [from] (`t` = 0) do tożsamości (`t` = 1).
  static _Zoom lerp(_Zoom from, double t) => _Zoom(
    scale: from.scale + (1 - from.scale)*t,
    offset: from.offset*(1 - t),
    anchor: from.anchor,
    pin: from.pin*(1 - t),
  );

  Matrix4 matrixAt(Offset origin){
    final Offset o = offsetAt(origin);
    return Matrix4.diagonal3Values(scale, scale, 1)..setTranslationRaw(o.dx, o.dy, 0);
  }

}

/// Rysuje [child] w powiększeniu [zoom] (dotyk i `localToGlobal` też),
/// przycięte do swojego pola, gdy to nie tożsamość. Układ bez zmian; zmiana
/// [zoom] tylko przerysowuje.
class _Zoomed extends SingleChildRenderObjectWidget{

  final ValueListenable<_Zoom> zoom;

  const _Zoomed(this.zoom, {super.key, super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderZoomed(zoom);

  @override
  void updateRenderObject(BuildContext context, _RenderZoomed renderObject) => renderObject.zoom = zoom;

}

class _RenderZoomed extends RenderProxyBox{

  _RenderZoomed(this._zoom);

  ValueListenable<_Zoom> _zoom;
  set zoom(ValueListenable<_Zoom> value){
    if(value == _zoom) return;
    if(attached){
      _zoom.removeListener(markNeedsPaint);
      value.addListener(markNeedsPaint);
    }
    _zoom = value;
    markNeedsPaint();
  }

  final LayerHandle<ClipRectLayer> _clip = LayerHandle();
  final LayerHandle<TransformLayer> _transform = LayerHandle();

  /// `null` — bez powiększenia.
  Matrix4? get _matrix{
    final _Zoom zoom = _zoom.value;
    if(zoom.isIdentity) return null;
    return zoom.matrixAt(zoom.anchor == null? Offset.zero: localToGlobal(Offset.zero));
  }

  @override
  void attach(PipelineOwner owner){
    super.attach(owner);
    _zoom.addListener(markNeedsPaint);
  }

  @override
  void detach(){
    _zoom.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  void dispose(){
    _clip.layer = null;
    _transform.layer = null;
    super.dispose();
  }

  @override
  void paint(PaintingContext context, Offset offset){
    final Matrix4? matrix = child == null? null: _matrix;
    if(matrix == null){
      _clip.layer = null;
      _transform.layer = null;
      super.paint(context, offset);
      return;
    }
    _clip.layer = context.pushClipRect(needsCompositing, offset, Offset.zero & size, (context, offset){
      _transform.layer = context.pushTransform(needsCompositing, offset, matrix, super.paint, oldLayer: _transform.layer);
    }, oldLayer: _clip.layer);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}){
    final Matrix4? matrix = _matrix;
    if(matrix == null) return super.hitTestChildren(result, position: position);
    return result.addWithPaintTransform(
      transform: matrix,
      position: position,
      hitTest: (result, position) => super.hitTestChildren(result, position: position),
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform){
    final Matrix4? matrix = _matrix;
    if(matrix != null) transform.multiply(matrix);
  }

}

class _ContentWidget extends StatelessWidget{

  static const double vertMargVal = SimpleButton.defMargVal;
  static const double vertPaddVal = SimpleButton.defPaddVal;

  final SongWidgetTemplateState parent;
  final ScrollController scrollController;
  final GlobalKey contentCardsKey;
  final GlobalKey scrollviewKey;

  DisplayedSong get song => parent.song;
  SongBookSettingsTemplate get settings => parent.settings;

  String get text => song.content.text;
  String get chords => song.chords;
  String get lineNum => song.content.lineNumStr;

  const _ContentWidget(this.parent, this.scrollController, this.contentCardsKey, this.scrollviewKey, {Key? key}):super(key: key);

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
