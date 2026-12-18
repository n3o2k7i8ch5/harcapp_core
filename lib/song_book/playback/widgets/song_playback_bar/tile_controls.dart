part of '../song_playback_bar.dart';

/// Lewy przycisk kafelka. Cztery stany, jeden rozmiar: dopóki nagranie się
/// wczytuje, w miejscu ▶ kręci się spinner, a gdy wczytywanie padnie —
/// zostaje ostrzeżenie, w które można stuknąć, żeby spróbować jeszcze raz.
class _PlayControl extends StatelessWidget {

  final PlaybackPhase phase;
  final bool playing;
  final VoidCallback onTap;

  const _PlayControl({required this.phase, required this.playing, required this.onTap});

  @override
  Widget build(BuildContext context) => switch (phase) {

    PlaybackPhase.error => AppButton(
      icon: Icon(MdiIcons.alertCircleOutline, color: Colors.red),
      onTap: onTap,
    ),

    PlaybackPhase.loading => SizedBox(
      width: Dimen.iconFootprint,
      height: Dimen.iconFootprint,
      child: Center(
        child: SpinKitChasingDots(size: Dimen.iconSize, color: iconEnab_(context)),
      ),
    ),

    _ => AppButton(
      icon: Icon(playing ? MdiIcons.pause : MdiIcons.play),
      onTap: onTap,
    ),

  };
}

/// Strzałki przewijania mają sens dopiero, gdy jest co przewijać. Zamiast
/// wyszarzonych przycisków — miejsce zwijane do zera, dopóki nagranie nie
/// ruszy; pomiar zawijania liczy je dopiero wtedy.
class _FadingAction extends StatelessWidget {

  final bool visible;
  final Widget child;

  const _FadingAction({required this.visible, required this.child});

  @override
  Widget build(BuildContext context) => AnimatedOpacity(
    opacity: visible ? 1 : 0,
    duration: _kAnim,
    child: AnimatedContainer(
      duration: _kAnim,
      curve: Curves.easeOutQuad,
      width: visible ? Dimen.iconFootprint : 0,
      child: ClipRect(
        child: OverflowBox(
          minWidth: 0,
          maxWidth: Dimen.iconFootprint,
          alignment: Alignment.centerRight,
          child: IgnorePointer(ignoring: !visible, child: child),
        ),
      ),
    ),
  );
}

/// Przycisk, który po przytrzymaniu powtarza swoje działanie.
///
/// `AppButton` wystawia tylko `onTap`, więc wciśnięcie łapiemy `Listener`-em
/// obok niego. `onTap` zostaje podpięty (pusty przebieg przy przytrzymaniu),
/// bo od jego obecności zależy kolor ikony i efekt dotknięcia.
class _HoldRepeatButton extends StatefulWidget {

  final Widget icon;
  final bool enabled;

  /// [repeating] mówi, czy to krok z przytrzymania — wtedy bez toastu, bo
  /// przy kilku na sekundę zasypałby ekran.
  final void Function(bool repeating) onStep;

  /// Palec puszczony po serii kroków. Dopiero teraz wiadomo, gdzie się
  /// wylądowało, więc dopiero teraz ma sens to pokazać.
  final VoidCallback? onHoldEnd;

  const _HoldRepeatButton({
    required this.icon,
    required this.enabled,
    required this.onStep,
    this.onHoldEnd,
  });

  @override
  State<_HoldRepeatButton> createState() => _HoldRepeatButtonState();
}

class _HoldRepeatButtonState extends State<_HoldRepeatButton> {

  Timer? _holdDelay;
  Timer? _repeat;

  /// Czy przytrzymanie zdążyło ruszyć — jeśli tak, puszczenie palca nie może
  /// dołożyć jeszcze jednego kroku „na tapnięcie”.
  bool _didRepeat = false;

  @override
  void dispose() {
    _stopTimers();
    super.dispose();
  }

  void _onDown(PointerDownEvent _) {
    if (!widget.enabled) return;
    _didRepeat = false;
    _holdDelay = Timer(_kHoldDelay, () {
      _repeat = Timer.periodic(_kHoldInterval, (_) {
        _didRepeat = true;
        widget.onStep(true);
      });
    });
  }

  void _stopTimers() {
    _holdDelay?.cancel();
    _holdDelay = null;
    _repeat?.cancel();
    _repeat = null;
  }

  void _onUp(PointerEvent _) {
    final bool wasRepeating = _repeat != null && _didRepeat;
    _stopTimers();
    if (wasRepeating) widget.onHoldEnd?.call();
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: _onDown,
    onPointerUp: _onUp,
    onPointerCancel: _onUp,
    child: AppButton(
      icon: widget.icon,
      onTap: widget.enabled
          ? () {
              if (_didRepeat) return;
              widget.onStep(false);
            }
          : null,
    ),
  );
}

/// Co się stanie po skończonym nagraniu — same ikony tego nie mówią
/// („pętla” w innych odtwarzaczach znaczy „powtarzaj listę”, a tu „następna
/// piosenka”), więc po każdym przełączeniu pokazujemy zdanie.
///
/// Losowanie ma znaczenie tylko przy „następnej”, więc przy wejściu w ten
/// tryb od razu mówimy, w jakiej kolejności.
String autoplayModeText(AutoplayMode mode, {required bool random}) => switch (mode) {
  AutoplayMode.one => 'Po nagraniu: koniec',
  AutoplayMode.next => random
      ? 'Po nagraniu: losowa piosenka'
      : 'Po nagraniu: następna piosenka',
  AutoplayMode.repeat => 'Po nagraniu: to samo od nowa',
};

/// Powtarzanie i losowość — wspólne dla obu źródeł, więc identyczne na
/// każdym kafelku.
List<Widget> _autoplayActions(BuildContext context) => [

  AppButton(
    icon: Icon(
      switch (_playback.autoplayMode) {
        AutoplayMode.one => MdiIcons.repeatOff,
        AutoplayMode.next => MdiIcons.repeat,
        AutoplayMode.repeat => MdiIcons.repeatOnce,
      },
      color: iconEnab_(context),
    ),
    onTap: () {
      final AutoplayMode mode = _playback.autoplayMode.cycled;
      _playback.autoplayMode = mode;
      showAppToast(
        context,
        text: autoplayModeText(mode, random: _playback.autoplayRandom),
        duration: _kToast,
      );
    },
  ),

  // Wyszarzony **i** martwy poza trybem „następna”: losowanie nie ma tam
  // czego losować, a klikalny przycisk, który nic nie robi, to zgadywanka.
  AppButton(
    icon: Icon(
      _playback.autoplayRandom ? MdiIcons.shuffle : MdiIcons.shuffleDisabled,
      color: _playback.autoplayMode == AutoplayMode.next ? iconEnab_(context) : iconDisab_(context),
    ),
    onTap: _playback.autoplayMode != AutoplayMode.next
        ? null
        : () {
            final bool random = !_playback.autoplayRandom;
            _playback.autoplayRandom = random;
            showAppToast(
              context,
              text: random ? 'Losowa kolejność' : 'Po kolei',
              duration: _kToast,
            );
          },
  ),

];
