import 'package:flutter/material.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:harcapp_core/comm_classes/app_text_style.dart';
import 'package:harcapp_core/comm_classes/color_pack.dart';
import 'package:harcapp_core/comm_widgets/app_toast.dart';

import '../model/instrument.dart';

/// Height reserved for the caption, and mirrored above the icon so the icon
/// itself sits at the centre, level with the buttons next to it.
const double _captionHeight = 12;

/// Switches the instrument the chords are shown and played for: an icon
/// captioned with the [value]'s name; a tap moves to the next one.
class InstrumentButton extends StatelessWidget {
  final InstrumentType value;
  final ValueChanged<InstrumentType> onChanged;

  const InstrumentButton({
    required this.value,
    required this.onChanged,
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

  // The space around the button is outside the ink well, so the splash is
  // centred on the icon and not on the padding.
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 8, right: 16),
    child: InkResponse(
      onTap: () => _next(context),
      radius: 28,
      child: SizedBox(
        width: 52,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: _captionHeight),
            Icon(
              MdiIcons.guitarPickOutline,
              size: 24,
              color: iconEnab_(context),
            ),
            SizedBox(
              height: _captionHeight,
              child: Center(
                child: Text(
                  value.shortLabel,
                  maxLines: 1,
                  style: AppTextStyle(
                    fontSize: 9,
                    fontWeight: weightBold,
                    color: iconEnab_(context),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
