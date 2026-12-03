import 'package:flutter/material.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:harcapp_core/comm_classes/app_text_style.dart';
import 'package:harcapp_core/comm_classes/color_pack.dart';
import 'package:harcapp_core/comm_widgets/app_toast.dart';
import 'package:harcapp_core/comm_widgets/instrument_type.dart';
import 'package:harcapp_core/song_book/providers.dart';
import 'package:provider/provider.dart';

/// Short, upper-case label of the instrument.
String _label(InstrumentType instrument) => switch (instrument) {
  InstrumentType.GUITAR => 'GITARA',
  InstrumentType.UKULELE => 'UKULELE',
  InstrumentType.MANDOLIN => 'MANDO',
};

/// Height reserved for the caption, and mirrored above the icon so the icon
/// itself sits at the centre, level with the buttons next to it.
const double _captionHeight = 12;

/// Switches the instrument the chords are shown and played for, in the whole
/// app (the same setting the song book uses). An icon captioned with the name
/// of the instrument; a tap moves to the next one.
class InstrumentButton extends StatelessWidget {
  const InstrumentButton({super.key});

  @override
  Widget build(BuildContext context) => Consumer<ChordsDrawTypeProvider>(
    // The space around the button is outside the ink well, so the splash is
    // centred on the icon and not on the padding.
    builder:
        (context, prov, child) => Padding(
          padding: const EdgeInsets.only(left: 8, right: 16),
          child: InkResponse(
            onTap: () {
              final instrument = prov.next();
              // Whichever way it changes, say what it changed to.
              showAppToast(
                context,
                text:
                    'Chwyty do <b>${instrument.nameDopelniacz.toLowerCase()}</b>',
              );
            },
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
                        _label(prov.chordsDrawType),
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
        ),
  );
}
