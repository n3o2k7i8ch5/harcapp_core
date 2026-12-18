import 'package:flutter/material.dart';
import 'text_field_chords.dart';

/// [TextFieldChords] o szerokości dopasowanej do wpisanego tekstu (nie
/// węższe niż [minWidth]).
class TextFieldFitChords extends StatefulWidget {

  final double minWidth;
  final InputDecoration? decoration;
  final TextStyle? style;
  final TextAlign textAlign;
  final TextDirection? textDirection;
  final Locale? locale;
  final StrutStyle? strutStyle;
  final int? minLines;
  final int? maxLines;
  final FocusNode? focusNode;
  final bool expands;
  final TextEditingController? controller;
  final bool autofocus;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final TextInputType? keyboardType;

  const TextFieldFitChords({
    this.minWidth = 30,
    this.decoration,
    this.style,
    this.textAlign = TextAlign.start,
    this.textDirection,
    this.locale,
    this.strutStyle,
    this.minLines,
    this.maxLines,
    this.focusNode,
    this.expands = false,
    this.controller,
    this.autofocus = false,
    this.enabled = true,
    this.onChanged,
    this.keyboardType,
    super.key,
  });

  @override
  State<TextFieldFitChords> createState() => _TextFieldFitChordsState();
}

class _TextFieldFitChordsState extends State<TextFieldFitChords>{

  /// Własny kontroler, gdy [TextFieldFitChords.controller] nie podano.
  TextEditingController? _ownController;

  TextEditingController get _controller =>
      widget.controller ?? _ownController!;

  @override
  void initState() {
    super.initState();
    if (widget.controller == null) _ownController = TextEditingController();
  }

  @override
  void didUpdateWidget(TextFieldFitChords oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller == null && oldWidget.controller != null)
      _ownController = TextEditingController.fromValue(
        oldWidget.controller!.value,
      );
    else if (widget.controller != null && oldWidget.controller == null) {
      _ownController!.dispose();
      _ownController = null;
    }
  }

  @override
  void dispose() {
    _ownController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {

    TextFieldChords textField = TextFieldChords(
      style: widget.style,
      strutStyle: widget.strutStyle,
      decoration: widget.decoration,
      controller: _controller,
      minLines: widget.minLines,
      maxLines: widget.maxLines,
      focusNode: widget.focusNode,
      expands: widget.expands,
      autofocus: widget.autofocus,
      onChanged: (String text){
        setState(() {});
        widget.onChanged?.call(text);
      },
      enabled: widget.enabled,
      keyboardType: widget.keyboardType,
      textAlign: widget.textAlign,
    );

    TextSpan ts = TextSpan(style: widget.style, text: _controller.text);
    TextPainter tp = TextPainter(
      text: ts,
      textAlign: widget.textAlign,
      textDirection: widget.textDirection ?? TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      locale: widget.locale,
      strutStyle: widget.strutStyle,
    );

    tp.layout();
    var textWidth = 1.15*tp.width;

    if ( textWidth < widget.minWidth )
      textWidth = widget.minWidth;

    return Container(
      width: textWidth,
      child: textField
    );
  }
}
