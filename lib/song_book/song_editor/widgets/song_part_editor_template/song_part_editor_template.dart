import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:harcapp_core/comm_classes/app_text_style.dart';
import 'package:harcapp_core/comm_classes/color_pack.dart';
import 'package:harcapp_core/comm_widgets/animated_child_slider.dart';
import 'package:harcapp_core/comm_widgets/app_button.dart';
import 'package:harcapp_core/comm_widgets/app_card.dart';
import 'package:harcapp_core/comm_widgets/app_scaffold.dart';
import 'package:harcapp_core/comm_widgets/chord_shifter.dart';
import 'package:harcapp_core/comm_widgets/simple_button.dart';
import 'package:harcapp_core/comm_widgets/text_field_fit.dart';
import 'package:harcapp_core/comm_widgets/text_field_fit_chords.dart';
import 'package:harcapp_core/values/dimen.dart';
import 'package:linked_scroll_controller/linked_scroll_controller.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:provider/provider.dart';

import '../../common.dart';
import '../../song_draft.dart';
import 'errors.dart';
import '../../providers.dart';
import 'providers.dart';
import 'line_layers.dart';

class SongPartEditorTemplate extends StatefulWidget{

  //final SongPart songPart;
  final String? initText;
  final String? initChord;
  final bool? initShifted;
  final bool isRefren;

  final void Function(String, int)? onTextChanged;
  final void Function(String, int)? onChordsChanged;
  final void Function(bool)? onShiftedChanged;

  final Widget Function(BuildContext, SongPartEditorTemplateState)? topBuilder;
  final Widget Function(BuildContext, SongPartEditorTemplateState)? bottomBuilder;

  final double elevation;

  const SongPartEditorTemplate(
      {this.initText,
        this.initChord,
        this.initShifted,

        required this.isRefren,

        this.onTextChanged,
        this.onChordsChanged,
        this.onShiftedChanged,

        this.topBuilder,
        this.bottomBuilder,

        this.elevation = AppCard.bigElevation,

        Key? key
      }):super(key: key);

  @override
  State<StatefulWidget> createState() => SongPartEditorTemplateState();
}


class SongPartEditorTemplateState extends State<SongPartEditorTemplate>{

  String? get initText => widget.initText;
  String? get initChord => widget.initChord;
  bool? get initShifted => widget.initShifted;

  bool get isRefren => widget.isRefren;

  void Function(String, int)? get onTextChanged => widget.onTextChanged;
  void Function(String, int)? get onChordsChanged => widget.onChordsChanged;
  void Function(bool)? get onShiftedChanged => widget.onShiftedChanged;

  //late bool showErrBar;

  late LinkedScrollControllerGroup _controllers;
  late ScrollController textScrollController;
  late ScrollController chordsScrollController;

  @override
  void initState() {

    _controllers = LinkedScrollControllerGroup();
    textScrollController = _controllers.addAndGet();
    chordsScrollController = _controllers.addAndGet();

    super.initState();
  }

  @override
  void dispose() {
    textScrollController.dispose();
    chordsScrollController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppScaffold(
    backgroundColor: Colors.transparent,
    body: AppCard(
        radius: AppCard.bigRadius,
        elevation: widget.elevation,
        padding: EdgeInsets.zero,
        child: MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (context) => TextProvider(text: initText??'')),
            ChangeNotifierProvider(create: (context) => ChordsProvider(chords: initChord??'')),
            ChangeNotifierProvider(create: (context) => TextShiftProvider(shifted: initShifted??isRefren, onChanged: onShiftedChanged)),
            ChangeNotifierProvider(create: (context) => ErrorProvider<ChordsMissingError>(init: (errProv) => ChordsMissingError.handleNotifyErrors(context, errProv))),
            ChangeNotifierProvider(create: (context) => ErrorProvider<TextTooLongError>(init: (errProv) => TextTooLongError.handleNotifyErrors(context, errProv))),
          ],
          builder: (context, _) => Column(
            children: [

              if(widget.topBuilder!=null) widget.topBuilder!(context, this),

              Expanded(
                  child: LayoutBuilder(
                    builder: (context, boxConstraints) => Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[

                        Expanded(
                            child: SongTextWidget(
                                isRefren: isRefren,
                                scrollController: textScrollController,
                                onChanged: (text, errCount) => onTextChanged?.call(text, errCount)
                            )
                        ),

                        SongChordsWidget(
                            isRefren: isRefren,
                            scrollController: chordsScrollController,
                            onChanged: (text, errCount) => onChordsChanged?.call(text, errCount)
                        )

                      ],
                    ),
                  )
              ),

              if(widget.bottomBuilder!=null) widget.bottomBuilder!(context, this),

            ],
          ),
        )
    ),
  );

}

