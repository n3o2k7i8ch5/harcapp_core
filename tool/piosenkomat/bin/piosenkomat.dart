import 'dart:io';

import 'package:piosenkomat/cli.dart';

/// Wejście CLI: `./run.sh …` albo `dart run bin/piosenkomat.dart …`
/// z katalogu narzędzia.
Future<void> main(List<String> args) async {
  exitCode = await runPiosenkomat(args);
}
