import 'package:flutter/material.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:harcapp_core/comm_classes/app_text_style.dart';
import 'package:harcapp_core/comm_classes/color_pack.dart';
import 'package:harcapp_core/values/dimen.dart';

/// Image described by a single string: a network URL or an asset path
/// prefixed with `asset:`. Raster images and `.svg` files are both supported.
class SrcImage extends StatelessWidget{

  static const String assetPrefix = 'asset:';

  final String src;
  final BoxFit? fit;

  /// Width of an `.svg` asset. Unlike raster images, SVGs have no pixel size,
  /// so inline ones are usually stretched to the available width.
  final double? svgAssetWidth;

  const SrcImage(this.src, {this.fit, this.svgAssetWidth, super.key});

  bool get _isAsset => src.startsWith(assetPrefix);
  String get _path => _isAsset ? src.substring(assetPrefix.length) : src;
  bool get _isSvg => _path.endsWith('.svg');

  @override
  Widget build(BuildContext context){

    if(_isSvg)
      return _isAsset
          ? SvgPicture.asset(_path, fit: fit ?? BoxFit.contain, width: svgAssetWidth)
          : SvgPicture.network(_path, fit: fit ?? BoxFit.contain, placeholderBuilder: _loader);

    if(_isAsset)
      return Image.asset(_path, fit: fit);

    return Image.network(
      _path,
      fit: fit,
      loadingBuilder: (context, child, progress) => progress == null ? child : _loader(context),
      errorBuilder: (context, _, __) => _error(context),
    );

  }

  static Widget _loader(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(Dimen.sideMarg),
      child: SpinKitChasingDots(
        size: 64.0,
        color: iconEnab_(context),
      ),
    ),
  );

  static Widget _error(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(Dimen.sideMarg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(MdiIcons.imageBrokenVariant, size: 48.0, color: iconDisab_(context)),
          const SizedBox(height: Dimen.iconMarg),
          Text(
            'Błąd ładowania obrazka',
            style: AppTextStyle(color: iconDisab_(context)),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ),
  );

}
