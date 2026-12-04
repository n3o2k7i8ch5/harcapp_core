import 'package:flutter/widgets.dart';
import 'package:harcapp_core/comm_widgets/app_toast.dart';

bool _holdHintShown = false;

/// Tells that a tap plays the whole chord and only a hold picks its strings;
/// once per run of the app. At the [top] of the screen where the bottom is
/// taken.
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

/// The hold hint at the top of the screen.
void showHoldHintOnTop(BuildContext context) => showHoldHint(context, top: true);

/// Tells that a sound could not play, and why.
void showSoundError(BuildContext context, String reason) =>
    showAppToast(context, text: 'Nie udało się zagrać dźwięku: $reason');
