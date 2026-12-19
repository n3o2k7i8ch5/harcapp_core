import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:harcapp_core/chords/model/instrument.dart';
import 'package:harcapp_core/comm_widgets/simple_button.dart';
import 'package:harcapp_core/values/dimen.dart';
import 'package:harcapp_core/song_book/settings.dart';
import 'package:harcapp_core/song_book/displayed_song.dart';
import 'package:harcapp_core/song_book/widgets/inline_song_layout.dart';
import 'package:provider/provider.dart';

class HarcAppSongBook extends StatelessWidget{

  final Widget child;
  final SongBookSettingsTemplate settings;

  const HarcAppSongBook(this.child, this.settings);

  @override
  Widget build(BuildContext context) => MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (context) => ShowChordsProvider(settings)),
      ChangeNotifierProvider(create: (context) => ChordsTrailingProvider(settings)),
      ChangeNotifierProvider(create: (context) => ChordsDrawTypeProvider(settings)),
      ChangeNotifierProvider(create: (context) => ChordsDrawShowProvider(settings)),
      ChangeNotifierProvider(create: (context) => ChordsViewProvider(settings)),
    ],
    builder: (context, _) => this.child,
  );

}

class ChordShiftProvider extends ChangeNotifier{

  static ChordShiftProvider of(BuildContext context) => Provider.of<ChordShiftProvider>(context, listen: false);

  void notify() => notifyListeners();

}

class ShowChordsProvider extends ChangeNotifier{

  static ShowChordsProvider of(BuildContext context) => Provider.of<ShowChordsProvider>(context, listen: false);

  SongBookSettingsTemplate settings;
  ShowChordsProvider(this.settings);

  bool get showChords => settings.showChords;
  set showChords(bool value){
    settings.showChords = value;
    notifyListeners();
  }
}

class ChordsTrailingProvider extends ChangeNotifier{

  static ChordsTrailingProvider of(BuildContext context) => Provider.of<ChordsTrailingProvider>(context, listen: false);

  SongBookSettingsTemplate settings;
  ChordsTrailingProvider(this.settings);

  bool get chordsTrailing => settings.chordsTrailing;
  set chordsTrailing(bool value){
    settings.chordsTrailing = value;
    notifyListeners();
  }

  void notify() => notifyListeners();

}

class ChordsDrawTypeProvider extends ChangeNotifier{

  static ChordsDrawTypeProvider of(BuildContext context) => Provider.of<ChordsDrawTypeProvider>(context, listen: false);
  static void notify_(BuildContext context) => of(context).notify();

  SongBookSettingsTemplate settings;
  ChordsDrawTypeProvider(this.settings);

  InstrumentType get chordsDrawType => settings.chordsDrawType;
  set chordsDrawType(InstrumentType value){
    settings.chordsDrawType = value;
    notifyListeners();
  }

  void notify() => notifyListeners();
}

class ChordsDrawShowProvider extends ChangeNotifier{

  static ChordsDrawShowProvider of(BuildContext context) => Provider.of<ChordsDrawShowProvider>(context, listen: false);

  SongBookSettingsTemplate settings;
  ChordsDrawShowProvider(this.settings);

  bool get chordsDrawShow => settings.chordsDrawShow;
  set chordsDrawShow(bool value){
    settings.chordsDrawShow = value;
    notifyListeners();
  }
}

/// [SongBookSettingsTemplate.chordsView]: widok chwytów piosenek w formacie
/// `inline`.
class ChordsViewProvider extends ChangeNotifier{

  static ChordsViewProvider of(BuildContext context) => Provider.of<ChordsViewProvider>(context, listen: false);

  SongBookSettingsTemplate settings;
  ChordsViewProvider(this.settings);

  ChordsView get view => settings.chordsView;
  set view(ChordsView value){
    settings.chordsView = value;
    notifyListeners();
  }
}

class TextSizeProvider extends ChangeNotifier{

  static TextSizeProvider of(BuildContext context) => Provider.of<TextSizeProvider>(context, listen: false);

