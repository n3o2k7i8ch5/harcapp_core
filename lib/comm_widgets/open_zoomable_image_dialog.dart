import 'package:flutter/material.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:harcapp_core/comm_classes/app_text_style.dart';
import 'package:harcapp_core/comm_classes/color_pack.dart';
import 'package:harcapp_core/comm_classes/common.dart';
import 'package:harcapp_core/comm_widgets/app_bar.dart';
import 'package:harcapp_core/comm_widgets/app_button.dart';
import 'package:harcapp_core/comm_widgets/app_card.dart';
import 'package:harcapp_core/comm_widgets/dialog/route.dart';
import 'package:harcapp_core/comm_widgets/src_image.dart';
import 'package:harcapp_core/values/dimen.dart';

/// Opens [src] in a dialog where the image can be pinch-zoomed, panned
/// (mouse wheel and drag on desktop/web) and double-tapped to zoom in/out.
///
/// [src] is either a network URL or an asset path prefixed with `asset:`.
/// Both raster images and `.svg` files are supported. Network images also get
/// an "open in browser" action.
Future<void> openZoomableImageDialog(
    BuildContext context,
    String src,
    {
      String? title,
      double? maxWidth,
    }
) => openDialogRoute(
  context: context,
  builder: (context) => ZoomableImageDialog(src, title: title, maxWidth: maxWidth),
);

class ZoomableImageDialog extends StatefulWidget{

  static const double minScale = 1.0;
  static const double maxScale = 8.0;
  static const double doubleTapScale = 2.5;

  final String src;
  final String? title;
  final double? maxWidth;

  const ZoomableImageDialog(this.src, {this.title, this.maxWidth, super.key});

  @override
  State<ZoomableImageDialog> createState() => _ZoomableImageDialogState();

}

class _ZoomableImageDialogState extends State<ZoomableImageDialog> with SingleTickerProviderStateMixin{

  late final TransformationController _transformation;
  late final AnimationController _animation;
  Animation<Matrix4>? _matrixAnimation;

  Offset _doubleTapPosition = Offset.zero;
  bool _zoomed = false;

  @override
  void initState() {
    super.initState();
    _transformation = TransformationController()..addListener(_onTransformChanged);
    _animation = AnimationController(vsync: this, duration: const Duration(milliseconds: 220))
      ..addListener(() {
        final animation = _matrixAnimation;
        if(animation != null) _transformation.value = animation.value;
      });
  }

  @override
  void dispose() {
    _animation.dispose();
    _transformation.dispose();
    super.dispose();
  }

  void _onTransformChanged(){
    final bool zoomed = _transformation.value.getMaxScaleOnAxis() > ZoomableImageDialog.minScale + 0.01;
    if(zoomed != _zoomed) setState(() => _zoomed = zoomed);
  }

  void _animateTo(Matrix4 target){
    _matrixAnimation = Matrix4Tween(begin: _transformation.value, end: target).animate(
        CurvedAnimation(parent: _animation, curve: Curves.easeInOut)
    );
    _animation.forward(from: 0);
  }

  void _resetZoom() => _animateTo(Matrix4.identity());

  void _toggleZoom(){
    if(_zoomed){
      _resetZoom();
      return;
    }
    // Zoom in around the tapped point, so it stays under the finger.
    const double s = ZoomableImageDialog.doubleTapScale;
    _animateTo(
        Matrix4.identity()
          ..translateByDouble(-_doubleTapPosition.dx * (s - 1), -_doubleTapPosition.dy * (s - 1), 0, 1)
          ..scaleByDouble(s, s, 1, 1)
    );
  }

  @override
  Widget build(BuildContext context){

    Widget card = Padding(
      padding: const EdgeInsets.all(Dimen.sideMarg),
      child: Material(
        color: background_(context),
        clipBehavior: Clip.hardEdge,
        borderRadius: BorderRadius.circular(AppCard.bigRadius),
        elevation: AppCard.bigElevation,
        child: Column(
          children: [

            AppBarX(
              primary: false,
              titleWidget: widget.title == null ? null : Text(
                widget.title!,
                style: AppTextStyle(color: iconEnab_(context)),
              ),
              iconTheme: IconThemeData(color: iconEnab_(context)),
              actions: [
                if(!widget.src.startsWith(SrcImage.assetPrefix))
                  AppButton(
                    icon: Icon(MdiIcons.openInNew),
                    tooltip: 'Otwórz w przeglądarce',
                    onTap: () => launchURL(widget.src),
                  ),
                if(_zoomed)
                  AppButton(
                    icon: Icon(MdiIcons.fitToScreenOutline),
                    tooltip: 'Dopasuj do ekranu',
                    onTap: _resetZoom,
                  ),
              ],
            ),

            Expanded(
              child: ClipRect(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onDoubleTapDown: (details) => _doubleTapPosition = details.localPosition,
                  onDoubleTap: _toggleZoom,
                  child: InteractiveViewer(
                    transformationController: _transformation,
                    minScale: ZoomableImageDialog.minScale,
                    maxScale: ZoomableImageDialog.maxScale,
                    child: SizedBox.expand(
                      child: SrcImage(widget.src),
                    ),
                  ),
                ),
              ),
            ),

          ],
        ),
      ),
    );

    if(widget.maxWidth != null)
      card = ConstrainedBox(
        constraints: BoxConstraints(maxWidth: widget.maxWidth!),
        child: card,
      );

    return SafeArea(child: Center(child: card));

  }

}
