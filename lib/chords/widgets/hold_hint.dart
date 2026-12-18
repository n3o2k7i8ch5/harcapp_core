import 'package:flutter/widgets.dart';
import 'package:harcapp_core/comm_widgets/app_toast.dart';

bool _holdHintShown = false;

/// Mówi, że stuknięcie gra cały akord, a tylko przytrzymanie szarpie jego
/// struny; raz na uruchomienie aplikacji. Gdy [top], u góry ekranu (dół jest
/// zajęty).
void showHoldHint(BuildContext context, {bool top = false}) {
  if (_holdHintShown) return;
  _holdHintShown = true;
  showAppToast(
    context,
    text: 'Przytrzymaj, żeby zagrać po strunie',
    bottom: !top,
    topPadding: top ? MediaQuery.paddingOf(context).top + 12 : null,
    bottomPadding: top ? 0 : null,
  );
}

/// Podpowiedź o przytrzymaniu na górze ekranu.
void showHoldHintOnTop(BuildContext context) => showHoldHint(context, top: true);