  static const double defFontSize = 18.0;
  /// Krok zmiany rozmiaru — przyciskami i przy dopasowaniu do szerokości.
  static const double fontSizeStep = 0.5;
  static const double maxFontSize = 24.0;
  static const String songFontFamily = 'Roboto';
  static const double songLineHeight = 1.2;

  /// Ten sam styl co na ekranie. Bez `letterSpacing: 0` motyw M3 dokleja
  /// spacing do `Text`, a `TextPainter` go nie ma — czcionka wychodzi za duża,
  /// tekst się zawija, chwyty zjeżdżają z linii.
  static TextStyle songTextStyle(double fontSize, {Color? color, double? height}) => TextStyle(
    fontFamily: songFontFamily,
    fontSize: fontSize,
    height: height ?? songLineHeight,
    letterSpacing: 0,
    wordSpacing: 0,
    color: color,
  );

  late Map<double, double> _value;
  late Map<double, double> _wantedValue;
  late double _maxWidth;
  late bool _cacheSizes;
  late TextScaler _textScaler;

  double get value => _value[_maxWidth]!;
  /// [value] albo `null`, gdy rozmiaru jeszcze nie policzono (przed [tryInit],
  /// po [forgetSizes]).
  double? get currentValue => _value.isEmpty? null: _value[_maxWidth];
  /// Rozmiar wybrany ręcznie — od niego startuje [recalculate].
  set value(double val){
    _value[_maxWidth] = val;
    _wantedValue[_maxWidth] = val;
    notifyListeners();
  }

  double get maxWidth => _maxWidth;

  /// Widok chwytów piosenek `inline` ([ChordsViewProvider]) — od niego
  /// zależy, co ma się zmieścić.
  ChordsView get chordsView => _chordsView;
  ChordsView _chordsView = ChordsView.inline;

  /// Nowy widok chwytów [view]. Piosenka `inline` ([song]) mieści się wtedy
  /// inaczej: rozmiar dla obecnej szerokości od nowa — od wybranego ręcznie,
  /// więc po powrocie do poprzedniego widoku wraca i on; dla innych szerokości
  /// przy ich ułożeniu. Bez powiadomienia — do wołania w trakcie budowania,
  /// przed [tryInit].
  void updateChordsView(DisplayedSong song, ChordsView view, {required bool chordsVisible}){
    if(view == _chordsView) return;
    _chordsView = view;
    if(song.content.inlineParts == null || _value.isEmpty) return;
    final double? wanted = _wantedValue[_maxWidth];
    forgetSizes();
    if(wanted == null) return;
    _value[_maxWidth] = calculate(_maxWidth, _textScaler, song, chordsVisible: chordsVisible, initSize: wanted);
    _wantedValue[_maxWidth] = wanted;
  }

  TextSizeProvider(TextScaler textScaler, {bool cacheSizes = true}){
    _value = {};
    _wantedValue = {};
    _cacheSizes = cacheSizes;
    _textScaler = textScaler;
  }

  void tryInit(DisplayedSong song, double maxWidth, {required bool chordsVisible, bool force = false}){
    _maxWidth = maxWidth;
    if(!force && _cacheSizes && _value.containsKey(_maxWidth)) return;
    _value[_maxWidth] = calculate(maxWidth, _textScaler, song, chordsVisible: chordsVisible);
    _wantedValue[_maxWidth] = _value[_maxWidth]!;
  }

  /// Następne [tryInit] liczy rozmiary od nowa (np. po zmianie treści piosenki).
  void forgetSizes(){
    _value.clear();
    _wantedValue.clear();
  }

  void reinit(DisplayedSong song, {required bool chordsVisible, double? screenWidth}){
    tryInit(song, screenWidth??_maxWidth, chordsVisible: chordsVisible, force: true);
    notifyListeners();
  }

