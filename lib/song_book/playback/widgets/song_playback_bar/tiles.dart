part of '../song_playback_bar.dart';

// --- kafelek podglądu ---

/// Kafelek, który nic nie gra: ikona rodzaju, nazwa i jeden przycisk —
/// otwórz źródło poza aplikacją.
class _PreviewTile extends StatelessWidget {

  final PlaybackSource source;
  final bool wrapped;

  const _PreviewTile({required this.source, required this.wrapped});

  @override
  Widget build(BuildContext context) {
    final (String label, bool italic) = _labelOf(source);
    final String? url = source.externalUrl;

    return _TileLayout(
      wrapped: wrapped,
      leading: SizedBox(
        width: Dimen.iconFootprint,
        height: Dimen.iconFootprint,
        child: Center(
          child: Icon(
            // Konturowe „play” zamiast logo — MDI wycofało `youtube`, a taki
            // sam zamiennik nosi przycisk w rzędzie ikon.
            source.isYoutube ? MdiIcons.playCircleOutline : MdiIcons.musicNote,
            color: iconEnab_(context),
          ),
        ),
      ),
      label: AppText(italic ? '<i>$label</i>' : label),
      actions: [
        AppButton(
          icon: Icon(MdiIcons.openInNew),
          onTap: url == null ? null : () => launchURL(url),
        ),
      ],
    );
  }

}

// --- kafelek jednego źródła ---

/// Jeden kafelek — nagranie mp3 albo film. Różnią się tylko nazwą, menu pod
/// przytrzymaniem i tym, że film musi mieć gdzieś zamontowany WebView; całe
/// sterowanie idzie przez [PlaybackSession] i jest identyczne.
class _SourceTile extends StatelessWidget {

  final PlaybackSource source;
  final bool wrapped;

  const _SourceTile({required this.source, required this.wrapped});

  PlaybackSession? get _session => _playback.sessionFor(source);

  Future<void> _onPlayTap(BuildContext context) async {
    final PlaybackSession? session = _session;

    switch (session?.phase) {
      case PlaybackPhase.loading:
        return;

      case PlaybackPhase.ready:
        await session!.toggle();
        return;

      // Nic nie gra albo padło — startujemy (od zera).
      default:
        if (!await isNetworkAvailable()) {
          if (context.mounted) showAppToast(context, text: noInternetMessage);
          return;
        }
        await _playback.play(source);
        // Film zgłasza błąd dopiero po chwili i sam pokaże ostrzeżenie; mp3
        // wywraca się od razu, więc tu od razu mówimy dlaczego.
        if (_session?.phase == PlaybackPhase.error && context.mounted)
          showAppToast(context, text: noInternetMessage);
    }
  }

  void _step(BuildContext context, Duration delta, bool repeating) {
    _session?.seekRelative(delta);
    if (repeating) return;
    showAppToast(
      context,
      text: '${delta.isNegative ? '-' : '+'}${delta.abs().inSeconds} sekundy',
      duration: _kToast,
    );
  }

