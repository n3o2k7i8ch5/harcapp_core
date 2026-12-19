part of '../song_widget_template.dart';

/// Daje piosence `AutoscrollProvider` i wywołuje zwrotnie hooki autoprzewijania.
class SongAutoscrollScope extends StatelessWidget{

  final SongBookSettingsTemplate settings;
  final FutureOr<void> Function(BuildContext context)? beforeAutoscrollStart;
  final FutureOr<void> Function(BuildContext context)? onAutoscrollStart;
  final FutureOr<void> Function(BuildContext context)? onAutoscrollEnd;
  final Widget Function(BuildContext context) builder;

  const SongAutoscrollScope(this.settings, {required this.builder, this.beforeAutoscrollStart, this.onAutoscrollStart, this.onAutoscrollEnd});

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

/// Suwak prędkości autoprzewijania, widoczny tylko w trakcie przewijania.
class AutoscrollSpeedWidget extends StatelessWidget{

  /// Piosenka otwarta w chwili zmiany prędkości; `null`, gdy jeszcze się
  /// nie wczytała — wtedy przewijanie nie rusza od nowa.
  final DisplayedSong? Function() songBuilder;
  final ScrollController Function() scrollControllerBuilder;
  final Color? accentColor;
  final Color? accentIconColor;

  const AutoscrollSpeedWidget({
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
                    _startAutoscroll(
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

/// Rusza (lub, przy `restart`, wznawia) autoprzewijanie piosenki do końca tekstu.
void _startAutoscroll(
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
    autoscrollProvider.scrollviewHeight = SongWidgetTemplateState.scrollViewHeight(scrollviewKey);

    final double _contentHeight = SongWidgetTemplateState.contentWidgetHeight(contentCardsKey);
    final double _textWidgetTopOffset = SongWidgetTemplateState.textWidgetTopOffset(contentCardsKey, scrollviewKey, scrollController.offset);
    final double _textWidgetHeight = SongWidgetTemplateState.textWidgetHeight(contentCardsKey);
    autoscrollProvider.scrollExtent = SongWidgetTemplateState.contentWidgetTopOffset(contentCardsKey, scrollviewKey, scrollController.offset) + _contentHeight - autoscrollProvider.scrollviewHeight! + floatingButtonScrollHeight;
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
          '_startAutoscroll: Autoscrolling: '
              '${scrollController.offset.toStringAsFixed(1)} / '
              '${autoscrollProvider.scrollExtent!.toStringAsFixed(1)}'
      );

  scrollController.addListener(debugListener);

  logger.d('_startAutoscroll: Autoscrolling started for ${millisecondsLeft.round()} milliseconds (autoscrollTextSpeed: ${settings.autoscrollTextSpeed}, bottomVisibleLineIdx: ${bottomVisibleLineIdx}).');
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
