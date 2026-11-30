// Guards the key file of flutter_secure_storage_windows (4.2.2). The plugin
// keeps the key in `flutter_secure_storage.dat` in the app's data folder,
// encrypted with Windows DPAPI, and deletes that file when it cannot decrypt or
// parse it. This copies the file first and puts it back if it disappears, so a
// failure that may pass (or can be looked into) does not destroy the key.
import 'dart:io';
import 'dart:typed_data';

import 'database_errors.dart';
import 'key_store.dart';

export 'database_errors.dart';

class ProtectedKeyStore implements KeyStore {
  ProtectedKeyStore(this._inner, this._keyFile);

  final KeyStore _inner;
  final Future<File> Function() _keyFile;

  @override
  Future<Uint8List?> read() => _guard(_inner.read);

  @override
  Future<void> write(Uint8List key) => _guard(() => _inner.write(key));

  Future<T> _guard<T>(Future<T> Function() action) async {
    final file = await _keyFile();
    final before = file.existsSync() ? file.readAsBytesSync() : null;
    bool putBack() {
      if (before == null || file.existsSync()) {
        return false;
      }
      file.writeAsBytesSync(before, flush: true);
      return true;
    }

    final T result;
    try {
      result = await action();
    } on Object catch (e) {
      putBack();
      throw KeyUnreadable('${e.runtimeType}: $e');
    }
    if (putBack()) {
      throw KeyUnreadable('the key library removed the file');
    }
    return result;
  }
}
