import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

/// Które panele z akordami są otwarte w oknie edycji części piosenki:
/// odtwarzacz nad edytorem i okienko wszystkich chwytów pod jego paskiem.
/// Kolejne okna otwierają się tak samo, dopóki strona jest otwarta.
class PartEditorPanelsProvider extends ChangeNotifier{

  static PartEditorPanelsProvider of(BuildContext context) => Provider.of<PartEditorPanelsProvider>(context, listen: false);

  bool _chordPlayer = false;
  bool _allChords = false;

  bool get chordPlayer => _chordPlayer;
  set chordPlayer(bool value){
    _chordPlayer = value;
    notifyListeners();
  }

  bool get allChords => _allChords;
  set allChords(bool value){
    _allChords = value;
    notifyListeners();
  }

}
