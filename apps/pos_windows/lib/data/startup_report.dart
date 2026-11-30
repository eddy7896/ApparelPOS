// What happened at the last start, as a small text file in the data folder:
// `ok`, or `failed:` and the error. The installer smoke test reads it (a window
// that stays open proves nothing: the error screen stays open too), and so can
// whoever is helping on the phone. It never holds the database key.
import 'dart:io';

import 'package:path/path.dart' as p;

const String startupReportName = 'startup-status.txt';

/// 64 hex digits in a row: the shape of the database key.
final RegExp _keyShaped = RegExp('[0-9a-fA-F]{64}');

/// Writes the report into [dir]; [error] is null for a good start. Never throws:
/// a report must not be why the app fails.
void writeStartupReport(Directory dir, Object? error) {
  try {
    final text = error == null
        ? 'ok'
        : 'failed: ${error.toString().replaceAll(_keyShaped, '[removed]')}';
    File(p.join(dir.path, startupReportName))
        .writeAsStringSync(text, flush: true);
  } on Object {
    // Nothing useful to do.
  }
}
