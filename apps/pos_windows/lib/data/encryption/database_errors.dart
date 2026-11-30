// Why the database could not be opened. Plain Dart, so the start-up error
// screen can use these in the web preview too. None of them carries the key.

/// The SQLite library in use is not SQLCipher, so nothing would be encrypted.
final class EncryptionUnavailable implements Exception {
  @override
  String toString() =>
      'EncryptionUnavailable: this build has no SQLCipher, so the database '
      'cannot be encrypted';
}

/// A database file exists but its key is not in the key store.
final class KeyMissing implements Exception {
  @override
  String toString() =>
      'KeyMissing: the database file exists but its key is not in this '
      'computer\'s saved key file. Restore a backup with the recovery key';
}

/// A new key was written but did not read back, so no database was made with it.
final class KeyNotSaved implements Exception {
  @override
  String toString() =>
      'KeyNotSaved: this computer did not keep the new database key, so no '
      'database was created';
}

/// The key does not open the database (or the file is not a database at all:
/// SQLite cannot tell the two apart).
final class WrongDatabaseKey implements Exception {
  WrongDatabaseKey([this.detail]);

  final String? detail;

  @override
  String toString() =>
      'WrongDatabaseKey: the key does not open this database'
      '${detail == null ? '' : ' ($detail)'}';
}

/// The database could not be read for a reason other than the key.
final class DatabaseUnreadable implements Exception {
  DatabaseUnreadable([this.detail]);

  final String? detail;

  @override
  String toString() =>
      'DatabaseUnreadable: the database could not be read'
      '${detail == null ? '' : ' ($detail)'}';
}

/// The saved key file is there but could not be read.
final class KeyUnreadable implements Exception {
  KeyUnreadable(this.detail);

  final String detail;

  @override
  String toString() =>
      'KeyUnreadable: the saved database key could not be read. The key file '
      'was kept ($detail)';
}
