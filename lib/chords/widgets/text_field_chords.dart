import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'chords_text_input_formatter.dart';

/// Pole tekstowe na chwyty: da się wpisać tylko akordy, a w trakcie pisania
/// są rozdzielane pojedynczymi spacjami (zob. [ChordsTextInputFormatter]).
class TextFieldChords extends StatelessWidget {
  final TextStyle? style;
  final StrutStyle? strutStyle;
  final TextEditingController? controller;
  final InputDecoration? decoration;
  final int? minLines;
  final int? maxLines;
  final FocusNode? focusNode;
  final TextInputType? keyboardType;
  final bool expands;
  final ValueChanged<String>? onChanged;
  final bool autofocus;
  final bool enabled;
  final TextAlign textAlign;

  const TextFieldChords({
    this.style,
    this.strutStyle,
    this.controller,
    this.decoration,
    this.minLines,
    this.maxLines,
    this.focusNode,
    this.keyboardType,
    this.expands = false,
    this.onChanged,
    this.autofocus = false,
    this.enabled = true,
    this.textAlign = TextAlign.start,
    super.key,
  });

  @override
  Widget build(BuildContext context) => TextField(
    style: style,
    strutStyle: strutStyle,
    decoration: decoration,
    minLines: minLines,
    maxLines: maxLines,
    focusNode: focusNode,
    controller: controller,
    // Klawiatura „widocznego hasła” chowa podpowiedzi na telefonach, ale w
    // przeglądarce daje jednoliniowy <input>, który gubi nowe linie, gdy
    // tylko pole dostanie fokus.
    keyboardType:
        keyboardType ??
        (kIsWeb && maxLines != 1
            ? TextInputType.multiline
            : TextInputType.visiblePassword),
    // Podpowiedzi i autokorekta walczyłyby z formaterem.
    autocorrect: false,
    enableSuggestions: false,
    expands: expands,
    autofocus: autofocus,
    enabled: enabled,
    onChanged: onChanged,
    textAlign: textAlign,
    inputFormatters: const [ChordsTextInputFormatter()],
  );
}
