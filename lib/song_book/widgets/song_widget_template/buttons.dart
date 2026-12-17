part of '../song_widget_template.dart';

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

  const _ButtonsWidget(this.fragmentState, this.contentCardsKey);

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

    _ButtonData(
        name: 'Rozmiar czcionki',
        iconWidget: (_, _, _) => TextSizeIcon(),
        onPressed: (_, _, buttonsWidget) => buttonsWidget.showChangeSize(),
        show: (_, _, _) => true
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

  late bool changeSizeVisible;
  late int scheduleId;

  late List<_ButtonData> buttonData;

  @override
  void initState() {
    changeSizeVisible = false;
    scheduleId = 0;

    buttonData = getButtonData();

    super.initState();
  }

  Future<void> scheduleAutoHide() async {
    int thisScheduleId = ++scheduleId;
    await Future.delayed(Duration(seconds: 5));

    if(thisScheduleId == scheduleId)
      setState(() => changeSizeVisible = false);
  }

  void showChangeSize(){
    setState(() => changeSizeVisible = true);
    scheduleAutoHide();
  }

  void hideChangeSize(){
    setState(() => changeSizeVisible = false);
    scheduleId++;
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

    return SizedBox(
        height: Dimen.iconFootprint,
        child: AnimatedChildSlider(
          direction: Axis.horizontal,
          duration: Duration(milliseconds: 150),
          alignment: Alignment.centerRight,
          isCenter: false,
          index: changeSizeVisible?1:0,
          children: [

            buttonWidget,

            _TextResizeWidget(
                fragmentState,
                onCloseTap: hideChangeSize,
                onResizeTap: scheduleAutoHide
            )

          ],
        )
    );
  }

}