  /// Przycisk `+`. Wybrany rozmiar zapamiętuje, żeby [recalculate] (np. po
  /// transpozycji) od niego startował.
  bool up(DisplayedSong song, {required bool chordsVisible, TextScaler? textScaler}){
    double scaleFactor = fitsSong(
        _maxWidth,
        textScaler ?? _textScaler,
        song,
        _value[_maxWidth]! + fontSizeStep,
        chordsVisible: chordsVisible,
        chordsView: chordsView);

    bool changedSize = true;
    if(scaleFactor == 1){
      if(_value[_maxWidth]! >= maxFontSize) changedSize = false;
      else _value[_maxWidth] = _value[_maxWidth]! + fontSizeStep;
    }else
      changedSize = false;

    _wantedValue[_maxWidth] = _value[_maxWidth]!;
    notifyListeners();
    return changedSize;
  }

  /// Zmiana rozmiaru na czas jednego gestu (np. szczypania), od obecnego
  /// rozmiaru. `null`, gdy rozmiaru jeszcze nie policzono.
  TextSizeSession? startResize(DisplayedSong song, {required bool chordsVisible, TextScaler? textScaler}){
    final double? current = currentValue;
    if(current == null) return null;
    return TextSizeSession._(this, song, current, chordsVisible, textScaler ?? _textScaler);
  }

  static double _snap(double size) => (size/fontSizeStep).round()*fontSizeStep;

  /// Przycisk `-`. Jak [up].
  bool down(){

    bool changedSize = true;
    if(_value[_maxWidth]! - fontSizeStep >= Dimen.textSizeLimit)
      _value[_maxWidth] = _value[_maxWidth]! - fontSizeStep;
    else
      changedSize = false;

    _wantedValue[_maxWidth] = _value[_maxWidth]!;
    notifyListeners();
    return changedSize;
  }

  double calculate(double maxWidth, TextScaler textScaler, DisplayedSong song, {required bool chordsVisible, double initSize=defFontSize}){
    double scale = fitsSong(maxWidth, textScaler, song, initSize, chordsVisible: chordsVisible, chordsView: chordsView);
    return scale*initSize;
  }

  /// [fits] dla piosenki [song] ([_songWraps]).
  static double fitsSong(double maxWidth, TextScaler textScaler, DisplayedSong song, double fontSize, {required bool chordsVisible, required ChordsView chordsView}) =>
      _fitScale(fontSize, (size) => _songWraps(maxWidth, textScaler, song, size, chordsVisible: chordsVisible, chordsView: chordsView));

  /// Ułamek [fontSize], w którym tekst się mieści ([wrapsAt] — czy się
  /// zawija): w dół co [fontSizeStep], nie poniżej [Dimen.textSizeLimit].
  static double _fitScale(double fontSize, bool Function(double size) wrapsAt){
    if(!wrapsAt(fontSize)) return 1;
    double size = fontSize;
    while(size - fontSizeStep >= Dimen.textSizeLimit && wrapsAt(size)) size -= fontSizeStep;
    return size / fontSize;
  }

  /// Czy piosenka [song] w rozmiarze [fontSize] nie mieści się na szerokość
  /// [maxWidth]. W formacie `inline` z chwytami nad tekstem
  /// ([ChordsView.inline]) chwyty stoją nad sylabami ([InlineSongLayout]), więc
  /// mieści się najszersza linia razem z chwytami; inaczej — tekst obok
  /// kolumny chwytów ([_lyricsWrap]).
  static bool _songWraps(double maxWidth, TextScaler textScaler, DisplayedSong song, double fontSize, {required bool chordsVisible, required ChordsView chordsView}){
    if(!chordsVisible || chordsView != ChordsView.inline || song.content.inlineParts == null)
      return _lyricsWrap(
        maxWidth: maxWidth,
        textScaler: textScaler,
        text: song.content.text,
        chords: chordsVisible? song.chords: null,
        nums: song.content.lineNumStr,
        fontSize: fontSize,
      );

    final double width = InlineSongLayout.of(song.content, song.state.chordShift, songTextStyle(fontSize), textScaler).width;
    // 1 px: zaokrąglenie TextPainter vs Text.
    return width > maxWidth - _buttonHPad(true) - _numsWidth(song.content.lineNumStr, fontSize, textScaler) - 1;
  }

