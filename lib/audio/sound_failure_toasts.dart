import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:harcapp_core/comm_widgets/app_toast.dart';

import 'sample_player.dart';

/// Shows a toast for each sound that cannot play (see
/// [SamplePlayer.failures]), whatever played it: put it once at the root of
/// the app. When sound does not work at all, every touch fails: one toast
/// stands for all that follow it for a while.
class SoundFailureToasts extends StatefulWidget {
  static const String defaultMessage = 'Nie udało się zagrać dźwięku';

  /// How long after a toast the next failures are not shown.
  static const Duration quiet = Duration(seconds: 5);

  /// Whose failures; the app's sample player by default.
  final SamplePlayer? player;
  final Widget child;

  const SoundFailureToasts({required this.child, this.player, super.key});

  @override
  State<SoundFailureToasts> createState() => _SoundFailureToastsState();
}

class _SoundFailureToastsState extends State<SoundFailureToasts> {
  StreamSubscription<SoundFailure>? _failures;
  Timer? _quiet;

  SamplePlayer get _player => widget.player ?? SamplePlayer.instance;

  @override
  void initState() {
    super.initState();
    _failures = _player.failures.listen(_show);
  }

  @override
  void didUpdateWidget(SoundFailureToasts oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.player == widget.player) return;
    _failures?.cancel();
    _failures = _player.failures.listen(_show);
  }

  @override
  void dispose() {
    _failures?.cancel();
    _quiet?.cancel();
    super.dispose();
  }

  void _show(SoundFailure failure) {
    if (!mounted || (_quiet?.isActive ?? false)) return;
    _quiet = Timer(SoundFailureToasts.quiet, () {});
    final message = failure.message ?? SoundFailureToasts.defaultMessage;
    showAppToast(context, text: '$message: ${failure.reason}');
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
