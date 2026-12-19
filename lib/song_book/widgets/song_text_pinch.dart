import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:harcapp_core/comm_widgets/pinch_detector.dart';
import 'package:harcapp_core/values/dimen.dart';

import '../displayed_song.dart';
import '../providers.dart';

/// Zmiana rozmiaru tekstu piosenki szczypaniem dwoma palcami. Szczypie się
/// tylko nad [SongTextPinchArea] (tekst i chwyty) w [builder] — nie nad
/// nagłówkiem, paskiem rozmiaru ani przyciskami. Rozmiar zmienia się co
/// klatkę ([TextSizeProvider] z drzewa, nad tym widżetem), tak żeby litera
/// pod ruchomym palcem została pod nim, a linia między palcami — między nimi
/// (przewinięcie [scrollPosition]); przy szczypaniu nic pod palcami się nie
/// przewija ([PinchDetector]).
class SongTextPinch extends StatefulWidget{

  /// Czy rozmiar tekstu zmienia się szczypaniem. Na komputerze (także
  /// w przeglądarce) nie — tam przycisk „Aa”.
  static bool get supported => !const {TargetPlatform.macOS, TargetPlatform.windows, TargetPlatform.linux}.contains(defaultTargetPlatform);

  /// Czy rozmiar da się zmieniać. Bez [supported] szczypania i tak nie ma.
  /// Wyłączone w trakcie — szczypanie się urywa.
  final bool enabled;

  /// Zmiana treści ([DisplayedSong.content]) w trakcie urywa szczypanie —
  /// mierzyło starą treść.
  final DisplayedSong song;
  final bool chordsVisible;

  /// Lewy brzeg słów na ekranie; `null` przed ułożeniem treści — wtedy
  /// szczypanie nic nie robi.
  final double? Function() textLeft;

  /// Górny brzeg słów na ekranie; `null` przed ułożeniem treści. Z nim
  /// i [scrollPosition] linia między palcami zostaje na miejscu.
  final double? Function() textTop;

  /// Pozycja przewijania, w którym leżą słowa; `null` — bez trzymania linii
  /// w pionie.
  final ScrollPosition? Function() scrollPosition;

  /// Szczypanie zmieniło rozmiar — raz, po skończonym geście.
  final VoidCallback? onSizeChanged;

  /// Treść z [SongTextPinchArea]; `pinching` — trwa szczypanie.
  final Widget Function(BuildContext context, bool pinching) builder;

  const SongTextPinch({
    required this.enabled,
    required this.song,
    required this.chordsVisible,
    required this.textLeft,
    required this.textTop,
    required this.scrollPosition,
    this.onSizeChanged,
    required this.builder,
    super.key,
  });

  @override
  State<SongTextPinch> createState() => _SongTextPinchState();

}

class _SongTextPinchState extends State<SongTextPinch>{

  bool get _enabled => SongTextPinch.supported && widget.enabled;

  /// Szczypanie w toku; `null` — nie szczypie.
  _PinchResizeSession? _session;

  /// Przed policzeniem rozmiaru i ułożeniem treści szczypanie nic nie robi.
  void _onStart(){
    final TextSizeSession? resize = TextSizeProvider.of(context).startResize(widget.song, chordsVisible: widget.chordsVisible, textScaler: MediaQuery.textScalerOf(context));
    final double? textLeft = widget.textLeft();
    if(resize == null || textLeft == null) return;
    setState(() => _session = _PinchResizeSession(
      resize,
      textLeft: textLeft,
      textTop: widget.textTop,
      scroll: widget.scrollPosition(),
    ));
  }

  void _onUpdate(PinchUpdateDetails details) => _session?.update(details);

  void _onEnd(){
    final _PinchResizeSession? session = _session;
    if(session == null) return;
    setState(() => _session = null);
    if(session.changedSize) widget.onSizeChanged?.call();
  }

  @override
  void didUpdateWidget(covariant SongTextPinch oldWidget){
    super.didUpdateWidget(oldWidget);
    // Nowa wersja piosenki (edycja, synchronizacja) albo wyłączone — rozpoznawacz
    // znika bez końca gestu.
    if(!identical(oldWidget.song.content, widget.song.content) || !_enabled) _session = null;
  }

  @override
  Widget build(BuildContext context) => _SongTextPinchScope(
    state: this,
    enabled: _enabled,
    child: widget.builder(context, _session != null),
  );

}

/// [SongTextPinch] dla [SongTextPinchArea] w jego [SongTextPinch.builder].
class _SongTextPinchScope extends InheritedWidget{

  final _SongTextPinchState state;
  final bool enabled;

  const _SongTextPinchScope({required this.state, required this.enabled, required super.child});

  @override
  bool updateShouldNotify(_SongTextPinchScope oldWidget) => state != oldWidget.state || enabled != oldWidget.enabled;

}

/// Jedyne miejsce szczypania [SongTextPinch] nad nim: oba palce muszą
/// zacząć na [child]. Bez [SongTextPinch] nad sobą — sam [child].
class SongTextPinchArea extends StatelessWidget{

  final Widget child;

  const SongTextPinchArea({required this.child, super.key});

  @override
  Widget build(BuildContext context){
    final _SongTextPinchScope? scope = context.dependOnInheritedWidgetOfExactType<_SongTextPinchScope>();
    if(scope == null) return child;
    final _SongTextPinchState pinch = scope.state;
    return PinchDetector(
      enabled: scope.enabled,
      behavior: HitTestBehavior.translucent,
      onStart: pinch._onStart,
      onUpdate: pinch._onUpdate,
      onEnd: pinch._onEnd,
      child: child,
    );
  }

}

/// Jedno szczypanie: rozmiar tekstu z ruchu pary palców ([textScale]),
/// ustawiany co klatkę ([TextSizeSession]).
class _PinchResizeSession{

