// Where the database key is kept. On Windows it is a file in the app's data
// folder, encrypted with Windows DPAPI for the signed-in Windows user, written
// by `flutter_secure_storage` (ADR-0003 point 13): out of the database file and
// out of the repository. Tests use the in-memory store.
import 'dart:typed_data';

import 'package:core_domain/core_domain.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Keeps one 32-byte database key.
abstract class KeyStore {
  /// The stored key, or null if there is none.
  Future<Uint8List?> read();

  /// Stores [key] (32 bytes), replacing any earlier one.
  Future<void> write(Uint8List key);
}

/// The key through `flutter_secure_storage`, stored as 64 hex digits. The
/// automated tests do not exercise it; the installer smoke test does on Windows.
/// Use it inside a ProtectedKeyStore.
class SecureKeyStore implements KeyStore {
  SecureKeyStore({
    FlutterSecureStorage? storage,
    this.name = 'apparel_pos_db_key',
  }) : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  final String name;

  @override
  Future<Uint8List?> read() async {
    final text = await _storage.read(key: name);
    if (text == null || text.length != RecoveryKey.keyBytes * 2) {
      return null;
    }
    final out = Uint8List(RecoveryKey.keyBytes);
    for (var i = 0; i < out.length; i++) {
      final b = int.tryParse(text.substring(i * 2, i * 2 + 2), radix: 16);
      if (b == null) {
        return null;
      }
      out[i] = b;
    }
    return out;
  }

  @override
  Future<void> write(Uint8List key) =>
      _storage.write(key: name, value: RecoveryKey.hex(key));
}

/// A key kept in memory only: for tests.
class MemoryKeyStore implements KeyStore {
  MemoryKeyStore([Uint8List? key])
    : _key = key == null ? null : Uint8List.fromList(key);

  Uint8List? _key;

  @override
  Future<Uint8List?> read() async =>
      _key == null ? null : Uint8List.fromList(_key!);

  @override
  Future<void> write(Uint8List key) async => _key = Uint8List.fromList(key);
}
