part of '../song_widget_template.dart';

class _ContentWidget extends StatelessWidget{

  /// Przejście między widokami chwytów (nad sylabami ↔ w kolumnie obok).
  static const Duration _viewSwitchDuration = Duration(milliseconds: 300);

  static const double vertMargVal = SimpleButton.defMargVal;
  static const double vertPaddVal = SimpleButton.defPaddVal;

  final SongWidgetTemplateState parent;
  final ScrollController scrollController;
  final GlobalKey contentCardsKey;
  final GlobalKey scrollviewKey;
  /// Na słowach — od ich lewego brzegu liczone jest szczypanie.
  final GlobalKey lyricsKey;
  /// To samo w widoku z chwytami nad sylabami.
  final GlobalKey inlineLyricsKey;

  DisplayedSong get song => parent.song;
  SongBookSettingsTemplate get settings => parent.settings;

  String get text => song.content.text;
  String get chords => song.chords;
  String get lineNum => song.content.lineNumStr;

  const _ContentWidget(this.parent, this.scrollController, this.contentCardsKey, this.scrollviewKey, {required this.lyricsKey, required this.inlineLyricsKey, Key? key}):super(key: key);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) => OrientationBuilder(
          builder: (BuildContext context, Orientation orientation) {

            return Consumer3<TextSizeProvider, ShowChordsProvider, ChordsTrailingProvider>(
                builder: (context, textSizeProv, showChordsProv, chordsTrailProv, _){

                  // Inny widok — inna szerokość do zmieszczenia.
                  final ChordsView chordsView = Provider.of<ChordsViewProvider>(context).view;
                  if(textSizeProv.chordsView != chordsView){
                    textSizeProv.chordsView = chordsView;
                    textSizeProv.forgetSizes();
                  }

                  textSizeProv.tryInit(
                      song, constraints.maxWidth,
                      chordsVisible: showChordsProv.showChords
                  );

                  // Format `inline` z chwytami: chwyty nad sylabami, w tekście,
                  // bez osobnej kolumny (chyba że wybrany widok z kolumną).
                  final bool inlineChords = showChordsProv.showChords && chordsView == ChordsView.inline && song.content.inlineParts != null;

                  Widget chordsWidget = Builder(
                      builder: (context){

                        if(!showChordsProv.showChords || inlineChords)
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
                            onTap: parent._chordTapTransposes? () => parent._transposeBy(context, 1): null,
                            onLongPress: parent._chordTapTransposes? () => parent._transposeBy(context, -1): null,
                        );

                      }
                  );

                  final TextStyle numStyle = TextSizeProvider.songTextStyle(
                    min(textSizeProv.value, Dimen.textSizeTiny),
                    color: hintEnab_(context),
                    height: textSizeProv.value<Dimen.textSizeTiny?
                      TextSizeProvider.songLineHeight:
                      TextSizeProvider.songLineHeight*(textSizeProv.value / Dimen.textSizeTiny),
                  );

                  Widget numWidget = Text(
                    lineNum,
                    textAlign: TextAlign.end,
                    style: numStyle,
                  );

                  bool chordsTrailing = settings.chordsTrailing;
                  // bool numTrailing = settings.chordsTrailing || !settings.showChords;

                  return AnimatedSize(
                    duration: _viewSwitchDuration,
                    curve: Curves.easeInOut,
                    alignment: Alignment.topCenter,
                    child: AnimatedSwitcher(
                      duration: _viewSwitchDuration,
                      // Oba widoki od góry, nie wyśrodkowane, w czasie przenikania.
                      layoutBuilder: (current, previous) => Stack(
                        alignment: Alignment.topCenter,
                        children: [...previous, if(current != null) current],
                      ),
                      child: KeyedSubtree(
                        key: ValueKey(inlineChords),
                        child: Row(
                    mainAxisSize: MainAxisSize.max,
                    children: <Widget>[

                      if(!chordsTrailing) chordsWidget,

                      Expanded(
                        child: SimpleButton(
                            margin: EdgeInsets.all(SimpleButton.defMargVal),
                            padding: EdgeInsets.all(SimpleButton.defPaddVal),
                            child: inlineChords?
                            Consumer<ChordShiftProvider>(
                              builder: (context, _, __) => InlineSongText(
                                song.content,
                                song.state.chordShift,
                                key: inlineLyricsKey,
                                textStyle: TextSizeProvider.songTextStyle(
                                  textSizeProv.value,
                                  color: textEnab_(context),
                                ),
                                numStyle: numStyle,
                                lighterColor: Color.lerp(textEnab_(context), hintEnab_(context), .55)!,
                                onChordsTap: parent._chordTapTransposes? () => parent._transposeBy(context, 1): null,
                                onChordsLongPress: parent._chordTapTransposes? () => parent._transposeBy(context, -1): null,
                              ),
                            ):
                            Row(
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
                            onLongPress: () => _startAutoscroll(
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
                  ),
                      ),
                    ),
                  );
                }
            );
          }));

}
