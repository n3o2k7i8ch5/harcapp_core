import 'package:flutter/material.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:harcapp_core/comm_classes/app_text_style.dart';
import 'package:harcapp_core/comm_classes/color_pack.dart';
import 'package:harcapp_core/comm_widgets/app_button.dart';
import 'package:harcapp_core/comm_widgets/dialog/route.dart';
import 'package:harcapp_core/values/dimen.dart';

import '../finger_dot.dart';
import 'dialog_card.dart';

/// An "i" in a circle that tells what the numbers on the fretboard mean: by
/// default in a dialog of its own, or by [onTap] when the caller shows the
/// explanation itself (see [FingersInfoCard]).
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

/// Explains the numbers of a chord diagram in a dialog of its own.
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

/// The explanation itself: the fingers in the dots, the frets under the
/// strings; [onBack] leaves it.
class FingersInfoCard extends StatelessWidget {
  final VoidCallback onBack;

  const FingersInfoCard({required this.onBack, super.key});

  @override
  Widget build(BuildContext context) => DialogCard(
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
