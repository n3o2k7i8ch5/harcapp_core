import 'package:flutter/material.dart';
import 'package:harcapp_core/comm_widgets/app_tooltip.dart';
import 'package:harcapp_core/comm_widgets/app_card.dart';
import 'package:harcapp_core/values/dimen.dart';
import 'package:provider/provider.dart';

import 'song_part_editor_template/errors.dart';
import 'song_part_editor_template/providers.dart';

/// The legend of what is wrong in the part: one row per kind of problem,
/// with the lines it is on.
class ErrorListWidget extends StatelessWidget{

  final bool showErrBar;
  const ErrorListWidget(bool? showErrBar): showErrBar = showErrBar??false;

  @override
  Widget build(BuildContext context) => Consumer2<ErrorProvider<ChordsMissingError>, ErrorProvider<TextTooLongError>>(
    builder: (context, chordsMissingErrorProv, textTooLongErrorProv, child) {

      // The kind found first in the part comes first.
      List<List<SongEditError>> kinds = [
        chordsMissingErrorProv.errors,
        textTooLongErrorProv.errors,
      ].where((errors) => errors.isNotEmpty).toList()
        ..sort((a, b) => _firstLine(a).compareTo(_firstLine(b)));

      return AnimatedContainer(
        duration: Duration(milliseconds: 300),
        curve: Curves.easeOutQuad,
        constraints: BoxConstraints(maxHeight: showErrBar?140:0,),
        child: ListView(
            shrinkWrap: true,
            physics: BouncingScrollPhysics(),
            children: kinds.map((errors) => ErrorInfoLine(errors)).toList()
        ),
      );

    },
  );

  static int _firstLine(List<SongEditError> errors) =>
      errors.map((e) => e.line??0).reduce((a, b) => a < b ? a : b);

}

/// One kind of problem and the lines it is on: the first two, then an
/// ellipsis if there are more (all of them on hover).
class ErrorInfoLine extends StatelessWidget{

  static const int shownLines = 2;

  /// All of the same kind.
  final List<SongEditError> errors;

  const ErrorInfoLine(this.errors);

  @override
  Widget build(BuildContext context) {
    List<int> lines = errors.map((e) => e.line).whereType<int>().map((l) => l + 1).toSet().toList()..sort();

    String shown = lines.take(shownLines).join(', ');
    if(lines.length > shownLines) shown += ', …';

    return ListTile(
      dense: true,
      leading: Container(
        height: Dimen.iconSize,
        width: Dimen.iconSize,
        child: AppCard(
          elevation: 0,
          color: errors.first.color,
          radius: 100,
        ),
      ),
      title: Text(errors.first.text),
      trailing: AppTooltip(
        message: '${lines.length == 1 ? 'Linijka' : 'Linijki'}: ${lines.join(', ')}',
        child: Text(shown),
      ),
    );
  }

}
