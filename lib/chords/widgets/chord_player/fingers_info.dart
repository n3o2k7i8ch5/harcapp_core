import 'package:flutter/material.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:harcapp_core/comm_classes/app_text_style.dart';
import 'package:harcapp_core/comm_classes/color_pack.dart';
import 'package:harcapp_core/comm_widgets/app_button.dart';
import 'package:harcapp_core/comm_widgets/dialog/route.dart';
import 'package:harcapp_core/values/dimen.dart';

import '../finger_dot.dart';
import 'chord_card.dart';

/// „i” w kółku, które mówi, co znaczą numery na gryfie: domyślnie
/// we własnym dialogu, albo przez [onTap], gdy wywołujący sam pokazuje
/// objaśnienie (zob. [FingersInfoCard]).
class FingersInfoButton extends StatelessWidget {
  final VoidCallback? onTap;

  const FingersInfoButton({this.onTap, super.key});

  @override
  Widget build(BuildContext context) => AppButton(
    tooltip: 'Co znaczą cyfry?',
    icon: Icon(MdiIcons.informationOutline),
    onTap: onTap ?? () => showFingersInfo(context),
  );
}

/// Objaśnia numery diagramu akordu we własnym dialogu.
Future<void> showFingersInfo(BuildContext context) => openDialogRoute(
  context: context,
  builder:
      (context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(Dimen.sideMarg),
          child: FingersInfoCard(onBack: () => Navigator.pop(context)),
        ),
      ),
);

/// Samo objaśnienie: palce w kropkach, progi pod
/// strunami; [onBack] z niego wychodzi.
class FingersInfoCard extends StatelessWidget {
  final VoidCallback onBack;

  const FingersInfoCard({required this.onBack, super.key});

  @override
  Widget build(BuildContext context) => ChordCard(
    title: 'Którym palcem?',
    leading: AppButton(icon: Icon(MdiIcons.arrowLeft), onTap: onBack),
    crossAxisAlignment: CrossAxisAlignment.start,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(
        Dimen.sideMarg,
        0,
        Dimen.sideMarg,
        Dimen.sideMarg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _row(context, '1', 'wskazujący'),
          _row(context, '2', 'środkowy'),
          _row(context, '3', 'serdeczny'),
          _row(context, '4', 'mały'),
          const SizedBox(height: Dimen.defMarg),
          Text(
            'Cyfry pod strunami to numery progów, od których zaczyna się diagram.',
            style: AppTextStyle(
              fontSize: Dimen.textSizeNormal,
              color: hintEnab_(context),
            ),
          ),
        ],
      ),
    ),
  );
}

Widget _row(BuildContext context, String number, String label) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 4),
  child: Row(
    children: [
      FingerDot(32, color: FingerDot.fingerColor, text: number),
      const SizedBox(width: Dimen.sideMarg),
      Expanded(
        child: Text(
          label,
          style: AppTextStyle(
            fontSize: Dimen.textSizeNormal,
            color: textEnab_(context),
          ),
        ),
      ),
    ],
  ),
);
