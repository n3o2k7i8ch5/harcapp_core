/// Pasek z nagraniami i filmem piosenki, pod kartą tytułową.
///
/// Sliverem, bo na czas grania przykleja się do góry jak pasek z chwytami —
/// tylko wtedy, gdy ktoś faktycznie odpalił tu dźwięk (pauza się liczy, samo
/// otwarcie piosenki nie) i gdy pozwala na to ustawienie. Poza tym przewija
/// się jak zwykły kafelek.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:harcapp_core/comm_classes/app_text_style.dart';
import 'package:harcapp_core/comm_classes/color_pack.dart';
import 'package:harcapp_core/comm_classes/common.dart';
import 'package:harcapp_core/comm_classes/network.dart';
import 'package:harcapp_core/comm_widgets/app_button.dart';
import 'package:harcapp_core/comm_widgets/app_card.dart';
import 'package:harcapp_core/comm_widgets/app_text.dart';
import 'package:harcapp_core/comm_widgets/app_toast.dart';
import 'package:harcapp_core/song_book/settings.dart';
import 'package:harcapp_core/song_book/song_header.dart';
import 'package:harcapp_core/values/dimen.dart';
import 'package:harcapp_core/values/strings.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart' as yt;

import '../playback_controller.dart';
import '../playback_session.dart';
import '../playback_source.dart';
import '../song_audio.dart';

part 'song_playback_bar/tiles.dart';
part 'song_playback_bar/tile_controls.dart';
part 'song_playback_bar/youtube_options.dart';

/// Co pasek ma robić.
enum PlaybackBarMode {
  /// Nie ma go.
  hidden,

  /// Widać, co piosenka ma (nagrania, film), ale nic nie gra i nic nie
  /// dotyka kontrolera — tapnięcie otwiera źródło poza aplikacją. Dla
  /// edytora na stronie: sprawdzić, czy `yt_video_id` to właściwy film,
  /// bez robienia z edytora odtwarzacza.
  preview,

  /// Pełny odtwarzacz: ▶, przewijanie, powtarzanie, przyklejanie.
  interactive;

  bool get isShown => this != hidden;
  bool get isInteractive => this == interactive;
}

const Duration _kSeekStep = Duration(seconds: 2);

/// Dymki paska (krok przewijania, miejsce lądowania, tryb po nagraniu) —
/// zdanie do przeczytania w biegu, nie komunikat.
const Duration _kToast = Duration(seconds: 1);

/// Minimum, którego wymaga IFrame API YouTube'a. Player i tak jest poza
/// ekranem, więc nic nie kosztuje danie mu pełnego rozmiaru.
const double _kHiddenPlayerSize = 200;

/// Jak wysoko nad paskiem parkuje schowany player. Z zapasem — ma być poza
/// ekranem przy każdej wysokości i każdym motywie.
const double _kHiddenPlayerOffset = 2000;

/// Wspólny czas przenosin przycisków, rozsuwania paska i gaszenia cienia.
const Duration _kAnim = Duration(milliseconds: 250);

/// Po tylu milisekundach przytrzymania przewijanie rusza samo...
const Duration _kHoldDelay = Duration(milliseconds: 350);

/// ...i powtarza krok w takim rytmie.
const Duration _kHoldInterval = Duration(milliseconds: 150);

/// Pasek postępu dojeżdża do nowej pozycji zamiast do niej przeskakiwać.
/// Dłuższy niż [_kHoldInterval] celowo: kolejny krok przerywa poprzednią
/// animację w locie, więc przy przytrzymaniu pasek płynie, a nie miga.
const Duration _kProgressAnim = Duration(milliseconds: 250);

/// `m:ss` — tyle, ile potrzeba, żeby wiedzieć, gdzie się wylądowało.
String _timeString(Duration position) {
  final int seconds = position.inSeconds;
  return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}

SongbookPlaybackController get _playback => SongbookPlaybackController.instance;

// --- układ paska: które kafelki, ile rzędów ---

/// Nazwa na kafelku. Anonimowe nagranie idzie kursywą — i tak samo jest
/// mierzone, żeby zawijanie nie rozjechało się o szerokość pochyłych liter.
(String, bool italic) _labelOf(PlaybackSource source) => switch (source) {
  YoutubeSource() => ('YouTube', false),
  Mp3Source(audio: SongAudio(performer: final String performer)) => (performer, false),
  Mp3Source() => ('Anonimowe nagranie', true),
};

/// Szerokość napisu zależy tylko od jego treści, a pasek liczy ją przy każdej
/// przebudowie dla każdego kafelka — bez tego `TextPainter` mieliłby to samo
/// kilka razy na sekundę.
final Map<(String, bool), double> _labelWidths = {};

double _labelWidth(String label, bool italic) => _labelWidths.putIfAbsent(
  (label, italic),
  () => (TextPainter(
    text: TextSpan(
      text: label,
      style: italic ? AppTextStyle().copyWith(fontStyle: FontStyle.italic) : AppTextStyle(),
    ),
    maxLines: 1,
    textDirection: TextDirection.ltr,
  )..layout()).width,
);

