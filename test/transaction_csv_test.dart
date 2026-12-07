import 'package:drift/native.dart';
import 'package:fintrack/core/csv/transaction_csv.dart';
import 'package:fintrack/core/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.addAccount('BNI', 'Bank', 100000);
    await db.addAccount('Cash', 'Tunai', 0);
  });
  tearDown(() => db.close());

  final head = csvHeader.join(';');

  test('export then import skips existing rows', () async {
    final bni = (await db.watchAccounts().first).first;
    await db.addExpense(accountId: bni.id, amount: 500, title: '=Kopi; "susu"');
    final csv = await exportTransactionsCsv(db);

    final result = await importTransactionsCsv(db, csv);

    expect(result.added, 0);
    expect(result.skipped, 1);
    expect(parseCsv(csv)[1].last, '\'=Kopi; "susu"');
    expect(await db.balanceFor(bni.id), 99500);
  });

  test('import adds transfers and updates both balances', () async {
    final accounts = await db.watchAccounts().first;
    await importTransactionsCsv(
        db, '$head\n2026-12-01;transfer;bni;Cash;25000;;Tarik tunai\n');

    expect(await db.balanceFor(accounts.first.id), 75000);
    expect(await db.balanceFor(accounts.last.id), 25000);
  });

  test('one bad row cancels the whole import', () async {
    await expectLater(
      importTransactionsCsv(
          db,
          '$head\n2026-12-01;pemasukan;BNI;;1000;Gaji;Gaji\n'
          '2026-02-31;pemasukan;BNI;;1000;Gaji;Salah tanggal\n'),
      throwsFormatException,
    );
    expect(await db.watchTransactions().first, isEmpty);
  });
}
