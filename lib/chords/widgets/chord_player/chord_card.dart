import 'package:flutter/material.dart';
import 'package:harcapp_core/comm_classes/color_pack.dart';
import 'package:harcapp_core/comm_widgets/app_bar.dart';
import 'package:harcapp_core/comm_widgets/app_card.dart';
import 'package:harcapp_core/comm_widgets/smooth_size.dart';

/// The card of the chord views (the player, the explanation of the fingers):
/// a bar (with the optional [title], the way back and the [actions]) over
/// [child]. It grows and shrinks smoothly, as another instrument has other
/// diagram heights.
///
/// On its own (in a dialog) it is rounded, has the way back and grows from
/// its centre, as the dialog stays centred. [embedded] in another view it is
/// part of it: square, without the way back (the view has its own), growing
/// downwards.
class ChordCard extends StatelessWidget {
  final String? title;

  /// In place of the way back.
  final Widget? leading;
  final List<Widget> actions;
  final CrossAxisAlignment crossAxisAlignment;
  final bool embedded;
  final Widget child;

  const ChordCard({
    required this.child,
    this.title,
    this.leading,
    this.actions = const [],
    this.crossAxisAlignment = CrossAxisAlignment.center,
    this.embedded = false,
    super.key,
  });

  @override
  Widget build(BuildContext context) => Material(
    color: cardEnab_(context),
    borderRadius: BorderRadius.circular(embedded ? 0 : AppCard.bigRadius),
    clipBehavior: Clip.hardEdge,
    child: SmoothSize(
      alignment: embedded ? Alignment.topCenter : Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: crossAxisAlignment,
        children: [
          AppBarX(
            title: title,
            leading: leading,
            automaticallyImplyLeading: !embedded,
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