  /// Liczy od szerokości kolumny z [tryInit], nie od szerokości ekranu.
  double? recalculate(DisplayedSong song, {required bool chordsVisible, double? fontSize, TextScaler? textScaler}){
    final scaler = textScaler ?? _textScaler;
    _textScaler = scaler;
    _value[_maxWidth] = calculate(_maxWidth, scaler, song, chordsVisible: chordsVisible, initSize: fontSize??_wantedValue[_maxWidth]!);
    notifyListeners();
    return _value[_maxWidth];
  }

  static double _buttonHPad(bool present) =>
      present ? 2 * SimpleButton.defMargVal + 2 * SimpleButton.defPaddVal : 0;

  static TextPainter _painter(String text, TextStyle style, TextScaler textScaler) => TextPainter(
    text: TextSpan(style: style, text: text),
    textDirection: TextDirection.ltr,
    textScaler: textScaler,
  );

  static double _unconstrainedWidth(String text, TextStyle style, TextScaler textScaler) {
    final painter = _painter(text, style, textScaler);
    painter.layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

  /// Szerokość kolumny numerów linii [nums] przy tekście w rozmiarze [fontSize].
  static double _numsWidth(String nums, double fontSize, TextScaler textScaler) =>
      _unconstrainedWidth(nums, songTextStyle(min(fontSize, Dimen.textSizeTiny)), textScaler);

  static bool _wraps(String text, TextStyle style, TextScaler textScaler, double maxWidth) {
    if (text.isEmpty) return false;
    if (maxWidth <= 0) return true;
    final painter = _painter(text, style, textScaler);
    painter.layout(maxWidth: maxWidth);
    final visualLines = painter.computeLineMetrics().length;
    painter.dispose();
    return visualLines > '\n'.allMatches(text).length + 1;
  }

  static bool _lyricsWrap({
    required double maxWidth,
    required TextScaler textScaler,
    required String text,
    required String? chords,
    required String nums,
    required double fontSize,
    double? horizontalPadding,
  }) {
    final style = songTextStyle(fontSize);
    final chordsWidth = chords == null ? 0.0 : _unconstrainedWidth(chords, style, textScaler);
    final numsWidth = _numsWidth(nums, fontSize, textScaler);
    // 1 px: zaokrąglenie TextPainter vs Text.
    final lyricsMax = maxWidth
        - (horizontalPadding ?? _buttonHPad(true) + _buttonHPad(chords != null))
        - chordsWidth
        - numsWidth
        - 1;
    return _wraps(text, style, textScaler, lyricsMax);
  }

  /// Ułamek [fontSize], w którym tekst [text] z kolumną chwytów [chords]
  /// i numerów [nums] mieści się na szerokość [maxWidth].
  /// [horizontalPadding] — całe miejsce wokół i między słowami a chwytami;
  /// domyślnie jak na stronie śpiewnika.
  static double fits(double maxWidth, TextScaler textScaler, String text, String? chords, String nums, double fontSize, {double? horizontalPadding}) =>
      _fitScale(fontSize, (size) => _lyricsWrap(
        maxWidth: maxWidth,
        textScaler: textScaler,
        text: text,
        chords: chords,
        nums: nums,
        fontSize: size,
        horizontalPadding: horizontalPadding,
      ));


}

/// Zmiana rozmiaru na czas jednego gestu ([TextSizeProvider.startResize]):
/// [set] można wołać co klatkę — pomiary szerokości zapamiętuje, każdy krok
/// rozmiaru mierzony najwyżej raz.
class TextSizeSession{

  final TextSizeProvider _provider;
  final DisplayedSong _song;
  final bool _chordsVisible;
  final TextScaler _textScaler;

  /// Rozmiar na starcie gestu.
  final double start;

