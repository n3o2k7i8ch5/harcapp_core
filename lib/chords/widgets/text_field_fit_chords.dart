import 'package:flutter/material.dart';
import 'text_field_chords.dart';

/// [TextFieldChords] o szerokości dopasowanej do wpisanego tekstu (nie
/// węższe niż [minWidth]).
class TextFieldFitChords extends StatefulWidget {

  final double minWidth;
  final InputDecoration? decoration;
  final TextStyle? style;
  final TextAlign? textAlign;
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
  final Function(String)? onChanged;
  final TextInputType? keyboardType;

  const TextFieldFitChords({this.minWidth = 30, this.decoration, this.style, this.textAlign, this.textDirection, this.locale, this.strutStyle, this.minLines, this.maxLines, this.focusNode, this.expands = false, this.controller, this.autofocus = false, this.enabled = true, this.onChanged, this.keyboardType});

  @override
  State<StatefulWidget> createState() => TextFieldFitChordsState();
}

class TextFieldFitChordsState extends State<TextFieldFitChords>{

  TextEditingController? _controller;

  @override
  void initState() {
    if(widget.controller == null)
      _controller = TextEditingController(text: '');
    super.initState();
  }

  @override
  Widget build(BuildContext context) {

    TextFieldChords textField = TextFieldChords(
      textStyle: widget.style,
      strutStyle: widget.strutStyle,
      decoration: widget.decoration,
      controller: widget.controller??_controller,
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
    );

    // Szerokość tekstu z TextPaintera
    TextSpan ts = TextSpan(style: textField.textStyle, text: textField.controller!.text);
    TextPainter tp = TextPainter(
      text: ts,
      textAlign: widget.textAlign ?? TextAlign.left,
      textDirection: widget.textDirection ?? TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      locale: widget.locale,
      strutStyle: widget.strutStyle,
    );

    tp.layout();
    var textWidth = 1.15*tp.width;

    // Nie węższe niż minimum
    if ( textWidth < widget.minWidth )
      textWidth = widget.minWidth;

    return Container(
      width: textWidth,
      child: textField
    );
  }
}