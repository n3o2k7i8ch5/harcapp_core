part of '../song_widget_template.dart';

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
