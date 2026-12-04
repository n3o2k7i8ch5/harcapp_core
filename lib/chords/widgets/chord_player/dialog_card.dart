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
  final List<Widget> actions;
  final CrossAxisAlignment crossAxisAlignment;
  final Widget child;

  const DialogCard({
    required this.child,
    this.title,
    this.leading,
    this.actions = const [],
    this.crossAxisAlignment = CrossAxisAlignment.center,
    super.key,
  });

  @override
  Widget build(BuildContext context) => Material(
    color: cardEnab_(context),
    borderRadius: BorderRadius.circular(AppCard.bigRadius),
    clipBehavior: Clip.hardEdge,
    child: SmoothSize(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: crossAxisAlignment,
        children: [
          AppBarX(
            title: title,
            leading: leading,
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