TextStyle _textStyle(BuildContext context) => EditorLines.style(context, color: textEnab_(context));

TextStyle _hintStyle(BuildContext context) => EditorLines.style(context, color: hintEnab_(context));

InputDecoration _inputDecoration(BuildContext context, String hintText) => InputDecoration(
  hintText: hintText,
  hintStyle: _hintStyle(context),
  border: InputBorder.none,
  isCollapsed: true,
  contentPadding: EdgeInsets.zero,
);

class SongTextWidget extends StatefulWidget{
  
  final bool isRefren;
  final ScrollController scrollController;
  final void Function(String, int)? onChanged;

  const SongTextWidget({
    required this.isRefren,
    required this.scrollController,
    required this.onChanged,
  });

  @override
  State<StatefulWidget> createState() => _SongTextWidgetState();

}

class _SongTextWidgetState extends State<SongTextWidget>{

  bool get isRefren => widget.isRefren;
  ScrollController get scrollController => widget.scrollController;
  late TextEditingController textController;

  late FocusNode focusNode;

  void onChanged(){
    TextProvider.notify_(context);
    int errorCount = handleAllErrors(context);
    widget.onChanged?.call(textController.text, errorCount);
  }

  @override
  void initState() {

    textController = TextProvider.of(context).controller;

    focusNode = FocusNode();
    focusNode.addListener(() {
      if(focusNode.hasFocus)
        return;

      if(!mounted)
        return;

      textController.text = SongDraft.correctPartText(textController.text);
    });

    textController.addListener(onChanged);
    super.initState();
  }

  @override
  void dispose() {
    textController.removeListener(onChanged);
    focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _EditorFieldCard<TextTooLongError>(
    atStart: true,
    focusNode: focusNode,
    scrollController: scrollController,
    child: Consumer<TextShiftProvider>(
      builder: (context, provider, child) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedContainer(
              duration: Duration(milliseconds: 300),
              curve: Curves.easeOutQuad,
              width: provider.shifted?Dimen.iconSize + Dimen.iconMarg:0
          ),
          // The field is at least as wide as the card, so that a click
          // anywhere to the right of a line puts the cursor at its end.
          Expanded(child: LayoutBuilder(builder: (context, constraints) => SingleChildScrollView(
              physics: BouncingScrollPhysics(),
              scrollDirection: Axis.horizontal,
              child: TextFieldFit(
                  style: _textStyle(context),
                  strutStyle: EditorLines.strut(context),
                  decoration: _inputDecoration(context, 'Słowa ${isRefren?'refrenu':'zwrotki'}'),
                  minLines: EditorLines.count(context),
                  maxLines: null,
                  focusNode: focusNode,
                  autofocus: false,
                  minWidth: max(Dimen.iconFootprint*2, constraints.maxWidth),
                  inputFormatters: [FilteringTextInputFormatter.allow(allowedSongTextRegexp)],
                  controller: textController,
              )
          ))),
          const EditorLineNumbers(),
        ],
      ),
    ),
  );

}

class SongChordsWidget extends StatefulWidget{

  final bool isRefren;
  final ScrollController scrollController;
  final void Function(String, int)? onChanged;

  SongChordsWidget({
    required this.isRefren,
    required this.scrollController,
    required this.onChanged,
  });