/// Czy przyciski tego kafelka muszą zjechać linijkę niżej.
///
/// Liczone z faktycznej szerokości tekstu i liczby przycisków — bez progów
/// „na oko”. Strzałki przewijania dochodzą dopiero, gdy nagranie jest
/// wczytane; samo wciśnięcie ▶ nie wystarczy. W podglądzie jest jeden
/// przycisk: otwórz.
bool _tileWraps(PlaybackSource source, double maxWidth, PlaybackBarMode mode) {
  final (String label, bool italic) = _labelOf(source);

  final int buttons;
  if (!mode.isInteractive) {
    buttons = 1;
  } else {
    // Z prawej powtarzanie i losowanie, a w trakcie grania jeszcze dwie strzałki.
    final bool ready = _playback.sessionFor(source)?.ready ?? false;
    buttons = ready ? 4 : 2;
  }

  // Sam przycisk ▶ (albo ikona rodzaju) z lewej.
  final double needed = Dimen.iconFootprint + _labelWidth(label, italic) + buttons * Dimen.iconFootprint;

  return needed > maxWidth;
}

class SongPlaybackBar extends StatefulWidget {

  /// Wysokość jednego rzędu. Pasek bierze dwa, gdy przyciski się nie mieszczą.
  static const double rowHeight = Dimen.iconFootprint;

  static const EdgeInsets padding = EdgeInsets.symmetric(horizontal: Dimen.defMarg);

  /// Wysokość rzędów kafelka: jeden, a dwa, gdy przyciski zjechały niżej.
  static double rowsHeight(bool wrapped) => rowHeight * (wrapped ? 2 : 1);

  /// Wysokość całego paska: rzędy najwyższego kafelka plus margines.
  static double _barHeight(bool anyWraps) => rowsHeight(anyWraps) + padding.vertical;

  final SongHeader song;
  final PlaybackBarMode mode;
  final SongBookSettingsTemplate settings;

  /// Nagranie skończyło się w trybie „następna” — strona śpiewnika ma
  /// przeskoczyć dalej. Tylko ona zna swój `PageController`.
  final void Function(bool random)? onContinue;

  const SongPlaybackBar(
    this.song, {
    required this.settings,
    this.mode = PlaybackBarMode.interactive,
    this.onContinue,
    super.key,
  });

  /// Wysokość paska dla tej piosenki przy tej szerokości: najwyższy z kafelków,
  /// żeby pasek nie skakał przy przewijaniu między nimi.
  static double heightFor(SongHeader song, double viewportWidth) {
    final double maxWidth = viewportWidth - padding.horizontal;
    final bool anyWraps = playbackSourcesOf(song)
        .any((s) => _tileWraps(s, maxWidth, PlaybackBarMode.interactive));
    return _barHeight(anyWraps);
  }

  /// Ile góry ekranu zasłania przyklejony pasek tej piosenki — zero, gdy nic
  /// się nie przykleja.
  static double stickyExtent(SongHeader song, double viewportWidth, SongBookSettingsTemplate settings) =>
      isSticky(song, settings) ? heightFor(song, viewportWidth) : 0;

  static bool isSticky(SongHeader song, SongBookSettingsTemplate settings) =>
      settings.stickyPlaybackBar && _playback.isEngaged(song);

  @override
  State<SongPlaybackBar> createState() => _SongPlaybackBarState();

}

class _SongPlaybackBarState extends State<SongPlaybackBar> {

  SongHeader get song => widget.song;
  PlaybackBarMode get mode => widget.mode;

  late List<PlaybackSource> _sources = playbackSourcesOf(song);

  final PageController _pageController = PageController();

  /// Przejście między przyklejonym a przewijanym sliverem podmienia widget na
  /// inny typ, więc bez tego cała zawartość budowałaby się od zera — razem
  /// z pozycją `PageView` i WebView YouTube'a, w środku grania.
  final GlobalKey _bodyKey = GlobalKey();

  StreamSubscription<SongHeader>? _continueSub;

  /// `PageView` woła `onPageChanged` także bez przewinięcia — a pasek zmienia
  /// wysokość w trakcie odtwarzania. Bez tego start nagrania sam siebie uciszał.
  int _lastPage = 0;

  /// Czy pasek sam siebie przewija. Przewinięcie palcem ucisza to, co grało —
  /// ale dojazd do kafelka, który właśnie zaczął grać, uciszyłby dokładnie to,
  /// co ma zagrać.
  bool _selfScrolling = false;

  @override
  void initState() {
    if (mode.isInteractive) {
      _playback.addListener(_onPlaybackChanged);
      _continueSub = _playback.continueRequests.listen((ended) {
        if (mounted && ended.id == song.id)
          widget.onContinue?.call(_playback.autoplayRandom);
      });
      WidgetsBinding.instance.addPostFrameCallback((_) => _onPlaybackChanged());
    }
    super.initState();
  }

