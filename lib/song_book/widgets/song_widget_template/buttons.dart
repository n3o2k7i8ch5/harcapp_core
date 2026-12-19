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

/// Przyciski piosenki (nadmiar w menu), a na ich miejscu pasek tonacji
/// ([KeyBar]) albo pasek rozmiaru tekstu ([TextSizeBarSwitcher]), gdy
/// otwarte; rozmiar przykrywa tonację.
class _ButtonsWidget extends StatefulWidget{

  final SongWidgetTemplateState fragmentState;
  final GlobalKey contentCardsKey;
  /// Trwa szczypanie — pasek rozmiaru otwarty ([TextSizeBarSwitcher.pinching]).
  final bool pinching;

  const _ButtonsWidget(this.fragmentState, this.contentCardsKey, {this.pinching = false, super.key});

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
        onPressed: (_, _, buttonsWidget) => buttonsWidget._sizeBarKey.currentState?.open(),
        show: (_, _, _) => !SongTextPinch.supported,
    ),

    _ButtonData(
        name: 'Widok chwytów',
        iconWidget: (_, _, _) => Consumer<ChordsViewProvider>(
          builder: (_, prov, _) => ChordsViewIcon(prov.view, size: Dimen.iconSize),
        ),
        onPressed: (context, _, _){
          final ChordsViewProvider prov = ChordsViewProvider.of(context);
          prov.view = switch(prov.view){
            ChordsView.inline => ChordsView.column,
            ChordsView.column => ChordsView.inline,
          };
        },
        // Tylko gdy widać chwyty — bez nich oba widoki są takie same.
        show: (context, songWidget, _) =>
            Provider.of<ShowChordsProvider>(context).showChords &&
            songWidget.song.content.hasChords &&
            songWidget.song.content.inlineParts != null,
    ),

    _ButtonData(
        name: 'Tonacja',
        iconWidget: (BuildContext _, SongWidgetTemplateState _, _ButtonsWidgetState _) => KeyIcon(),
        onPressed: (BuildContext _, SongWidgetTemplateState songWidget, _ButtonsWidgetState _) => songWidget._keyBar.open(),
        // Przytrzymanie — z powrotem do zapisanej tonacji.
        onLongPress: (BuildContext context, SongWidgetTemplateState songWidget, _ButtonsWidgetState _) => songWidget._transposeTo(context, 0),
        show: (BuildContext context, SongWidgetTemplateState songWidget, _ButtonsWidgetState _) => _ButtonsWidgetState._keyChangeable(context, songWidget),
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

  final GlobalKey<TextSizeBarSwitcherState> _sizeBarKey = GlobalKey();

  static const Key _keyBarSubtree = ValueKey<String>('keyBar');
  static const Key _buttonRowSubtree = ValueKey<String>('buttonRow');

  /// Czy tonację można zmienić i widać, na co: chwyty widoczne.
  static bool _keyChangeable(BuildContext context, SongWidgetTemplateState songWidget) =>
      songWidget._canChangeKey &&
      Provider.of<ShowChordsProvider>(context).showChords;

  late List<_ButtonData> buttonData;

  @override
  void initState() {
    buttonData = getButtonData();
    super.initState();
  }

  void _closeSizeBar() => _sizeBarKey.currentState?.close();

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

    final bool keyChangeable = _keyChangeable(context, fragmentState);
    final AutoHideBarController keyBar = fragmentState._keyBar;
    final Widget keyBarOrButtons = ListenableBuilder(
      listenable: keyBar,
      // Bez widocznych chwytów — przyciski; po ich pokazaniu pasek wraca.
      builder: (BuildContext context, Widget? _) => BarSwitcher(
        child: keyBar.visible && keyChangeable?
        KeyedSubtree(
          key: _keyBarSubtree,
          child: Consumer<ChordShiftProvider>(
            builder: (BuildContext context, ChordShiftProvider _, Widget? _) => KeyBar(
              chords: KeyBar.keyChordsOf(fragmentState.song.content.chords),
              chordShift: fragmentState.song.state.chordShift,
              countdown: keyBar.countdown,
              showCountdown: keyBar.countdownVisible,
              onSelect: (int chordShift){
                fragmentState._transposeTo(context, chordShift);
                keyBar.restart();
              },
              onBrowse: keyBar.restart,
              onClose: keyBar.close,
            ),
          ),
        ):
        KeyedSubtree(key: _buttonRowSubtree, child: buttonWidget),
      ),
    );

    return TextSizeBarSwitcher(
      key: _sizeBarKey,
      pinching: widget.pinching,
      onMinus: fragmentState.onMinusTap==null?null:(BuildContext context){
        bool changedSize = TextSizeProvider.of(context).down();
        fragmentState.onMinusTap!(context, changedSize);
        return changedSize;
      },
      onPlus: fragmentState.onPlusTap==null?null:(BuildContext context){
        bool changedSize = TextSizeProvider.of(context).up(
            fragmentState.song,
            chordsVisible: fragmentState.showChords,
            textScaler: MediaQuery.textScalerOf(context)
        );
        fragmentState.onPlusTap!(context, changedSize);
        return changedSize;
      },
      onMinusAndPlus: fragmentState.onMinusAndPlusTap,
      buttons: keyBarOrButtons,
    );
  }

}
