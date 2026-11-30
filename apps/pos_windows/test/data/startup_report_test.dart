// The start-up report is what the installer smoke test and a support call read.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pos_windows/data/startup_report.dart';

void main() {
  late Directory dir;

  setUp(() => dir = Directory.systemTemp.createTempSync('startup_report_'));
  tearDown(() => dir.deleteSync(recursive: true));

  String read() => File('${dir.path}/$startupReportName').readAsStringSync();

  test('a good start says ok, and a later one replaces it', () {
    writeStartupReport(dir, StateError('first'));
    writeStartupReport(dir, null);
    expect(read(), 'ok');
  });

  test('a failed start says why', () {
    writeStartupReport(dir, StateError('no such vfs'));
    expect(read(), startsWith('failed: '));
    expect(read(), contains('no such vfs'));
  });

  test('anything shaped like the database key is removed', () {
    final hex = 'aB' * 32;
    writeStartupReport(dir, StateError('PRAGMA key = "x\'$hex\'"'));
    expect(read(), isNot(contains(hex)));
    expect(read(), contains('[removed]'));
  });

  test('never throws, even when it cannot write', () {
    final gone = Directory('${dir.path}/not/there');
    expect(() => writeStartupReport(gone, null), returnsNormally);
  });
}
