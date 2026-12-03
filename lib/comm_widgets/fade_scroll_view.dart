import 'package:flutter/widgets.dart';
import 'package:harcapp_core/comm_classes/color_pack.dart';

import 'scroll_edge_fade.dart';

/// A scroll view whose edges fade into [background] where there is more to
/// scroll to. See [ScrollEdgeFade], which does it for any scrollable.
class FadeScrollView extends StatelessWidget {
  final Axis scrollDirection;
  final Clip clipBehavior;
  final bool reverse;
  final Color? background;
  final EdgeInsetsGeometry? padding;
  final Widget? child;
  final ScrollController? controller;
  final ScrollPhysics? physics;

  const FadeScrollView({
    this.scrollDirection = Axis.vertical,
    this.clipBehavior = Clip.none,
    this.reverse = false,
    this.background,
    this.padding,
    this.child,
    this.controller,
    this.physics,
  });

  @override
  Widget build(BuildContext context) => ScrollEdgeFade(
    color: background ?? background_(context),
    axis: scrollDirection,
    extent: 36,
    clipBehavior: clipBehavior,
    child: SingleChildScrollView(
      scrollDirection: scrollDirection,
      clipBehavior: clipBehavior,
      reverse: reverse,
      padding: padding,
      controller: controller,
      physics: physics,
      child: child,
    ),
  );
}
