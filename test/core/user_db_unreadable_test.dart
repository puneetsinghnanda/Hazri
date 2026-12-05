import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hazri/core/db/user_db.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

/// PRD 1.9 as amended 2026-12-02: Android's backup brings `user.db` back on a
/// reinstall, so a damaged one would come back every time. One that cannot be
/// read is moved aside, never deleted, and the app starts with a clean one.
void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('hazri_db'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('a damaged user.db is set aside with its journal files, not deleted', () async {
    final file = File(p.join(dir.path, 'user.db'))..writeAsStringSync('not a database at all' * 200);
    File('${file.path}-wal').writeAsStringSync('x');
    final setAside = await UserDb.setAsideIfUnreadable(file, now: DateTime(2026, 12, 2, 9));
    expect(setAside, isNotNull);
    expect(file.existsSync(), isFalse);
    expect(File('${file.path}-wal').existsSync(), isFalse);
    expect(File(setAside!).readAsStringSync(), startsWith('not a database'));
    expect(p.basename(setAside), 'user.db.unreadable-20261202-090000');
  });

  test('a healthy user.db, and none at all, are left alone', () async {
    final file = File(p.join(dir.path, 'user.db'));
    expect(await UserDb.setAsideIfUnreadable(file), isNull);
    sqlite3.open(file.path)
      ..execute('CREATE TABLE t (x INTEGER); INSERT INTO t VALUES (1);')
      ..close();
    expect(await UserDb.setAsideIfUnreadable(file), isNull);
    expect(file.existsSync(), isTrue);
  });
}