  @override
  State<StatefulWidget> createState() => _SongChordsWidgetState();

}

class _SongChordsWidgetState extends State<SongChordsWidget>{

  bool get isRefren => widget.isRefren;
  ScrollController get scrollController => widget.scrollController;
  late TextEditingController chordsController;
  void Function(String, int)? get onChanged => widget.onChanged;

  void _onChanged(){
    // The line count and the stripes follow the number of chord lines.
    ChordsProvider.notify_(context);
    int errorCount = handleAllErrors(context);
    onChanged?.call(chordsController.text, errorCount);
  }

  late FocusNode focusNode;

  @override
  void initState() {

    chordsController = ChordsProvider.of(context).controller;

    focusNode = FocusNode();
    focusNode.addListener(() {
      if(focusNode.hasFocus)
        return;

      if(!mounted)
        return;

      chordsController.text = SongDraft.correctPartChords(chordsController.text);
    });

    chordsController.addListener(_onChanged);
    super.initState();
  }

  @override
  void dispose() {
    chordsController.removeListener(_onChanged);
    focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _EditorFieldCard<ChordsMissingError>(
    atStart: false,
    focusNode: focusNode,
    scrollController: scrollController,
    child: TextFieldFitChords(
        focusNode: focusNode,
        style: _textStyle(context),
        strutStyle: EditorLines.strut(context),
        decoration: _inputDecoration(context, 'Chwyty ${isRefren?'ref.':'zwr.'}'),
        minLines: EditorLines.count(context),
        maxLines: null,
        minWidth: CHORDS_WIDGET_MIN_WIDTH,
        controller: chordsController
    ),
  );

}

/// The card of the text field (at the start) or of the chords field (at the
/// end): scrolls with the other one, draws the lines (stripes and highlights
/// of the errors of type [T]) and focuses [focusNode] on a tap anywhere in it.
/// Square, so that the stripes run straight to its edges.
class _EditorFieldCard<T extends SongEditError> extends StatelessWidget{

  final bool atStart;
  final FocusNode focusNode;
  final ScrollController scrollController;
  final Widget child;

  const _EditorFieldCard({
    required this.atStart,
    required this.focusNode,
    required this.scrollController,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).requestFocus(focusNode),
      child: AppCard(
        borderRadius: BorderRadius.zero,
        // The side padding is inside the line layers, so that the stripes and
        // the highlights reach the edges of the card.
        padding: EdgeInsets.symmetric(vertical: Dimen.defMarg/2),
        // Straight under the top bar and over the bottom one; between the
        // two cards the same gap as at the sides, each giving half of it.
        margin: atStart
            ? EdgeInsets.only(left: AppCard.normMargVal, right: AppCard.normMargVal/2)
            : EdgeInsets.only(left: AppCard.normMargVal/2, right: AppCard.normMargVal),
        elevation: 0,
        color: background_(context),
        child: SingleChildScrollView(
          physics: BouncingScrollPhysics(),
          controller: scrollController,
          child: EditorFieldLines<T>(
            padding: EdgeInsets.symmetric(horizontal: Dimen.defMarg/2),
            hintAtEnd: !atStart,
            child: child,
          ),
        ),
      ),
    );
  }

}

class ButtonsWidget extends StatelessWidget{

  final void Function()? onCheckPressed;
  final void Function(String, int)? onChordsChanged;
  final void Function()? onAlertTap;

  /// Whether the list of errors is shown, which [onAlertTap] switches. When
  /// given, the errors button says what tapping it does.
  final bool? errorsShown;

  final bool isRefren;

  const ButtonsWidget({required this.isRefren, this.onCheckPressed, this.onChordsChanged, this.onAlertTap, this.errorsShown});

