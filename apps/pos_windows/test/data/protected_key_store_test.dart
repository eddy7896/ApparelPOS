// flutter_secure_storage_windows deletes its whole file when it cannot decrypt
// or read it. ProtectedKeyStore puts the file back: a failed read must never be
// what destroys the only copy of the key on this computer.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pos_windows/data/encryption/encrypted_connection.dart';
import 'package:pos_windows/data/encryption/key_store.dart';
import 'package:pos_windows/data/encryption/protected_key_store.dart';

/// Behaves like the plugin when it cannot read its file.
class DeletingStore implements KeyStore {
  DeletingStore(this.file, {required this.throws});

  final File file;
  final bool throws;

  void _fail() {
    file.deleteSync();
    if (throws) {
      throw const FormatException('cannot decrypt');
    }
  }

  @override
  Future<Uint8List?> read() async {
    _fail();
    return null;
  }

  @override
  Future<void> write(Uint8List key) async => _fail();
}

/// Says it saved the key, but did not.
class ForgetfulStore implements KeyStore {
  @override
  Future<Uint8List?> read() async => null;

  @override
  Future<void> write(Uint8List key) async {}
}

void main() {
  late Directory dir;
  late File keyFile;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('key_file_');
    keyFile = File('${dir.path}/flutter_secure_storage.dat')
      ..writeAsBytesSync([1, 2, 3, 4]);
  });
  tearDown(() => dir.deleteSync(recursive: true));

  ProtectedKeyStore protect(KeyStore inner) =>
      ProtectedKeyStore(inner, () async => keyFile);

  for (final throws in [true, false]) {
    test(
      'a read that deletes the key file puts it back and fails (throws: $throws)',
      () async {
        await expectLater(
          protect(DeletingStore(keyFile, throws: throws)).read(),
          throwsA(isA<KeyUnreadable>()),
        );
        expect(keyFile.readAsBytesSync(), [1, 2, 3, 4]);
      },
    );
  }

  test('a write that deletes the key file puts it back and fails', () async {
    await expectLater(
      protect(DeletingStore(keyFile, throws: true)).write(Uint8List(32)),
      throwsA(isA<KeyUnreadable>()),
    );
    expect(keyFile.readAsBytesSync(), [1, 2, 3, 4]);
  });

  test('a store that works is passed through', () async {
    final store = protect(MemoryKeyStore());
    final key = newDatabaseKey();
    await store.write(key);
    expect(await store.read(), key);
  });

  test('no database is made with a key that was not really saved', () async {
    final db = File('${dir.path}/apparel_pos.db');
    await expectLater(
      openEncryptedDatabase(db, ForgetfulStore(), inBackground: false),
      throwsA(isA<KeyNotSaved>()),
    );
    expect(db.existsSync(), isFalse);
  });
}
