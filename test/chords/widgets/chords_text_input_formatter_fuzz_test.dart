import 'dart:math';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/chords/widgets/chords_text_input_formatter.dart';

/// A finished text: chords and line breaks, nothing half typed.
final done = RegExp(
  r'^(?:\n[ \n]*)?(?:(?:(?:[CcDdFfGg](?:is)?|[EeAaBbHh])(?:\d\+?)?|(?:[CDFG](?:is)?|[EABH])\+)[ \n]*)*$',
);

void main() {
  test(
    'whatever is typed, pasted or deleted, the text stays a list of chords',
    () {
      final rnd = Random(7);
      final f = ChordsTextInputFormatter();
      const chars = 'CcDdEeFfGgAaBbHhis0123456789+ \n';
      final problems = <String, int>{};
      final examples = <String, String>{};
      void note(String kind, String ex) {
        problems[kind] = (problems[kind] ?? 0) + 1;
        examples[kind] = (examples[kind] ?? '') + '\n      ' + ex;
      }

      for (var run = 0; run < 3000; run++) {
        var v = const TextEditingValue();
        for (var step = 0; step < 12; step++) {
          final t = v.text;
          if (!done.hasMatch(t)) break; // already reported when it arose
          // place cursor randomly
          final c = rnd.nextInt(t.length + 1);
          final kind = rnd.nextInt(5);
          String nt;
          int nsel;
          if (kind == 0 || t.isEmpty) {
            // insert char
            final ch = chars[rnd.nextInt(chars.length)];
            nt = t.substring(0, c) + ch + t.substring(c);
            nsel = c + 1;
          } else if (kind == 1) {
            // backspace
            if (c == 0) continue;
            nt = t.substring(0, c - 1) + t.substring(c);
            nsel = c - 1;
          } else if (kind == 2) {
            // paste chunk
            final len = 1 + rnd.nextInt(5);
            final chunk =
                List.generate(
                  len,
                  (_) => chars[rnd.nextInt(chars.length)],
                ).join();
            nt = t.substring(0, c) + chunk + t.substring(c);
            nsel = c + len;
          } else if (kind == 3) {
            // delete selection
            final e = min(t.length, c + 1 + rnd.nextInt(4));
            nt = t.substring(0, c) + t.substring(e);
            nsel = c;
          } else {
            // replace selection with a char
            final e = min(t.length, c + 1 + rnd.nextInt(3));
            final ch = chars[rnd.nextInt(chars.length)];
            nt = t.substring(0, c) + ch + t.substring(e);
            nsel = c + 1;
          }
          final desc =
              'k$kind "${t.replaceAll('\n', '\\n')}"@$c -> "${nt.replaceAll('\n', '\\n')}"';
          TextEditingValue out;
          try {
            out = f.formatEditUpdate(
              v,
              TextEditingValue(
                text: nt,
                selection: TextSelection.collapsed(offset: nsel),
              ),
            );
          } catch (e) {
            note('crash ${e.runtimeType}', desc);
            continue;
          }
          if (!done.hasMatch(out.text))
            note(
              'invalid output',
              '$desc => "${out.text.replaceAll('\n', '\\n')}"',
            );
          if (out.text.contains('  '))
            note('double space', '$desc => "${out.text}"');
          if (out.selection.isValid &&
              (out.selection.start < 0 ||
                  out.selection.start > out.text.length))
            note(
              'cursor out of range',
              '$desc => ${out.selection.start}/${out.text.length}',
            );
          v = out;
        }
      }
      for (final k in problems.keys) {
        // shown when it fails
        final ex =
            examples[k]!.split('\n      ').where((e) => e.isNotEmpty).toList()
              ..shuffle(Random(1));
        print('$k: ${problems[k]}${ex.take(12).map((e) => "\n   $e").join()}');
      }
      expect(problems, isEmpty);
    },
  );
}
