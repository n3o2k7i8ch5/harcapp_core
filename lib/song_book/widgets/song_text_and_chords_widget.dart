import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:harcapp_core/comm_classes/color_pack.dart';
import 'package:harcapp_core/comm_widgets/app_card.dart';
import 'package:harcapp_core/comm_widgets/simple_button.dart';
import 'package:harcapp_core/song_book/providers.dart';
import 'package:harcapp_core/values/dimen.dart';

/// The words of a song with its chords, in a card of its own: the chords in a
/// column beside the words (after them when [chordsTrailing], as in the song
/// book), line against line, the text as big as fits the width. It scrolls
/// when it is long; the button that hides it waits at the end of the text.
class SongTextAndChordsWidget extends StatelessWidget {
  final String text;
  final String chords;
  final bool chordsTrailing;
  final VoidCallback onHide;

  const SongTextAndChordsWidget({
    required this.text,
    required this.chords,
    required this.chordsTrailing,
    required this.onHide,
    super.key,
  });

  /// The margin at the sides: narrower than the page's, the card is not wide.
  static const double _sideMarg = Dimen.defMarg * 2;

  /// The space between the two columns.
  static const double _columnGap = 4;

  /// One line of one column. The margin at the card's edge is inside the
  /// cells, so the stripes can run edge to edge; [first] is the left column.
  Widget _cell(String line, TextStyle style, {required bool first}) => Padding(
    padding: EdgeInsets.fromLTRB(
      first ? _sideMarg / 2 : _columnGap / 2,
      1,
      first ? _columnGap / 2 : _sideMarg / 2,
      1,
    ),
    // An empty line still has the height of a line.
    child: Text(line.isEmpty ? ' ' : line, style: style),
  );

  @override
  Widget build(BuildContext context) => Material(
    color: cardEnab_(context),
    borderRadius: BorderRadius.circular(AppCard.bigRadius),
    clipBehavior: Clip.hardEdge,
    child: LayoutBuilder(
      builder: (context, constraints) {
        final hasChords = chords.trim().isNotEmpty;
        final size =
            TextSizeProvider.defFontSize *
            TextSizeProvider.fits(
              constraints.maxWidth,
              MediaQuery.textScalerOf(context),
              text,
              // With no chords their column still holds a space per line.
              hasChords ? chords : ' ',
              '',
              TextSizeProvider.defFontSize,
              // The cells' margins: half a side margin at each edge, and the
              // gap between the columns.
              horizontalPadding: _sideMarg + _columnGap,
            );
        final style = TextSizeProvider.songTextStyle(
          size,
          color: textEnab_(context),
        );
        final textLines = text.split('\n');
        final chordLines = hasChords ? chords.split('\n') : <String>[];
        final lines = max(textLines.length, chordLines.length);
        textLines.addAll(List.filled(lines - textLines.length, ''));
        chordLines.addAll(List.filled(lines - chordLines.length, ''));
        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          // The stripes run to the card's edges; the lines keep the margin.
          child: Column(
            children: [
              Table(
                defaultVerticalAlignment: TableCellVerticalAlignment.top,
                columnWidths: {
                  chordsTrailing ? 0 : 1: const FlexColumnWidth(),
                  chordsTrailing ? 1 : 0: const IntrinsicColumnWidth(),
                },
                children: [
                  for (int i = 0; i < lines; i++)
                    TableRow(
                      // Every other line on a gray ground, to follow it by eye.
                      decoration: BoxDecoration(
                        color: i.isOdd ? background_(context) : null,
                      ),
                      children: [
                        _cell(
                          chordsTrailing ? textLines[i] : chordLines[i],
                          style,
                          first: true,
                        ),
                        _cell(
                          chordsTrailing ? chordLines[i] : textLines[i],
                          style,
                          first: false,
                        ),
                      ],
                    ),
                ],
              ),
              // Only at the very end of the text: scroll all the way down.
              SizedBox(
                width: double.infinity,
                child: SimpleButton.from(
                  context: context,
                  icon: MdiIcons.chevronUp,
                  text: 'Ukryj',
                  dense: true,
                  margin: EdgeInsets.zero,
                  radius: 0,
                  onTap: onHide,
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}

/// The button that shows the song's words, in a card of its own so it stands
/// apart from the player above it.
class ShowSongTextAndChordsButton extends StatelessWidget {
  final VoidCallback onTap;

  const ShowSongTextAndChordsButton({required this.onTap, super.key});

  @override
  Widget build(BuildContext context) => Material(
    color: cardEnab_(context),
    borderRadius: BorderRadius.circular(AppCard.bigRadius),
    clipBehavior: Clip.hardEdge,
    child: SimpleButton.from(
      context: context,
      icon: MdiIcons.textBoxOutline,
      text: 'Pokaż tekst i chwyty',
      dense: true,
      onTap: onTap,
    ),
  );
}