  /// Po serii kroków liczy się już nie krok, tylko miejsce, w którym się stanęło.
  void _showLanding(BuildContext context) {
    final PlaybackSession? session = _session;
    if (session == null) return;
    showAppToast(
      context,
      text: _timeString(session.position.value),
      duration: _kToast,
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([_playback, _session]),
    builder: (context, _) {

      final PlaybackSession? session = _session;
      final bool ready = session?.ready ?? false;
      final (String label, bool italic) = _labelOf(source);

      // Mp3 gra poza drzewem widgetów; film nie — WebView to natywny widok,
      // który musi być zamontowany, żeby cokolwiek leciało.
      final yt.YoutubePlayerController? ytController =
          session is YoutubePlaybackSession ? session.controller : null;

      return Stack(
        clipBehavior: Clip.none,
        children: [

          _TileLayout(
            wrapped: wrapped,

            background: session == null ? null : _ProgressFill(session: session, wrapped: wrapped),

            leading: _PlayControl(
              phase: session?.phase ?? PlaybackPhase.idle,
              playing: session?.playing ?? false,
              onTap: () => _onPlayTap(context),
            ),

            label: source.isYoutube
                // Przytrzymanie na nazwie, a nie na całym kafelku: strzałki
                // przewijania łapią przytrzymanie po swojemu (surowym
                // `Listener`-em, poza areną gestów), więc na nich oba
                // zadziałałyby naraz.
                ? GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onLongPressStart: (details) =>
                        _showYoutubeOptions(context, source.song, details.globalPosition),
                    child: AppText(label),
                  )
                : AppText(italic ? '<i>$label</i>' : label),

            actions: [

              _FadingAction(
                visible: ready,
                child: _HoldRepeatButton(
                  icon: Icon(MdiIcons.rewind),
                  enabled: ready,
                  onStep: (repeating) => _step(context, -_kSeekStep, repeating),
                  onHoldEnd: () => _showLanding(context),
                ),
              ),

              _FadingAction(
                visible: ready,
                child: _HoldRepeatButton(
                  icon: Icon(MdiIcons.fastForward),
                  enabled: ready,
                  onStep: (repeating) => _step(context, _kSeekStep, repeating),
                  onHoldEnd: () => _showLanding(context),
                ),
              ),

              ..._autoplayActions(context),

            ],
          ),

          // WebView to natywny platform view: rysuje się nad warstwami Fluttera
          // i nie słucha żadnego przycinania, więc ani `Opacity`, ani przykrycie
          // czymkolwiek w `Stack` go nie schowa. Jedyne, co działa, to wynieść go
          // poza ekran — `Offstage` odpada, bo odpięty widok przestaje grać.
          //
          // W górę, nie w bok: kafelek siedzi w `PageView` przewijanym poziomo,
          // więc cokolwiek zaparkowane z boku wjeżdża na ekran przy przewijaniu.
          // Nad paskiem jest góra strony, powyżej której przewinąć się nie da.
          if (ytController != null)
            Positioned(
              left: 0,
              top: -_kHiddenPlayerOffset,
              width: _kHiddenPlayerSize,
              height: _kHiddenPlayerSize,
              child: yt.YoutubePlayer(controller: ytController),
            ),

        ],
      );
    },
  );

}

/// Układ kafelka: z lewej ▶, potem nazwa, a przyciski albo obok niej, albo
/// — gdy się nie mieszczą — linijkę niżej, do prawej.
class _TileLayout extends StatelessWidget {

  final Widget leading;
  final Widget label;
  final List<Widget> actions;
  final bool wrapped;
  final Widget? background;

  const _TileLayout({
    required this.leading,
    required this.label,
    required this.actions,
    required this.wrapped,
    this.background,
  });

  @override
  Widget build(BuildContext context) => SizedBox(
    height: SongPlaybackBar.rowsHeight(wrapped),
    child: Stack(
      children: [

        if (background != null) background!,

        Column(
          mainAxisSize: MainAxisSize.min,
          children: [

            SizedBox(
              height: SongPlaybackBar.rowHeight,
              child: Row(
                children: [
                  leading,
                  Expanded(child: label),

                  // Przy zawinięciu przyciski zwijają się do zera obok napisu
                  // — nie chowają się „na zapas”, tylko oddają miejsce.
                  AnimatedSize(
                    duration: _kAnim,
                    curve: Curves.easeOutQuad,
                    child: wrapped
                        ? const SizedBox.shrink()
                        : Row(mainAxisSize: MainAxisSize.min, children: actions),
                  ),
                ],
              ),
            ),

            // ...i wjeżdżają na dole, do prawej, razem z rozsuwaniem paska.
            AnimatedOpacity(
              opacity: wrapped ? 1 : 0,
              duration: _kAnim,
              child: SizedBox(
                height: wrapped ? SongPlaybackBar.rowHeight : 0,
                child: wrapped
                    ? Row(mainAxisAlignment: MainAxisAlignment.end, children: actions)
                    : null,
              ),
            ),

          ],
        ),

      ],
    ),
  );
}

/// Tło kafelka: przebyta część nagrania. Szerokość animowana, bo pozycja
/// przychodzi skokami — co odczyt z playera, a przy przewijaniu co krok.
class _ProgressFill extends StatelessWidget {

  final PlaybackSession session;
  final bool wrapped;

  const _ProgressFill({required this.session, required this.wrapped});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => ValueListenableBuilder<Duration>(
      valueListenable: session.position,
      builder: (context, position, _) {
        final Duration total = session.duration;
        if (total == Duration.zero) return const SizedBox.shrink();

        final double fraction = (position.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0);

        return Align(
          alignment: Alignment.topLeft,
          child: AnimatedContainer(
            duration: _kProgressAnim,
            curve: Curves.linear,
            color: backgroundIcon_(context),
            height: SongPlaybackBar.rowsHeight(wrapped),
            width: fraction * constraints.maxWidth,
          ),
        );
      },
    ),
  );
}
