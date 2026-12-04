import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:harcapp_core/chords/model/chord_lookup.dart';
import 'package:harcapp_core/chords/model/instrument.dart';
import 'package:harcapp_core/chords/widgets/chord_browser.dart';
import 'package:harcapp_core/chords/widgets/chord_player/chord_player.dart';
import 'package:harcapp_core/chords/widgets/chord_player/chord_player_controller.dart';
import 'package:harcapp_core/comm_classes/color_pack.dart';
import 'package:harcapp_core/comm_widgets/app_button.dart';
import 'package:harcapp_core/comm_widgets/app_card.dart';
import 'package:harcapp_core/song_book/providers.dart';
import 'part_editor_panels.dart';
import 'package:provider/provider.dart';

/// Odtwarzacz akordów edytowanej części piosenki: gryf, pasek akordów
/// z pola chwytów ([chords]) i granie, na instrumencie śpiewnika.
///
/// Pod paskiem można otworzyć okienko ze wszystkimi chwytami: chwyt stamtąd
/// trafia na gryf, a z paska znika zaznaczenie — gryf pokazuje zawsze jeden
/// chwyt, z paska albo inny (patrz [ChordPlayerController]).
class PartChordPlayer extends StatefulWidget{

  /// Pole chwytów edytora.
  final ValueListenable<TextEditingValue> chords;

  const PartChordPlayer({required this.chords, super.key});

  @override
  State<PartChordPlayer> createState() => _PartChordPlayerState();

}

class _PartChordPlayerState extends State<PartChordPlayer>{

  late final ChordPlayerController _controller = ChordPlayerController(
    _chordNames,
    instrument: ChordsDrawTypeProvider.of(context).chordsDrawType,
  );

  List<String> get _chordNames => splitChordNames(widget.chords.value.text);

  @override
  void initState() {
    super.initState();
    widget.chords.addListener(_chordsChanged);
  }

  @override
  void didUpdateWidget(PartChordPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if(oldWidget.chords == widget.chords) return;
    oldWidget.chords.removeListener(_chordsChanged);
    widget.chords.addListener(_chordsChanged);
    _chordsChanged();
  }

  // Instrumentem rządzi śpiewnik: zmieniony gdziekolwiek (także w tym
  // odtwarzaczu, patrz onInstrumentChanged) przychodzi stąd.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller.instrument = Provider.of<ChordsDrawTypeProvider>(context).chordsDrawType;
  }

  void _chordsChanged() => _controller.names = _chordNames;

  @override
  void dispose() {
    widget.chords.removeListener(_chordsChanged);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Consumer<PartEditorPanelsProvider>(
    builder: (context, panels, _) => ChordPlayer(
      controller: _controller,
      embedded: true,
      onInstrumentChanged: (value) => ChordsDrawTypeProvider.of(context).chordsDrawType = value,
      stripAction: AppButton(
        icon: Icon(panels.allChords ? MdiIcons.viewGrid : MdiIcons.viewGridOutline),
        tooltip: panels.allChords ? 'Schowaj wszystkie chwyty' : 'Wszystkie chwyty',
        onTap: () => panels.allChords = !panels.allChords,
      ),
      // Samo pojawianie się: wysokość zmienia płynnie karta odtwarzacza.
      // Chowa się od razu, a karta zwija się, przycinając je.
      belowStrip: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        reverseDuration: Duration.zero,
        child: panels.allChords
            ? _AllChordsWindow(_controller)
            : const SizedBox(width: double.infinity),
      ),
    ),
  );

}

/// Okienko ze wszystkimi chwytami: wybrany trafia na gryf [controller]a jako
/// chwyt spoza paska i jest zaznaczony, dopóki gryf go pokazuje.
class _AllChordsWindow extends StatefulWidget{

  final ChordPlayerController controller;

  const _AllChordsWindow(this.controller);

  @override
  State<_AllChordsWindow> createState() => _AllChordsWindowState();

}

class _AllChordsWindowState extends State<_AllChordsWindow>{

  ChordPlayerController get _controller => widget.controller;

  // Tylko to, co okienko pokazuje — nie każdy akord granej sekwencji.
  late InstrumentType _instrument = _controller.instrument;
  late String? _otherChord = _controller.otherChord;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_changed);
  }

  @override
  void didUpdateWidget(_AllChordsWindow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if(oldWidget.controller == widget.controller) return;
    oldWidget.controller.removeListener(_changed);
    widget.controller.addListener(_changed);
    _changed();
  }

  void _changed(){
    if(_controller.instrument == _instrument && _controller.otherChord == _otherChord) return;
    setState((){
      _instrument = _controller.instrument;
      _otherChord = _controller.otherChord;
    });
  }

  @override
  void dispose() {
    _controller.removeListener(_changed);
    super.dispose();
  }

  // Pod paskiem bez własnego odstępu: pasek ma swój margines na dole.
  @override
  Widget build(BuildContext context) => Material(
    color: background_(context),
    borderRadius: BorderRadius.circular(AppCard.bigRadius),
    clipBehavior: Clip.antiAlias,
    child: ChordBrowser(
      instrument: _instrument,
      selected: _otherChord,
      onSelected: _controller.showOther,
      // Na białym okienku tonacje w kolorze karty.
      rootColor: cardEnab_(context),
      sound: _controller.sound,
    ),
  );

}