  /// Strona `PageView` śpiewnika bywa użyta ponownie dla innej piosenki (np.
  /// po zmianie albumu) — wtedy kafelki liczymy od nowa i wracamy na pierwszy.
  @override
  void didUpdateWidget(SongPlaybackBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.song.id == song.id) return;
    _sources = playbackSourcesOf(song);
    _lastPage = 0;
    if (_pageController.hasClients) _pageController.jumpToPage(0);
  }

  @override
  void dispose() {
    if (mode.isInteractive) _playback.removeListener(_onPlaybackChanged);
    _continueSub?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  /// Gdy coś z tej piosenki zaczyna grać — czy to z ▶ na kafelku, z ikony
  /// w rzędzie przycisków, czy z autoodtwarzania — pasek dojeżdża do tego
  /// kafelka.
  void _onPlaybackChanged() {
    if (!mounted) return;
    final PlaybackSession? session = _playback.session;
    if (session != null) {
      final int index = _sources.indexOf(session.source);
      if (index != -1) _animateTo(index);
    }
    setState(() {});
  }

  void _animateTo(int page) {
    if (!_pageController.hasClients) return;
    if (_pageController.page?.round() == page) return;

    _selfScrolling = true;
    _pageController.animateToPage(
      page,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutQuad,
    ).whenComplete(() => _selfScrolling = false);
  }

  // Przewinięcie palcem na inny kafelek ucisza poprzedni — jeden dźwięk naraz.
  void _onPageChanged(int page) {
    if (page == _lastPage) return;
    _lastPage = page;
    if (_selfScrolling || !mode.isInteractive) return;
    if (_playback.isEngaged(song)) _playback.stop();
  }

  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
    builder: (context, constraints) => ListenableBuilder(
      // Faza sesji (wczytane → strzałki → drugi rząd) zmienia wysokość, więc
      // słuchamy i kontrolera, i tego, co akurat gra. W podglądzie nie ma
      // czego słuchać.
      listenable: mode.isInteractive
          ? Listenable.merge([_playback, _playback.session])
          : _silent,
      builder: (context, _) {

        final double maxWidth = constraints.crossAxisExtent - SongPlaybackBar.padding.horizontal;
        final List<bool> wraps = [for (final s in _sources) _tileWraps(s, maxWidth, mode)];
        final double height = SongPlaybackBar._barHeight(wraps.contains(true));
        final bool sticky = mode.isInteractive && SongPlaybackBar.isSticky(song, widget.settings);

        // Wysokość slivera zmienia się skokowo, więc rozsuwanie paska na dwa
        // rzędy animujemy tutaj, ponad nim.
        return TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: height, end: height),
          duration: _kAnim,
          curve: Curves.easeOutQuad,
          builder: (context, animHeight, _) => SliverPersistentHeader(
            pinned: sticky,
            delegate: _BarHeaderDelegate(
              height: animHeight,
              sticky: sticky,
              builder: (context, stuck) => KeyedSubtree(
                key: _bodyKey,
                child: _body(wraps, elevated: !stuck),
              ),
            ),
          ),
        );
      },
    ),
  );

  Widget _body(List<bool> wraps, {required bool elevated}) => PageView.builder(
    controller: _pageController,
    clipBehavior: Clip.none,
    itemCount: _sources.length,
    physics: const BouncingScrollPhysics(),
    onPageChanged: _onPageChanged,
    itemBuilder: (context, index) => Padding(
      padding: SongPlaybackBar.padding,
      child: Material(
        clipBehavior: Clip.hardEdge,
        color: cardEnab_(context),
        // Cień gaśnie, gdy pasek przykleja się do góry — wtedy leży na
        // treści, a nie nad kartą tytułową.
        elevation: elevated ? AppCard.bigElevation : 0,
        animationDuration: _kAnim,
        borderRadius: BorderRadius.circular(AppCard.bigRadius),
        child: mode.isInteractive
            ? _SourceTile(source: _sources[index], wrapped: wraps[index])
            : _PreviewTile(source: _sources[index], wrapped: wraps[index]),
      ),
    ),
  );

}

/// `Listenable`, które nigdy nie powiadamia — dla trybu podglądu.
final Listenable _silent = ChangeNotifier();

class _BarHeaderDelegate extends SliverPersistentHeaderDelegate {

  final double height;
  final bool sticky;
  final Widget Function(BuildContext context, bool stuck) builder;

  const _BarHeaderDelegate({
    required this.height,
    required this.sticky,
    required this.builder,
  });

  @override
  double get maxExtent => height;

  @override
  double get minExtent => height;

  @override
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate oldDelegate) => true;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {

    // Sliver przewijany też dostaje rosnący `shrinkOffset`, gdy znika u góry —
    // ale wtedy nic się nie przykleja i cień ma zostać.
    final bool stuck = sticky && (shrinkOffset > 0 || overlapsContent);

    // Tło przełącza się od razu, bez animacji: przenikanie z przezroczystości
    // do koloru tła szłoby przez półprzezroczyste szarości (`Color.lerp` nie
    // premultiplikuje), więc cały kafelek na moment siwiał. Animowany zostaje
    // sam cień — a tło i tak jest potrzebne dokładnie w tej chwili, w której
    // tekst zaczyna wjeżdżać pod pasek.
    return ColoredBox(
      color: stuck ? background_(context) : Colors.transparent,
      child: builder(context, stuck),
    );
  }
}