  /// Rozmiar, od którego liczone jest powiększanie (w górę nie mniej niż
  /// on): ze startu albo ze zmiany z zewnątrz.
  late double _base;
  late double _maxWidth;
  /// Największy sprawdzony rozmiar, który się mieści (nie mniejszy od [_base]).
  late double _fitted;
  /// Najmniejszy sprawdzony rozmiar, przy którym tekst się zawija.
  double? _wraps;
  /// Rozmiar w [TextSizeProvider] po ostatnim [set].
  late double _current;

  TextSizeSession._(this._provider, this._song, this.start, this._chordsVisible, this._textScaler){
    _restart(start);
  }

  /// Rozmiar teraz; `null`, gdy go zapomniano (zmiana z zewnątrz).
  double? get current => _provider.currentValue;

  /// Czy rozmiar jest inny niż na starcie gestu.
  bool get changed{
    final double? now = _provider.currentValue;
    return now != null && now != start;
  }

  /// Ustawia w [TextSizeProvider] rozmiar najbliższy [size]: co
  /// [TextSizeProvider.fontSizeStep], od [Dimen.textSizeLimit] do
  /// [TextSizeProvider.maxFontSize] i w górę nie dalej, niż mieści się na
  /// szerokość (ale nie mniej niż rozmiar, od którego gest ruszył). Gdy
  /// rozmiar lub szerokość zmieniły się z zewnątrz — liczy od nich. Zwraca,
  /// czy rozmiar się zmienił.
  bool set(double size){
    final double? current = _provider.currentValue;
    if(current == null) return false;
    if(current != _current || _provider.maxWidth != _maxWidth) _restart(current);
    final double target = _sizeFor(size);
    if(target == _current) return false;
    _provider.value = target;
    _current = target;
    return true;
  }

  void _restart(double size){
    _base = size;
    _current = size;
    _fitted = size;
    _wraps = null;
    _maxWidth = _provider.maxWidth;
  }

  double _sizeFor(double size){
    final double target = TextSizeProvider._snap(size).clamp(Dimen.textSizeLimit, TextSizeProvider.maxFontSize);
    if(target <= _base) return target;
    // W górę krok po kroku, od ostatniego sprawdzonego.
    while(_wraps == null && _fitted < target){
      final double next = (_fitted/TextSizeProvider.fontSizeStep).floor()*TextSizeProvider.fontSizeStep + TextSizeProvider.fontSizeStep;
      if(next > target) break;
      if(_wrapsAt(next)) _wraps = next;
      else _fitted = next;
    }
    return min(target, _fitted);
  }

  bool _wrapsAt(double fontSize) => TextSizeProvider._songWraps(
    _maxWidth, _textScaler, _song, fontSize,
    chordsVisible: _chordsVisible,
    chordsView: _provider.chordsView,
  );

}

class AutoscrollProvider extends ChangeNotifier{

  static AutoscrollProvider of(BuildContext context) => Provider.of<AutoscrollProvider>(context, listen: false);

  bool _isScrolling;
  late bool restart;
  late SongBookSettingsTemplate settings;
  double? scrollExtent;
  double? scrollviewHeight;
  double? textWidgetTopOffset;
  double? textWidgetHeight;

  FutureOr<void> Function()? beforeAutoscrollStart;
  FutureOr<void> Function()? onAutoscrollStart;
  FutureOr<void> Function()? onAutoscrollEnd;

  AutoscrollProvider(
      SongBookSettingsTemplate settings,
      { this.beforeAutoscrollStart,
        this.onAutoscrollStart,
        this.onAutoscrollEnd
      }):
    _isScrolling = false,
    restart = false,
    this.settings = settings;

  bool get isScrolling => _isScrolling;
  set isScrolling(bool value){
    if(restart){
      restart = false;
      return;
    }
    _isScrolling = value;
    if(_isScrolling) onAutoscrollStart?.call();
    else onAutoscrollEnd?.call();

    notifyListeners();
  }

  double get speed => settings.autoscrollTextSpeed;

  set speed(double value){
    settings.autoscrollTextSpeed = value;
    notifyListeners();
  }

}