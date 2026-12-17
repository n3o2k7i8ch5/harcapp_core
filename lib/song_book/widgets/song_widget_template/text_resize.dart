part of '../song_widget_template.dart';

class _TextResizeWidget extends StatelessWidget{

  final SongWidgetTemplateState fragmentState;
  final void Function()? onCloseTap;
  final void Function()? onResizeTap;

  const _TextResizeWidget(this.fragmentState, {this.onCloseTap, this.onResizeTap});

  @override
  Widget build(BuildContext context) => Row(
      mainAxisSize: MainAxisSize.max,
      children: [

        Padding(
            padding: EdgeInsets.all(Dimen.iconMarg),
            child: TextSizeIcon(color: iconDisab_(context))
        ),

        AppButton(icon: Icon(MdiIcons.formatFontSizeDecrease, color: iconEnab_(context)),
            onTap: fragmentState.onMinusTap==null?null:(){
              bool changedSize = TextSizeProvider.of(context).down();
              fragmentState.onMinusTap!(context, changedSize);
              onResizeTap?.call();
            }),
        AppButton(icon: Icon(MdiIcons.formatFontSizeIncrease, color: iconEnab_(context)),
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

        Expanded(child: Container()),

        AppButton(
          icon: Icon(MdiIcons.close),
          onTap: onCloseTap,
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
