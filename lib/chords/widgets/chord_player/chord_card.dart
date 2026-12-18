import 'package:flutter/material.dart';
import 'package:harcapp_core/comm_classes/color_pack.dart';
import 'package:harcapp_core/comm_widgets/app_bar.dart';
import 'package:harcapp_core/comm_widgets/app_card.dart';
import 'package:harcapp_core/comm_widgets/smooth_size.dart';

/// Karta widoków akordów (odtwarzacz, objaśnienie palców): pasek
/// (z opcjonalnym [title], przyciskiem wstecz i [actions]) nad [child].
/// Płynnie rośnie i maleje, bo inny instrument ma inne wysokości diagramów.
///
/// Samodzielna (w dialogu) jest zaokrąglona, ma przycisk wstecz i rośnie od
/// środka, bo dialog zostaje wyśrodkowany. [embedded] w innym widoku jest
/// jego częścią: kanciasta, bez przycisku wstecz (widok ma własny), rosnąca
/// w dół.
class ChordCard extends StatelessWidget {
  final String? title;

  /// Zamiast przycisku wstecz.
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