  /// Rozstaw palców (px) w poziomie, od którego skala idzie z poziomu; przy
  /// węższym — z pionu.
  static const double minSpan = 40;

  final TextSizeSession _resize;

  /// Lewy brzeg słów na ekranie ze startu. Tekst wyrównany do lewej, więc
  /// w trakcie stoi.
  final double textLeft;

  /// Górny brzeg słów na ekranie (z ostatniego ułożenia).
  final double? Function() textTop;

  /// Przewijanie słów; `null` — bez trzymania linii w pionie.
  final ScrollPosition? scroll;

  /// Rozmiar (przed zaokrągleniem) na starcie obecnej pary palców i ostatni
  /// wyliczony.
  double _baseSize;
  double _rawSize;

  /// Para, od której liczony jest [_baseSize].
  int _pairIndex = -1;

  /// Miejsce w słowach pod środkiem obecnej pary na jej starcie — od górnego
  /// brzegu, w rozmiarach czcionki (wysokość tekstu rośnie z rozmiarem);
  /// `null` — słów jeszcze nie ułożono.
  double? _anchor;

  /// Przewinięcie od ostatniego ułożenia — [textTop] go jeszcze nie widzi.
  double _scrolledSinceLayout = 0;

  _PinchResizeSession(this._resize, {required this.textLeft, required this.textTop, required this.scroll}):
    _baseSize = _resize.start,
    _rawSize = _resize.start;

  /// Czy rozmiar jest inny niż na starcie.
  bool get changedSize => _resize.changed;

  void update(PinchUpdateDetails details){
    // Nowa para (trzeci palec) liczy od obecnego rozmiaru — w granicach, więc
    // bez martwej strefy po wyjściu za nie.
    if(details.pairIndex != _pairIndex){
      if(_pairIndex >= 0) _baseSize = _rawSize.clamp(Dimen.textSizeLimit, TextSizeProvider.maxFontSize);
      _pairIndex = details.pairIndex;
      final double? top = _textTop;
      final double? size = _resize.current;
      _anchor = top == null || size == null? null: (_middle(details.pairStart) - top)/size;
    }
    _rawSize = _baseSize*textScale(start: details.pairStart, now: details.pair, textLeft: textLeft);
    _resize.set(_rawSize);
    _keepLine(_middle(details.pairStart));
  }

  static double _middle((Offset, Offset) pair) => (pair.$1.dy + pair.$2.dy)/2;

  /// Górny brzeg słów teraz: z ostatniego ułożenia, po przewinięciu od niego.
  double? get _textTop => switch(textTop()){
    final double top => top - _scrolledSinceLayout,
    null => null,
  };

  /// Przewija tak, żeby miejsce [_anchor] w słowach w obecnym rozmiarze stało
  /// na wysokości [y] ekranu — tam, gdzie para palców zaczęła: przesunięcie
  /// palców bez zmiany rozstawu niczego nie przewija.
  void _keepLine(double y){
    final ScrollPosition? scroll = this.scroll;
    final double? anchor = _anchor;
    final double? top = _textTop;
    final double? size = _resize.current;
    if(scroll == null || anchor == null || top == null || size == null || !scroll.hasPixels) return;
    final double delta = top - (y - anchor*size);
    if(delta.abs() < .5) return;
    // Jak kółkiem myszy: w zagnieżdżonym przewijaniu (apka) przesuwa treść
    // o tyle samo, a `jumpTo` od razu chowałby pasek nad nią.
    final double before = scroll.pixels;
    scroll.pointerScroll(delta);
    _scrolledSinceLayout += switch(scroll.pixels - before){
      // Zagnieżdżone przewijanie bywa, że przesuwa najpierw pasek nad nim.
      0 => delta,
      final double moved => moved,
    };
    SchedulerBinding.instance.addPostFrameCallback((_) => _scrolledSinceLayout = 0);
  }

  /// Skala tekstu z ruchu pary palców ([start] → [now]), tak żeby litera pod
  /// ruchomym palcem została pod nim. Tekst jest wyrównany do lewej, więc po
  /// zmianie rozmiaru litera z `x` trafia do `textLeft + s·(x − textLeft)`.
  /// Rozstaw palców w poziomie rośnie o `Δ` — tyle przesuwa się litera pod
  /// palcem dalszym od lewego brzegu: `s = 1 + Δ/(x − textLeft)`, `x` — jego
  /// start. Gdy bliższy stoi, to `s = (x' − textLeft)/(x − textLeft)`; gdy
  /// stoi dalszy, a bliższy jedzie od niego — też powiększa.
  /// Palce prawie jeden nad drugim (w poziomie bliżej niż [minSpan]) — `s`
  /// z odległości w pionie; gdy i ta za mała — z odległości palców.
  static double textScale({required (Offset, Offset) start, required (Offset, Offset) now, required double textLeft}){
    final (Offset a0, Offset b0) = start;
    final (Offset a, Offset b) = now;
    final double span0 = (a0.dx - b0.dx).abs();
    if(span0 >= minSpan){
      final double from = max(a0.dx, b0.dx) - textLeft;
      final double span = a0.dx >= b0.dx? a.dx - b.dx: b.dx - a.dx;
      if(from >= minSpan) return max(0, 1 + (span - span0)/from);
    }
    final double vertical = (a0.dy - b0.dy).abs();
    if(vertical >= minSpan) return (a.dy - b.dy).abs()/vertical;
    final double distance = (a0 - b0).distance;
    return distance == 0? 1: (a - b).distance/distance;
  }

}

/// [_PinchResizeSession.textScale] do testów.
@visibleForTesting
const pinchTextScale = _PinchResizeSession.textScale;
