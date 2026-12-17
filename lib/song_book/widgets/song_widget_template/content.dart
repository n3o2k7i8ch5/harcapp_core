part of '../song_widget_template.dart';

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