  @override
  Widget build(BuildContext context) => Row(
    children: [

      // Without [onCheckPressed] the confirming is left to whoever shows
      // the editor (e.g. a bar above it).
      if(onCheckPressed != null)
        AppButton(
            icon: Icon(MdiIcons.check),
            onTap: onCheckPressed
        ),

      isRefren?
      Padding(
        padding: EdgeInsets.all(Dimen.iconMarg),
        child: Icon(
            MdiIcons.rayStartArrow,
            color: iconDisab_(context)
        ),
      ) :
      Consumer<TextShiftProvider>(
          builder: (context, provider, child) => AppButton(
            icon: AnimatedChildSlider(
              reverse: provider.shifted,
              direction: Axis.horizontal,
              index: provider.shifted?1:0,
              children: [
                Icon(
                    MdiIcons.circleMedium,
                    color: iconEnab_(context)
                ),
                Icon(
                    MdiIcons.rayStartArrow,
                    color: iconEnab_(context)
                )
              ],
            ),
            onTap: isRefren?null:(){
              TextShiftProvider.of(context).reverseShift();
            },
          )
      ),

      Expanded(child: AnyError(
          builder: (context, errCont) => AnimatedOpacity(
            opacity: errCont==0?0:1,
            duration: Duration(milliseconds: 300),
            curve: Curves.easeOutQuad,
            child: SimpleButton(
              onTap: errCont==0?null:onAlertTap,
              padding: EdgeInsets.all(Dimen.iconMarg),
              child: errorsShown == null?
              _ErrorsCount(errCont):
              _ErrorsToggleLabel(count: errCont, shown: errorsShown!),
            ),
          )
      )),

      AppButton(
        icon: Icon(MdiIcons.chevronDoubleDown),
        tooltip: 'Tonacja w dół',
        onTap: () => _shiftChords(context, down: true),
      ),

      AppButton(
        icon: Icon(MdiIcons.chevronDoubleUp),
        tooltip: 'Tonacja w górę',
        onTap: () => _shiftChords(context, down: false),
      ),
    ],
  );

}

/// The errors button in short: an alert icon and how many there are.
class _ErrorsCount extends StatelessWidget{

  final int count;

  const _ErrorsCount(this.count);

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Icon(MdiIcons.alertCircleOutline, color: Colors.red),
      SizedBox(width: Dimen.iconMarg),
      Text('$count', style: AppTextStyle(fontWeight: weightHalfBold, color: Colors.red)),
    ],
  );

}

/// The errors button that says what it does: show or hide the list of errors,
/// with how many there are in a pill.
class _ErrorsToggleLabel extends StatelessWidget{

  final int count;
  final bool shown;

  const _ErrorsToggleLabel({required this.count, required this.shown});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Text(
        '${shown?'Chowaj':'Pokaż'} błędy',
        style: AppTextStyle(fontWeight: weightHalfBold, color: Colors.red),
      ),
      SizedBox(width: Dimen.defMarg),
      _CountPill(count, color: Colors.red),
    ],
  );

}

/// [count] in a soft pill of [color], round for a single digit, in the size
/// of the text around it.
class _CountPill extends StatelessWidget{

  static const double _height = 24;

  final int count;
  final Color color;

  const _CountPill(this.count, {required this.color});

  @override
  Widget build(BuildContext context) => Container(
    constraints: BoxConstraints(minWidth: _height),
    height: _height,
    padding: EdgeInsets.symmetric(horizontal: 8),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: color.withValues(alpha: .14),
      border: Border.all(color: color.withValues(alpha: .28)),
      borderRadius: BorderRadius.circular(_height/2),
    ),
    child: Text(
      '$count',
      style: AppTextStyle(fontWeight: weightBold, color: color, height: 1),
    ),
  );

}

void _shiftChords(BuildContext context, {required bool down}) {
  ChordsProvider provider = ChordsProvider.of(context);

  ChordShifter cs = ChordShifter(provider.chords, 0);
  if (down) {
    cs.down();
  } else {
    cs.up();
  }

  String chords = cs.getText(true);
  provider.controller.text = chords;
  provider.chords = chords;

  provider.controller.selection = TextSelection.collapsed(offset: provider.chords.length);
}
