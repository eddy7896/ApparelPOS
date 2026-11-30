// Starting again after a database that will not open: everything is moved into
// one folder, nothing is deleted.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pos_windows/data/set_aside.dart';

void main() {
  late Directory dir;

  setUp(() => dir = Directory.systemTemp.createTempSync('set_aside_'));
  tearDown(() => dir.deleteSync(recursive: true));

  File at(String name) => File('${dir.path}/$name');
  final now = DateTime(2026, 11, 30, 9, 5, 7);

  test('moves the database, its journals and the key file together', () {
    for (final name in dataFileNames) {
      at(name).writeAsStringSync(name);
    }
    at('other.txt').writeAsStringSync('stays');
    final aside = setDataAside(dir, now);
    expect(aside.path, endsWith('set-aside-20261130-090507'));
    for (final name in dataFileNames) {
      expect(at(name).existsSync(), isFalse, reason: name);
      expect(File('${aside.path}/$name').readAsStringSync(), name);
    }
    expect(at('other.txt').existsSync(), isTrue);
  });

  test('a second time in the same second does not overwrite the first', () {
    at('apparel_pos.db').writeAsStringSync('one');
    final first = setDataAside(dir, now);
    at('apparel_pos.db').writeAsStringSync('two');
    final second = setDataAside(dir, now);
    expect(second.path, isNot(first.path));
    expect(File('${first.path}/apparel_pos.db').readAsStringSync(), 'one');
    expect(File('${second.path}/apparel_pos.db').readAsStringSync(), 'two');
  });

  test('if one file cannot be moved, those already moved go back', () {
    at('apparel_pos.db').writeAsStringSync('db');
    at('flutter_secure_storage.dat').writeAsStringSync('key');
    var moves = 0;
    expect(
      () => setDataAside(
        dir,
        now,
        move: (file, to) {
          if (++moves == 2) {
            throw const FileSystemException('locked');
          }
          file.renameSync(to);
        },
      ),
      throwsA(isA<FileSystemException>()),
    );
    expect(at('apparel_pos.db').readAsStringSync(), 'db');
    expect(at('flutter_secure_storage.dat').readAsStringSync(), 'key');
  });
}
