import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../app_database.dart';
import '../encryption/encrypted_connection.dart';
import '../backup/backup_service.dart';
import '../backup/native_backup_controller.dart';
import '../encryption/key_store.dart';
import '../encryption/protected_key_store.dart';
import '../set_aside.dart';
import '../startup_report.dart';

/// The key store the running app uses: the DPAPI-encrypted file that
/// flutter_secure_storage keeps in the data folder, guarded against deletion.
final KeyStore _secureKeys = ProtectedKeyStore(SecureKeyStore(), () async {
  final dir = await getApplicationSupportDirectory();
  return File(p.join(dir.path, 'flutter_secure_storage.dat'));
});
KeyStore? get appKeyStore => _secureKeys;

/// Moves the database and key file aside (nothing is deleted) and returns the
/// folder they are now in. For the start-up error screen only.
Future<String> Function()? get setAsideOldData => () async {
  final dir = await getApplicationSupportDirectory();
  return setDataAside(dir, DateTime.now()).path;
};

/// Opens (or creates) `apparel_pos.db` in the app's own data folder, encrypted
/// with SQLCipher (E-ENC-1). The key is made on first launch and kept as described
/// on [_secureKeys]; see encrypted_connection.dart.
Future<AppDatabase> openAppDatabase() async {
  final dir = await getApplicationSupportDirectory();
  await dir.create(recursive: true);
  final file = File(p.join(dir.path, 'apparel_pos.db'));
  return AppDatabase(await openEncryptedDatabase(file, _secureKeys));
}

/// Records whether the app started ([error] is null) in the data folder.
Future<void> recordStartup(Object? error) async {
  try {
    writeStartupReport(await getApplicationSupportDirectory(), error);
  } on Object {
    // No data folder to write into; the screen still shows the error.
  }
}

/// The backup controller for the running app: backs up and restores the file
/// opened by [openAppDatabase].
Future<BackupController?> openBackupController(
  AppDatabase db,
  String Function() newId,
) async {
  final dir = await getApplicationSupportDirectory();
  final file = File(p.join(dir.path, 'apparel_pos.db'));
  return NativeBackupController(
    db,
    file,
    _secureKeys,
    BackupService(db, file, _secureKeys, newId: newId),
  );
}
