import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:fintrack/core/attachments/receipt_store.dart';
import 'package:fintrack/core/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('receipt photos survive backup and restore', () async {
    final dir = await Directory.systemTemp.createTemp('struk');
    final store = ReceiptStore(Directory('${dir.path}/receipts'));
    final db = AppDatabase(NativeDatabase.memory(), receipts: store);
    addTearDown(() async {
      await db.close();
      await dir.delete(recursive: true);
    });

    await db.addAccount('Cash', 'Tunai', 10000);
    final account = (await db.watchAccounts().first).single;
    await db.addExpense(accountId: account.id, amount: 500, title: 'Parkir');
    final tx = (await db.watchTransactions().first).single;
    await store.save(tx.id, Uint8List.fromList([1, 2, 3]));

    final backup = await db.exportBackupJson();
    await store.delete(tx.id);
    await db.restoreBackupJson(backup);

    expect(await store.read(tx.id), [1, 2, 3]);
    expect(() => store.fileFor('../x'), throwsFormatException);
  });
}
