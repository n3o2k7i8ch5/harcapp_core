part of '../song_widget_template.dart';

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
