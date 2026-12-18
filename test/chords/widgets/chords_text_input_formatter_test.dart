import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/chords/widgets/chords_text_input_formatter.dart';

/// Types [chars] one by one at the end of the text, as the keyboard does.
String type(TextInputFormatter f, String chars, [String start = '']) {
  var v = TextEditingValue(
    text: start,
    selection: TextSelection.collapsed(offset: start.length),
  );
  for (final c in chars.split('')) {
    final text =
        v.text.substring(0, v.selection.start) +
        c +
        v.text.substring(v.selection.start);
    final next = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: v.selection.start + 1),
    );
    v = f.formatEditUpdate(v, next);
  }
  return v.text;
}

void main() {
  final fresh = ChordsTextInputFormatter();

  test('chords are separated as they are typed', () {
    expect(type(fresh, 'CGaF'), 'C G a F');
    expect(type(fresh, 'Cis7D'), 'Cis7 D');
    expect(type(fresh, 'DiAh'), 'Dis A h');
    expect(type(fresh, 'C7+G'), 'C7+ G');
    expect(type(fresh, 'AB'), 'A B');
  });

  test('a plus can follow a chord on its own, and a digit', () {
    expect(type(fresh, 'C+'), 'C+');
    expect(type(fresh, 'C+G'), 'C+ G');
    expect(type(fresh, 'Fis+a'), 'Fis+ a');
    expect(type(fresh, 'C9+'), 'C9+');
    expect(type(fresh, 'c7+'), 'c7+');
  });

  test('what is not a chord is refused', () {
    expect(type(fresh, 'X'), '');
    expect(type(fresh, '7'), '');
    expect(type(fresh, '+'), '');
    // A lone plus is for major chords only.
    expect(type(fresh, 'c+'), 'c');
    expect(type(fresh, 'cis+'), 'cis');
    expect(type(fresh, 'h+'), 'h');
    expect(type(fresh, 'C77'), 'C7');
    expect(type(fresh, 'C++'), 'C+');
    expect(type(fresh, 'E', 'C ').trim(), 'C E');
    expect(type(fresh, ' '), '');
  });

  /// What the formatter makes of [text] edited into [edited] (the cursor at
  /// [cursor] after the edit).
  TextEditingValue edit(String text, String edited, int cursor) =>
      fresh.formatEditUpdate(
        TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
        ),
        TextEditingValue(
          text: edited,
          selection: TextSelection.collapsed(offset: cursor),
        ),
      );

  test('a long text with a mistake at the end is refused at once', () {
    final text = 'C G\n' * 40;
    final watch = Stopwatch()..start();
    expect(edit(text, '${text}m', text.length + 1).text, text);
    expect(watch.elapsedMilliseconds, lessThan(100));
  });

  test('the cursor stays where the deletion was, not at its end', () {
    final out = edit('C G a ', 'C  a ', 2);
    expect(out.text, 'C a');
    expect(out.selection.baseOffset, 2);
    // Taking away the space before a chord takes the chord before it.
    final joined = edit('Gis0+ A', 'Gis0+A', 6);
    expect(joined.text, 'A');
    expect(joined.selection.baseOffset, 0);
  });

  test('a chord replaced by another of the same length is accepted', () {
    final out = edit('C a G', 'C e G', 3);
    expect(out.text, 'C e G');
  });

  test('two lines made one keep their chords apart', () {
    expect(edit('C\nG', 'CG', 1).text, 'C G');
  });

  test('typing inside the text keeps the chords apart', () {
    final out = edit('C G', 'C aG', 3);
    expect(out.text, 'C a G');
    expect(out.selection.baseOffset, 3);
  });

  test('line breaks and the spaces after them are kept when typing', () {
    expect(edit('C\n G', 'C\n G ', 5).text, 'C\n G ');
    expect(edit('C\n', 'C\n ', 3).text, 'C\n ');
  });
}
