import 'package:flutter/material.dart';
import 'package:harcapp_core/comm_classes/color_pack.dart';
import 'package:harcapp_core/comm_widgets/app_bar.dart';
import 'package:harcapp_core/comm_widgets/app_card.dart';
import 'package:harcapp_core/comm_widgets/smooth_size.dart';

/// The card of a chord dialog: a bar (with the optional [title], the way back
/// and the actions) over [child]. It grows and shrinks smoothly, as another
/// instrument has other diagram heights.
class DialogCard extends StatelessWidget {
  final String? title;
  final Widget? leading;

  /// Whether the bar has the way back (closing the route it is in) when
  /// there is no [leading]: not when the card sits inside another view.
  final bool withBack;
  final List<Widget> actions;
  final CrossAxisAlignment crossAxisAlignment;

  /// The rounding of the corners: none when it sits inside another view.
  final double radius;
  final Widget child;

  const DialogCard({
    required this.child,
    this.title,
    this.leading,
    this.withBack = true,
    this.actions = const [],
    this.crossAxisAlignment = CrossAxisAlignment.center,
    this.radius = AppCard.bigRadius,
    super.key,
  });

  @override
  Widget build(BuildContext context) => Material(
    color: cardEnab_(context),
    borderRadius: BorderRadius.circular(radius),
    clipBehavior: Clip.hardEdge,
    child: SmoothSize(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: crossAxisAlignment,
        children: [
          AppBarX(
            title: title,
            leading: leading,
            automaticallyImplyLeading: withBack,
            actions: actions,
            primary: false,
            backgroundColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
          ),
          child,
        ],
      ),
    ),
  );
}
