import 'package:flutter/material.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:harcapp_core/comm_classes/app_text_style.dart';
import 'package:harcapp_core/comm_classes/color_pack.dart';
import 'package:harcapp_core/comm_widgets/app_button.dart';
import 'package:harcapp_core/comm_widgets/app_toast.dart';

import '../model/instrument.dart';

/// Switches the instrument the chords are shown and played for: an icon
/// captioned with the [value]'s name; a tap moves to the next one.
class InstrumentButton extends StatelessWidget {
  final InstrumentType value;
  final ValueChanged<InstrumentType> onChanged;

  /// Room around the button: by default as at the end of an app bar.
  final EdgeInsetsGeometry padding;

  const InstrumentButton({
    required this.value,
    required this.onChanged,
    this.padding = const EdgeInsets.only(left: 8, right: 16),
    super.key,
  });

  void _next(BuildContext context) {
    final instrument = value.next;
    onChanged(instrument);
    // Whichever way it changes, say what it changed to.
    showAppToast(
      context,
      text:
          'Chwyty do <b>${instrument.displayNameGenitive.toLowerCase()}</b>',
    );
  }

  // Like the buttons next to it (the same size and splash), the icon at the
  // centre; the caption is a badge over the tip of the icon, so it takes no
  // room of its own. The space around is outside the ink well.
  @override
  Widget build(BuildContext context) => Padding(
    padding: padding,
    child: AppButton(
      onTap: () => _next(context),
      icon: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Icon(MdiIcons.guitarPickOutline, color: iconEnab_(context)),
          Positioned(
            left: -12,
            right: -12,
            bottom: -3,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1.5),
                decoration: BoxDecoration(
                  color: iconEnab_(context),
                  borderRadius: BorderRadius.circular(3),
                ),
                child: Text(
                  value.shortLabel,
                  maxLines: 1,
                  style: AppTextStyle(
                    fontSize: 7.5,
                    fontWeight: weightBold,
                    color: cardEnab_(context),
                    height: 1,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
