// A way out when the database will not open: move it, its journals and the key
// file into one folder, so the next start is a first start (from which a backup
// can be restored). Nothing is deleted, and they stay together.
import 'dart:io';

import 'package:path/path.dart' as p;

const List<String> dataFileNames = [
  'apparel_pos.db',
  'apparel_pos.db-wal',
  'apparel_pos.db-shm',
  'flutter_secure_storage.dat',
];

void _rename(File file, String to) => file.renameSync(to);

/// Moves the data files in [dataDir] into a new `set-aside-<time>` folder and
/// returns it. All or nothing: if a file cannot be moved (it is open, say), the
/// ones already moved are put back and the error is rethrown.
Directory setDataAside(
  Directory dataDir,
  DateTime now, {
  void Function(File file, String to) move = _rename,
}) {
  String two(int n) => n.toString().padLeft(2, '0');
  final stamp =
      '${now.year}${two(now.month)}${two(now.day)}-'
      '${two(now.hour)}${two(now.minute)}${two(now.second)}';
  var target = Directory(p.join(dataDir.path, 'set-aside-$stamp'));
  for (var n = 2; target.existsSync(); n++) {
    target = Directory(p.join(dataDir.path, 'set-aside-$stamp-$n'));
  }
  target.createSync(recursive: true);
  final moved = <String>[];
  try {
    for (final name in dataFileNames) {
      final file = File(p.join(dataDir.path, name));
      if (file.existsSync()) {
        move(file, p.join(target.path, name));
        moved.add(name);
      }
    }
  } on Object {
    for (final name in moved) {
      File(p.join(target.path, name)).renameSync(p.join(dataDir.path, name));
    }
    rethrow;
  }
  return target;
}
