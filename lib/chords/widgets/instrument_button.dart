import 'package:flutter/material.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:harcapp_core/comm_classes/app_text_style.dart';
import 'package:harcapp_core/comm_classes/color_pack.dart';
import 'package:harcapp_core/comm_widgets/app_button.dart';
import 'package:harcapp_core/comm_widgets/app_toast.dart';

import '../model/instrument.dart';

/// Przełącza instrument, dla którego pokazuje się i gra akordy: ikona
/// z podpisem nazwy [value]; stuknięcie przechodzi do następnego.
class InstrumentButton extends StatelessWidget {
  final InstrumentType value;
  final ValueChanged<InstrumentType> onChanged;

  /// Miejsce wokół przycisku: domyślnie jak na końcu paska aplikacji.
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
    // Niezależnie od kierunku zmiany, powiedz, na co się zmieniło.
    showAppToast(
      context,
      text:
          'Chwyty do <b>${instrument.displayNameGenitive.toLowerCase()}</b>',
    );
  }

  // Jak przyciski obok (ten sam rozmiar i efekt dotyku), ikona na
  // środku; podpis jest plakietką nad czubkiem ikony, więc nie zajmuje
  // własnego miejsca. Odstęp wokół leży poza obszarem efektu dotyku.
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
