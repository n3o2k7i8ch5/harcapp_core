import 'dart:ffi';
import 'dart:io';

import 'package:flutter/foundation.dart';

/// `AAUDIO_POLICY_NEVER` of AAudio.
const int _never = 1;

/// Turns off AAudio's MMAP path for every stream this app opens later: low
/// latency then goes through the system's fast mixer. Some phones break MMAP
/// (seen on a Samsung: the stream stops as it starts), and the fast mixer is
/// nearly as quick. The audio engine loads the same libaaudio.so, so the
/// setting reaches it (Oboe turns MMAP off the same way). Nothing off Android.
void disableAndroidMmap() {
  if (!Platform.isAndroid) return;
  try {
    final setPolicy = DynamicLibrary.open('libaaudio.so')
        .lookupFunction<Int32 Function(Int32), int Function(int)>(
          'AAudio_setMMapPolicy',
        );
    final result = setPolicy(_never);
    if (result != 0) debugPrint('AAudio: cannot turn MMAP off: $result');
  } catch (e) {
    // An old Android, without the call: it has no MMAP either.
    debugPrint('AAudio: cannot turn MMAP off: $e');
  }
}
