import 'dart:io';

import 'package:fintrack/core/database/storage_migration.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory root;
  late Directory from;
  late Directory to;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('fintrack-pindah');
    from = await Directory('${root.path}/documents').create();
    to = Directory('${root.path}/support');
  });

  tearDown(() => root.delete(recursive: true));

  test('database and receipts move together, and repeating is safe', () async {
    File('${from.path}/fintrack.sqlite').writeAsStringSync('db');
    File('${from.path}/fintrack.sqlite-wal').writeAsStringSync('wal');
    Directory('${from.path}/receipts').createSync();
    File('${from.path}/receipts/a.jpg').writeAsStringSync('foto');

    await moveDataFolder(from, to);
    await moveDataFolder(from, to);

    expect(File('${to.path}/fintrack.sqlite').readAsStringSync(), 'db');
    expect(File('${to.path}/fintrack.sqlite-wal').readAsStringSync(), 'wal');
    expect(File('${to.path}/receipts/a.jpg').readAsStringSync(), 'foto');
    expect(File('${from.path}/fintrack.sqlite').existsSync(), isFalse);
  });

  test('existing data is never overwritten', () async {
    File('${from.path}/fintrack.sqlite').writeAsStringSync('lama');
    to.createSync();
    File('${to.path}/fintrack.sqlite').writeAsStringSync('baru');

    await moveDataFolder(from, to);

    expect(File('${to.path}/fintrack.sqlite').readAsStringSync(), 'baru');
    expect(File('${from.path}/fintrack.sqlite').readAsStringSync(), 'lama');
  });
}
