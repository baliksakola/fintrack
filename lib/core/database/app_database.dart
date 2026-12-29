import 'dart:io';
import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import 'storage_migration.dart';
import 'tables.dart';
import '../attachments/receipt_store.dart';

part 'app_database.g.dart';

final databaseProvider = Provider<AppDatabase>((ref) =>
    throw UnimplementedError('Database provider not initialized'));

@DriftDatabase(tables: [Accounts, FinanceTransactions, LedgerEntries, Transfers, Budgets, Bills, Debts, DebtPayments, FinancialGoals, RecurringTransactions, CustomCategories])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor, {this.receipts});

  /// null pada pengujian yang tidak memakai foto struk.
  final ReceiptStore? receipts;

  static const _uuid = Uuid();

  static Future<AppDatabase> open() async {
    var dir = await getApplicationDocumentsDirectory();
    // Di iPhone folder Documents terlihat di aplikasi File (untuk backup).
    if (Platform.isIOS) {
      final hidden = await getApplicationSupportDirectory();
      await moveDataFolder(dir, hidden);
      dir = hidden;
    }
    final file = File(p.join(dir.path, 'fintrack.sqlite'));
    return AppDatabase(
      NativeDatabase.createInBackground(file),
      receipts: ReceiptStore(Directory(p.join(dir.path, 'receipts'))),
    );
  }

  @override
  int get schemaVersion => 10;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await customStatement('PRAGMA foreign_keys = ON');
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.createTable(budgets);
      }
      if (from < 3) {
        await m.createTable(bills);
      }
      if (from < 4) {
        await m.createTable(debts);
        await m.createTable(debtPayments);
      }
      if (from < 5) {
        await m.addColumn(bills, bills.recurrenceEndDate);
      }
      if (from < 6) {
        await m.createTable(financialGoals);
      }
      if (from < 9) {
        await m.addColumn(bills, bills.paymentTransactionId);
      }
      if (from < 8) {
        final existingRecurringTable = await customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'recurring_transactions'",
        ).get();
        if (existingRecurringTable.isEmpty) {
          await m.createTable(recurringTransactions);
        }
      }
      if (from < 10) {
        await m.createTable(customCategories);
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
      await customStatement('PRAGMA journal_mode = WAL');
    },
  );


  Stream<List<CustomCategory>> watchCustomCategories() =>
      (select(customCategories)
        ..orderBy([(c) => OrderingTerm.asc(c.name)])).watch();

  Future<List<String>> customCategoryNames(String type) async =>
      (await (select(customCategories)
            ..where((c) => c.type.equals(type))
            ..orderBy([(c) => OrderingTerm.asc(c.name)]))
          .get())
          .map((c) => c.name)
          .toList();

  Future<void> addCustomCategory(
    String type, String name, {List<String> reserved = const []}) async {
    final clean = name.trim();
    if ((type != 'income' && type != 'expense') ||
        clean.isEmpty || clean.length > 40 || clean.startsWith('goal:')) {
      throw ArgumentError('Nama kategori harus 1 sampai 40 karakter.');
    }
    final taken = [...reserved, ...await customCategoryNames(type)];
    if (taken.any((n) => n.toLowerCase() == clean.toLowerCase())) {
      throw ArgumentError('Kategori sudah ada.');
    }
    await into(customCategories).insert(
        CustomCategoriesCompanion.insert(type: type, name: clean));
  }

  /// Transaksi lama tetap menyimpan nama kategorinya.
  Future<void> deleteCustomCategory(String type, String name) =>
      (delete(customCategories)
            ..where((c) => c.type.equals(type) & c.name.equals(name)))
          .go();

  Stream<List<Debt>> watchDebts() =>
      (select(debts)..orderBy([
        (d) => OrderingTerm.asc(d.dueDate),
        (d) => OrderingTerm.desc(d.createdAt),
      ])).watch();

  Future<void> addDebt({
    required String direction,
    required String partyName,
    required String title,
    required int amount,
    DateTime? dueDate,
    String? notes,
  }) async {
    if (!['payable', 'receivable'].contains(direction) ||
        partyName.trim().isEmpty || title.trim().isEmpty || amount <= 0) {
      throw ArgumentError('Data utang/piutang tidak valid.');
    }
    await into(debts).insert(DebtsCompanion.insert(
      id: _uuid.v4(),
      direction: direction,
      partyName: partyName.trim(),
      title: title.trim(),
      amount: amount,
      dueDate: Value(dueDate == null
          ? null
          : DateTime(dueDate.year, dueDate.month, dueDate.day)),
      notes: Value(notes?.trim().isEmpty == true ? null : notes?.trim()),
      createdAt: DateTime.now(),
    ));
  }

  Future<int> debtRemaining(String debtId) async {
    final debt = await (select(debts)..where((d) => d.id.equals(debtId)))
        .getSingleOrNull();
    if (debt == null) throw StateError('Data utang/piutang tidak ditemukan.');
    final paid = await (selectOnly(debtPayments)
      ..addColumns([debtPayments.amount.sum()])
      ..where(debtPayments.debtId.equals(debtId))).getSingle();
    return debt.amount - (paid.read(debtPayments.amount.sum()) ?? 0);
  }

  Future<void> addDebtPayment({
    required String debtId,
    required String accountId,
    required int amount,
  }) async {
    if (amount <= 0) throw ArgumentError('Nominal pembayaran harus lebih dari nol.');

    await transaction(() async {
      // Validate the outstanding amount inside the same transaction as the
      // payment insert, preventing concurrent payments from overpaying a debt.
      final debt = await (select(debts)..where((d) => d.id.equals(debtId)))
          .getSingleOrNull();
      if (debt == null) throw StateError('Data utang/piutang tidak ditemukan.');
      final account = await (select(accounts)..where((a) =>
        a.id.equals(accountId) & a.archived.equals(false))).getSingleOrNull();
      if (account == null) throw StateError('Rekening tidak ditemukan.');

      final paid = await (selectOnly(debtPayments)
        ..addColumns([debtPayments.amount.sum()])
        ..where(debtPayments.debtId.equals(debtId))).getSingle();
      final remaining = debt.amount - (paid.read(debtPayments.amount.sum()) ?? 0);
      if (amount > remaining) {
        throw ArgumentError('Pembayaran melebihi sisa kewajiban.');
      }

      final now = DateTime.now();
      final transactionId = _uuid.v4();
      final isReceivable = debt.direction == 'receivable';
      await into(financeTransactions).insert(FinanceTransactionsCompanion.insert(
        id: transactionId,
        type: isReceivable ? 'income' : 'expense',
        accountId: accountId,
        amount: amount,
        title: isReceivable
            ? 'Penerimaan piutang: ${debt.title}'
            : 'Pembayaran utang: ${debt.title}',
        category: Value(isReceivable ? 'Piutang' : 'Utang'),
        occurredAt: now,
        createdAt: now,
      ));
      await into(ledgerEntries).insert(LedgerEntriesCompanion.insert(
        id: _uuid.v4(),
        transactionId: transactionId,
        accountId: accountId,
        amountDelta: isReceivable ? amount : -amount,
        createdAt: now,
      ));
      await into(debtPayments).insert(DebtPaymentsCompanion.insert(
        id: _uuid.v4(),
        debtId: debtId,
        transactionId: transactionId,
        amount: amount,
        paidAt: now,
      ));
    });
  }

  Future<void> updateDebt({
    required String debtId,
    required String partyName,
    required String title,
    required int amount,
    DateTime? dueDate,
    String? notes,
  }) async {
    if (partyName.trim().isEmpty || title.trim().isEmpty || amount <= 0) {
      throw ArgumentError('Data utang/piutang tidak valid.');
    }
    final current = await (select(debts)..where((d) => d.id.equals(debtId))).getSingleOrNull();
    if (current == null) throw StateError('Data utang/piutang tidak ditemukan.');
    final paid = current.amount - await debtRemaining(debtId);
    if (amount < paid) {
      throw ArgumentError('Nominal baru tidak boleh lebih kecil dari total pembayaran yang sudah dilakukan.');
    }
    await (update(debts)..where((d) => d.id.equals(debtId))).write(
      DebtsCompanion(
        partyName: Value(partyName.trim()),
        title: Value(title.trim()),
        amount: Value(amount),
        dueDate: Value(dueDate == null ? null : DateTime(dueDate.year, dueDate.month, dueDate.day)),
        notes: Value(notes?.trim().isEmpty == true ? null : notes?.trim()),
      ),
    );
  }

  Future<void> deleteDebt(String debtId) async {
    final payments = await (select(debtPayments)
      ..where((p) => p.debtId.equals(debtId))).get();
    if (payments.isNotEmpty) {
      throw StateError('Data dengan riwayat pembayaran tidak dapat dihapus.');
    }
    await (delete(debts)..where((d) => d.id.equals(debtId))).go();
  }

  Stream<List<Bill>> watchBills() =>
      (select(bills)..orderBy([
        (b) => OrderingTerm.asc(b.isPaid),
        (b) => OrderingTerm.asc(b.dueDate),
      ])).watch();

  Future<void> addBill({
    required String title,
    required String category,
    required int amount,
    required DateTime dueDate,
    required bool isMonthly,
    DateTime? repeatUntil,
  }) async {
    if (title.trim().isEmpty || category.trim().isEmpty || amount <= 0) throw ArgumentError('Data tagihan tidak valid.');
    final start = DateTime(dueDate.year, dueDate.month, dueDate.day);
    final end = repeatUntil == null ? null : DateTime(repeatUntil.year, repeatUntil.month, repeatUntil.day);
    if (end != null && end.isBefore(start)) throw ArgumentError('Batas akhir pengulangan tidak boleh sebelum tanggal mulai.');
    if (end != null && !isMonthly) throw ArgumentError('Batas akhir hanya berlaku untuk tagihan bulanan.');
    final now = DateTime.now();
    DateTime occurrence(int year, int month, int day) {
      final lastDay = DateTime(year, month + 1, 0).day;
      return DateTime(year, month, day > lastDay ? lastDay : day);
    }
    await transaction(() async {
      var current = start;
      while (true) {
        if (end != null && current.isAfter(end)) break;
        await into(bills).insert(BillsCompanion.insert(
          id: _uuid.v4(), title: title.trim(), category: category.trim(), amount: amount,
          dueDate: current, isMonthly: Value(isMonthly), recurrenceEndDate: Value(end), createdAt: now,
        ));
        if (!isMonthly || end == null || (current.year == end.year && current.month == end.month)) break;
        current = occurrence(current.year, current.month + 1, start.day);
        if (current.isAfter(end)) break;
      }
    });
  }

  Future<void> markBillPaid({
    required String billId,
    required String accountId,
  }) async {
    await transaction(() async {
      // Re-read bill and account inside the write transaction so concurrent
      // taps cannot create more than one payment for the same bill.
      final bill = await (select(bills)..where((b) => b.id.equals(billId)))
          .getSingleOrNull();
      if (bill == null) throw StateError('Tagihan tidak ditemukan.');
      if (bill.isPaid) throw StateError('Tagihan sudah ditandai lunas.');
      final account = await (select(accounts)..where((a) =>
        a.id.equals(accountId) & a.archived.equals(false))).getSingleOrNull();
      if (account == null) throw StateError('Rekening tidak ditemukan.');

      final now = DateTime.now();
      final transactionId = _uuid.v4();
      await into(financeTransactions).insert(FinanceTransactionsCompanion.insert(
        id: transactionId,
        type: 'expense',
        accountId: accountId,
        amount: bill.amount,
        title: 'Pembayaran: ${bill.title}',
        category: Value(bill.category),
        occurredAt: now,
        createdAt: now,
      ));
      await into(ledgerEntries).insert(LedgerEntriesCompanion.insert(
        id: _uuid.v4(),
        transactionId: transactionId,
        accountId: accountId,
        amountDelta: -bill.amount,
        createdAt: now,
      ));
      await (update(bills)..where((b) => b.id.equals(billId))).write(
        BillsCompanion(
          isPaid: const Value(true),
          paidAt: Value(now),
          paymentTransactionId: Value(transactionId),
        ),
      );

      if (bill.isMonthly && bill.recurrenceEndDate == null) {
        final nextMonth = DateTime(bill.dueDate.year, bill.dueDate.month + 1);
        final lastDay = DateTime(nextMonth.year, nextMonth.month + 1, 0).day;
        var day = bill.dueDate.day;
        final due = bill.dueDate;
        if (day == DateTime(due.year, due.month + 1, 0).day) {
          // Jatuh di akhir bulan: bisa jadi dipotong dari tanggal 29-31.
          final series = await (select(bills)
                ..where((b) => b.title.equals(bill.title) & b.isMonthly.equals(true)))
              .get();
          for (final item in series) {
            if (item.recurrenceEndDate == null && item.dueDate.day > day) {
              day = item.dueDate.day;
            }
          }
        }
        final nextDueDate = DateTime(
          nextMonth.year,
          nextMonth.month,
          day > lastDay ? lastDay : day,
        );
        await into(bills).insert(BillsCompanion.insert(
          id: _uuid.v4(),
          title: bill.title,
          category: bill.category,
          amount: bill.amount,
          dueDate: nextDueDate,
          isMonthly: const Value(true),
          createdAt: now,
        ));
      }
    });
  }

  Future<void> updateBill({
    required String billId,
    required String title,
    required String category,
    required int amount,
    required DateTime dueDate,
  }) async {
    if (title.trim().isEmpty || category.trim().isEmpty || amount <= 0) {
      throw ArgumentError('Data tagihan tidak valid.');
    }
    final current = await (select(bills)..where((b) => b.id.equals(billId))).getSingleOrNull();
    if (current == null) throw StateError('Tagihan tidak ditemukan.');
    if (current.isPaid) throw StateError('Tagihan lunas tidak dapat diubah.');
    await (update(bills)..where((b) => b.id.equals(billId))).write(
      BillsCompanion(
        title: Value(title.trim()),
        category: Value(category.trim()),
        amount: Value(amount),
        dueDate: Value(DateTime(dueDate.year, dueDate.month, dueDate.day)),
      ),
    );
  }

  Future<void> deleteBill(String billId) =>
      (delete(bills)..where((b) => b.id.equals(billId))).go();

  Stream<List<Budget>> watchBudgetsForMonth(DateTime month) {
    final monthStart = DateTime(month.year, month.month);
    return (select(budgets)
      ..where((b) => b.month.equals(monthStart))
      ..orderBy([(b) => OrderingTerm.asc(b.category)])).watch();
  }

  Future<void> saveBudget({
    required String category,
    required int monthlyLimit,
    required DateTime month,
  }) async {
    if (category.trim().isEmpty || monthlyLimit <= 0) {
      throw ArgumentError('Kategori dan batas anggaran harus valid.');
    }
    final monthStart = DateTime(month.year, month.month);
    final existing = await (select(budgets)
      ..where((b) => b.category.equals(category.trim()) & b.month.equals(monthStart)))
      .getSingleOrNull();
    if (existing == null) {
      await into(budgets).insert(BudgetsCompanion.insert(
        id: _uuid.v4(),
        category: category.trim(),
        monthlyLimit: monthlyLimit,
        month: monthStart,
        createdAt: DateTime.now(),
      ));
    } else {
      await (update(budgets)..where((b) => b.id.equals(existing.id))).write(
        BudgetsCompanion(monthlyLimit: Value(monthlyLimit)),
      );
    }
  }

  Future<void> deleteBudget(String budgetId) =>
      (delete(budgets)..where((b) => b.id.equals(budgetId))).go();

  Future<void> addAccount(String name, String type, int openingBalance) async {
    if (name.trim().isEmpty || openingBalance < 0) {
      throw ArgumentError('Data rekening tidak valid.');
    }
    await into(accounts).insert(AccountsCompanion.insert(
      id: _uuid.v4(), name: name.trim(), type: type,
      openingBalance: Value(openingBalance), createdAt: DateTime.now(),
    ));
  }

  /// Mengubah nama, jenis, dan saldo saat ini. Selisih saldo disimpan pada
  /// saldo awal agar tidak tercatat sebagai pemasukan atau pengeluaran.
  Future<void> updateAccount(
    String id, String name, String type, int currentBalance,
  ) async {
    if (name.trim().isEmpty ||
        (currentBalance < 0 && currentBalance != await balanceFor(id))) {
      throw ArgumentError('Data rekening tidak valid.');
    }
    await transaction(() async {
      final account = await (select(accounts)..where((a) => a.id.equals(id)))
          .getSingle();
      final movement = await balanceFor(id) - account.openingBalance;
      await (update(accounts)..where((a) => a.id.equals(id))).write(
        AccountsCompanion(
          name: Value(name.trim()),
          type: Value(type),
          openingBalance: Value(currentBalance - movement),
        ),
      );
    });
  }

  Stream<List<Account>> watchArchivedAccounts() =>
      (select(accounts)..where((a) => a.archived.equals(true))
        ..orderBy([(a) => OrderingTerm.asc(a.name)])).watch();

  /// Rekening hanya boleh diarsipkan jika saldonya nol dan tidak dipakai
  /// jadwal transaksi berulang yang aktif. Riwayatnya tetap tersimpan.
  Future<void> setAccountArchived(String id, bool archived) async {
    await transaction(() async {
      if (archived) {
        if (await balanceFor(id) != 0) {
          throw StateError('Nolkan atau pindahkan saldo sebelum mengarsipkan.');
        }
        final recurring = await (select(recurringTransactions)
              ..where((r) => r.accountId.equals(id) & r.isActive.equals(true)))
            .get();
        if (recurring.isNotEmpty) {
          throw StateError('Rekening masih dipakai transaksi berulang aktif.');
        }
      }
      await (update(accounts)..where((a) => a.id.equals(id)))
          .write(AccountsCompanion(archived: Value(archived)));
    });
  }

  Stream<List<Account>> watchAccounts() =>
      (select(accounts)..where((a) => a.archived.equals(false))
        ..orderBy([(a) => OrderingTerm.asc(a.name)])).watch();

  Future<List<Account>> getAllAccounts() =>
      (select(accounts)..orderBy([(a) => OrderingTerm.asc(a.name)])).get();

  Stream<int> watchTotalBalance() => customSelect(
    'SELECT COALESCE((SELECT SUM(opening_balance) FROM accounts WHERE archived = 0), 0) + '
    'COALESCE((SELECT SUM(le.amount_delta) FROM ledger_entries le '
    'INNER JOIN accounts a ON a.id = le.account_id WHERE a.archived = 0), 0) AS total',
    readsFrom: {accounts, ledgerEntries},
  ).watch().map((rows) => rows.first.read<int>('total'));

  /// Perubahan saldo rekening aktif beserta tanggal transaksinya.
  Stream<List<(DateTime, int)>> watchBalanceChanges() {
    final query = select(ledgerEntries).join([
      innerJoin(accounts, accounts.id.equalsExp(ledgerEntries.accountId)),
      leftOuterJoin(financeTransactions,
          financeTransactions.id.equalsExp(ledgerEntries.transactionId)),
    ])
      ..where(accounts.archived.equals(false));
    return query.watch().map((rows) => [
          for (final row in rows)
            (
              row.readTableOrNull(financeTransactions)?.occurredAt ??
                  row.readTable(ledgerEntries).createdAt,
              row.readTable(ledgerEntries).amountDelta,
            ),
        ]);
  }

  /// Rekening aktif beserta saldonya: terbesar dulu, saldo nol paling akhir.
  Stream<List<(Account, int)>> watchAccountsByBalance() => customSelect(
    'SELECT a.id, a.opening_balance + COALESCE((SELECT SUM(le.amount_delta) '
    'FROM ledger_entries le WHERE le.account_id = a.id), 0) AS balance '
    'FROM accounts a WHERE a.archived = 0 '
    'ORDER BY balance = 0, balance DESC, a.name',
    readsFrom: {accounts, ledgerEntries},
  ).watch().asyncMap((rows) async {
    final byId = {for (final a in await select(accounts).get()) a.id: a};
    return [
      for (final row in rows)
        if (byId[row.read<String>('id')] case final account?)
          (account, row.read<int>('balance')),
    ];
  });

  /// Mutasi sebuah rekening: transaksi beserta perubahan saldonya.
  Stream<List<(FinanceTransaction, int)>> watchAccountLedger(
      String accountId) {
    final query = select(ledgerEntries).join([
      innerJoin(financeTransactions,
          financeTransactions.id.equalsExp(ledgerEntries.transactionId)),
    ])
      ..where(ledgerEntries.accountId.equals(accountId));
    return query.watch().map((rows) => [
          for (final row in rows)
            (
              row.readTable(financeTransactions),
              row.readTable(ledgerEntries).amountDelta,
            ),
        ]);
  }

  Stream<int> watchAccountBalance(String accountId) => customSelect(
    'SELECT COALESCE(a.opening_balance, 0) + '
    'COALESCE((SELECT SUM(le.amount_delta) FROM ledger_entries le '
    'WHERE le.account_id = a.id), 0) AS balance '
    'FROM accounts a WHERE a.id = ?',
    variables: [Variable.withString(accountId)],
    readsFrom: {accounts, ledgerEntries},
  ).watch().map((rows) => rows.first.read<int>('balance'));

  Stream<List<FinanceTransaction>> watchTransactions() =>
      (select(financeTransactions)..orderBy([(t) => OrderingTerm.desc(t.occurredAt)])).watch();

  Future<void> addIncome({
    required String accountId, required int amount,
    required String title, String? category, DateTime? date,
  }) => _addTransaction('income', accountId, amount, title, category, date);

  Future<void> addExpense({
    required String accountId, required int amount,
    required String title, String? category, DateTime? date,
  }) => _addTransaction('expense', accountId, amount, title, category, date);



  Stream<List<RecurringTransaction>> watchRecurringTransactions() =>
      (select(recurringTransactions)
        ..orderBy([(r) => OrderingTerm.asc(r.nextDueDate)])).watch();

  Future<void> addRecurringTransaction({
    required String type,
    required String accountId,
    required int amount,
    required String title,
    String? category,
    required DateTime firstDueDate,
    DateTime? endDate,
  }) async {
    if (!['income', 'expense'].contains(type) || amount <= 0 || title.trim().isEmpty) {
      throw ArgumentError('Data transaksi berulang tidak valid.');
    }
    final account = await (select(accounts)
      ..where((a) => a.id.equals(accountId) & a.archived.equals(false)))
      .getSingleOrNull();
    if (account == null) throw StateError('Rekening tidak ditemukan.');
    final first = DateTime(firstDueDate.year, firstDueDate.month, firstDueDate.day);
    final end = endDate == null ? null : DateTime(endDate.year, endDate.month, endDate.day);
    if (end != null && end.isBefore(first)) {
      throw ArgumentError('Tanggal akhir tidak boleh sebelum tanggal mulai.');
    }
    await into(recurringTransactions).insert(RecurringTransactionsCompanion.insert(
      id: _uuid.v4(),
      type: type,
      accountId: accountId,
      amount: amount,
      title: title.trim(),
      category: Value(category?.trim().isEmpty == true ? null : category?.trim()),
      nextDueDate: first,
      dayOfMonth: first.day,
      endDate: Value(end),
      createdAt: DateTime.now(),
    ));
  }

  Future<void> updateRecurringTransaction({
    required String id,
    required String type,
    required String accountId,
    required int amount,
    required String title,
    String? category,
    required DateTime nextDueDate,
    DateTime? endDate,
  }) async {
    if (!['income', 'expense'].contains(type) || amount <= 0 || title.trim().isEmpty) {
      throw ArgumentError('Data transaksi berulang tidak valid.');
    }
    final existing = await (select(recurringTransactions)
      ..where((r) => r.id.equals(id))).getSingleOrNull();
    if (existing == null) throw StateError('Jadwal transaksi tidak ditemukan.');
    final account = await (select(accounts)
      ..where((a) => a.id.equals(accountId) & a.archived.equals(false)))
      .getSingleOrNull();
    if (account == null) throw StateError('Rekening tidak ditemukan.');
    final first = DateTime(nextDueDate.year, nextDueDate.month, nextDueDate.day);
    final end = endDate == null ? null : DateTime(endDate.year, endDate.month, endDate.day);
    if (end != null && end.isBefore(first)) {
      throw ArgumentError('Tanggal akhir tidak boleh sebelum jadwal berikutnya.');
    }
    await (update(recurringTransactions)
      ..where((r) => r.id.equals(id))).write(
        RecurringTransactionsCompanion(
          type: Value(type),
          accountId: Value(accountId),
          amount: Value(amount),
          title: Value(title.trim()),
          category: Value(category?.trim().isEmpty == true ? null : category?.trim()),
          nextDueDate: Value(first),
          dayOfMonth: Value(first.day),
          endDate: Value(end),
          isActive: const Value(true),
        ),
      );
  }

  Future<void> setRecurringTransactionActive(String id, bool active) async {
    final item = await (select(recurringTransactions)
      ..where((r) => r.id.equals(id))).getSingleOrNull();
    if (item == null) throw StateError('Jadwal transaksi tidak ditemukan.');
    await (update(recurringTransactions)..where((r) => r.id.equals(id)))
      .write(RecurringTransactionsCompanion(isActive: Value(active)));
  }

  Future<void> deleteRecurringTransaction(String id) =>
      (delete(recurringTransactions)..where((r) => r.id.equals(id))).go();

  Future<int> processDueRecurringTransactions({DateTime? throughDate}) async {
    final today = throughDate == null
        ? DateTime.now()
        : DateTime(throughDate.year, throughDate.month, throughDate.day);
    final schedules = await (select(recurringTransactions)
      ..where((r) => r.isActive.equals(true) & r.nextDueDate.isSmallerOrEqualValue(today))
      ..orderBy([(r) => OrderingTerm.asc(r.nextDueDate)])).get();
    var created = 0;
    final blocked = <String>[];

    for (final schedule in schedules) {
      await transaction(() async {
        // Re-read inside the write transaction so concurrent runs cannot
        // process the same due dates from a stale schedule snapshot.
        final current = await (select(recurringTransactions)
          ..where((r) => r.id.equals(schedule.id))).getSingleOrNull();
        if (current == null ||
            !current.isActive ||
            current.nextDueDate.isAfter(today)) {
          return;
        }

        final account = await (select(accounts)..where((a) =>
          a.id.equals(current.accountId) & a.archived.equals(false))).getSingleOrNull();
        // Jadwal tetap menunggu; jadwal lain harus tetap diproses.
        if (account == null) {
          blocked.add(current.title);
          return;
        }

        var due = current.nextDueDate;
        while (!due.isAfter(today) &&
            (current.endDate == null || !due.isAfter(current.endDate!))) {
          final transactionId = _uuid.v4();
          final delta = current.type == 'income' ? current.amount : -current.amount;
          final now = DateTime.now();
          await into(financeTransactions).insert(FinanceTransactionsCompanion.insert(
            id: transactionId,
            type: current.type,
            accountId: current.accountId,
            amount: current.amount,
            title: current.title,
            category: Value(current.category),
            occurredAt: due,
            createdAt: now,
          ));
          await into(ledgerEntries).insert(LedgerEntriesCompanion.insert(
            id: _uuid.v4(),
            transactionId: transactionId,
            accountId: current.accountId,
            amountDelta: delta,
            createdAt: now,
          ));
          created++;
          final nextMonth = DateTime(due.year, due.month + 1, 1);
          final lastDay = DateTime(nextMonth.year, nextMonth.month + 1, 0).day;
          due = DateTime(nextMonth.year, nextMonth.month,
              current.dayOfMonth > lastDay ? lastDay : current.dayOfMonth);
        }

        final finished = current.endDate != null && due.isAfter(current.endDate!);
        await (update(recurringTransactions)
          ..where((r) => r.id.equals(current.id))).write(
            RecurringTransactionsCompanion(
              nextDueDate: Value(due),
              isActive: Value(!finished),
            ),
          );
      });
    }
    if (blocked.isNotEmpty) {
      throw StateError('Rekening untuk jadwal "${blocked.join('", "')}" '
          'tidak tersedia atau diarsipkan.');
    }
    return created;
  }

  Stream<List<FinancialGoal>> watchFinancialGoals() =>
      (select(financialGoals)..orderBy([(g) => OrderingTerm.asc(g.targetDate)])).watch();

  Stream<List<FinanceTransaction>> watchGoalContributions(String goalId) =>
      (select(financeTransactions)
        ..where((t) => t.category.equals('goal:$goalId'))
        ..orderBy([(t) => OrderingTerm.desc(t.occurredAt)])).watch();

  Future<void> addGoalContribution({
    required String goalId,
    required String fromAccountId,
    required String toAccountId,
    required int amount,
    String? note,
  }) async {
    if (amount <= 0 || fromAccountId == toAccountId) {
      throw ArgumentError('Nominal dan rekening setoran tidak valid.');
    }

    await transaction(() async {
      // Re-read the goal and calculate its remaining amount within the
      // transaction so simultaneous contributions cannot exceed the target.
      final goal = await (select(financialGoals)
        ..where((g) => g.id.equals(goalId))).getSingleOrNull();
      if (goal == null) throw StateError('Target tabungan tidak ditemukan.');
      if (goal.savedAmount + amount > goal.targetAmount) {
        throw ArgumentError('Setoran melebihi sisa target tabungan.');
      }
      final from = await (select(accounts)..where((a) =>
        a.id.equals(fromAccountId) & a.archived.equals(false))).getSingleOrNull();
      final to = await (select(accounts)..where((a) =>
        a.id.equals(toAccountId) & a.archived.equals(false))).getSingleOrNull();
      if (from == null || to == null) throw StateError('Rekening tidak ditemukan.');

      final transactionId = _uuid.v4();
      final now = DateTime.now();
      final title = note?.trim().isNotEmpty == true
          ? 'Setoran ${goal.title}: ${note!.trim()}'
          : 'Setoran target: ${goal.title}';
      await into(financeTransactions).insert(FinanceTransactionsCompanion.insert(
        id: transactionId, type: 'transfer', accountId: fromAccountId,
        amount: amount, title: title, category: Value('goal:$goalId'),
        occurredAt: now, createdAt: now,
      ));
      await into(transfers).insert(TransfersCompanion.insert(
        id: _uuid.v4(), transactionId: transactionId,
        fromAccountId: fromAccountId, toAccountId: toAccountId, createdAt: now,
      ));
      await into(ledgerEntries).insert(LedgerEntriesCompanion.insert(
        id: _uuid.v4(), transactionId: transactionId,
        accountId: fromAccountId, amountDelta: -amount, createdAt: now,
      ));
      await into(ledgerEntries).insert(LedgerEntriesCompanion.insert(
        id: _uuid.v4(), transactionId: transactionId,
        accountId: toAccountId, amountDelta: amount, createdAt: now,
      ));
      await (update(financialGoals)..where((g) => g.id.equals(goalId))).write(
        FinancialGoalsCompanion(savedAmount: Value(goal.savedAmount + amount)),
      );
    });
  }


  Future<void> saveFinancialGoal({
    String? goalId,
    required String title,
    required int targetAmount,
    required int savedAmount,
    required DateTime targetDate,
  }) async {
    if (title.trim().isEmpty || targetAmount <= 0 || savedAmount < 0 || savedAmount > targetAmount) {
      throw ArgumentError('Data target tabungan tidak valid.');
    }
    final normalizedDate = DateTime(targetDate.year, targetDate.month, targetDate.day);
    if (goalId == null) {
      await into(financialGoals).insert(FinancialGoalsCompanion.insert(
        id: _uuid.v4(),
        title: title.trim(),
        targetAmount: targetAmount,
        savedAmount: Value(savedAmount),
        targetDate: normalizedDate,
        createdAt: DateTime.now(),
      ));
    } else {
      await transaction(() async {
        final existing = await (select(financialGoals)
          ..where((g) => g.id.equals(goalId))).getSingleOrNull();
        if (existing == null) {
          throw StateError('Target tabungan tidak ditemukan.');
        }

        final hasContributionHistory = (await (select(financeTransactions)
          ..where((t) => t.category.equals('goal:$goalId')))
          .get()).isNotEmpty;
        if (hasContributionHistory && savedAmount != existing.savedAmount) {
          throw StateError(
            'Saldo terkumpul tidak dapat diubah manual karena target memiliki riwayat setoran.',
          );
        }
        if (targetAmount < existing.savedAmount) {
          throw ArgumentError(
            'Nominal target tidak boleh lebih kecil dari saldo yang sudah terkumpul.',
          );
        }

        await (update(financialGoals)..where((g) => g.id.equals(goalId))).write(
        FinancialGoalsCompanion(
          title: Value(title.trim()),
          targetAmount: Value(targetAmount),
          savedAmount: Value(savedAmount),
          targetDate: Value(normalizedDate),
          ),
        );
      });
    }
  }

  Future<void> deleteFinancialGoal(String goalId) async {
    final goal = await (select(financialGoals)
      ..where((g) => g.id.equals(goalId))).getSingleOrNull();
    if (goal == null) throw StateError('Target tabungan tidak ditemukan.');
    final contributions = await (select(financeTransactions)
      ..where((t) => t.category.equals('goal:$goalId'))).get();
    if (contributions.isNotEmpty) {
      throw StateError(
        'Target masih memiliki riwayat setoran. Hapus atau sesuaikan riwayat setoran terlebih dahulu.',
      );
    }
    await (delete(financialGoals)..where((g) => g.id.equals(goalId))).go();
  }

  /// Satu struk yang dipisah ke beberapa kategori. Tiap bagian menjadi
  /// pengeluaran sendiri, sehingga anggaran dan laporan tetap tepat.
  /// Semua tersimpan bersama, atau tidak sama sekali.
  Future<void> addSplitExpense({
    required String accountId,
    required List<({String category, int amount})> parts,
    String? title,
    DateTime? date,
  }) async {
    if (parts.isEmpty) throw ArgumentError('Belum ada bagian untuk disimpan.');
    final when = date ?? DateTime.now();
    final note = title?.trim() ?? '';
    await transaction(() async {
      for (final part in parts) {
        await _addTransaction('expense', accountId, part.amount,
            note.isEmpty ? part.category : note, part.category, when);
      }
    });
  }

  Future<void> _addTransaction(
    String type, String accountId, int amount, String title, String? category,
    DateTime? date,
  ) async {
    if (amount <= 0 || title.trim().isEmpty) {
      throw ArgumentError('Nominal dan deskripsi wajib valid.');
    }
    final account = await (select(accounts)
      ..where((a) => a.id.equals(accountId) & a.archived.equals(false)))
      .getSingleOrNull();
    if (account == null) throw StateError('Rekening tidak ditemukan.');
    final id = _uuid.v4();
    final now = DateTime.now();
    final delta = type == 'income' ? amount : -amount;
    await transaction(() async {
      await into(financeTransactions).insert(FinanceTransactionsCompanion.insert(
        id: id, type: type, accountId: accountId, amount: amount,
        title: title.trim(), category: Value(category),
        occurredAt: date ?? now, createdAt: now,
      ));
      await into(ledgerEntries).insert(LedgerEntriesCompanion.insert(
        id: _uuid.v4(), transactionId: id, accountId: accountId,
        amountDelta: delta, createdAt: now,
      ));
    });
  }

  Future<void> createTransfer({
    required String fromAccountId,
    required String toAccountId,
    required int amount,
    required String title,
    String? category,
    DateTime? date,
  }) async {
    if (amount <= 0 || title.trim().isEmpty || fromAccountId == toAccountId) {
      throw ArgumentError('Data transfer tidak valid.');
    }
    final from = await (select(accounts)..where((a) =>
      a.id.equals(fromAccountId) & a.archived.equals(false))).getSingleOrNull();
    final to = await (select(accounts)..where((a) =>
      a.id.equals(toAccountId) & a.archived.equals(false))).getSingleOrNull();
    if (from == null || to == null) throw StateError('Rekening tidak ditemukan.');
    final id = _uuid.v4();
    final now = DateTime.now();
    await transaction(() async {
      await into(financeTransactions).insert(FinanceTransactionsCompanion.insert(
        id: id, type: 'transfer', accountId: fromAccountId, amount: amount,
        title: title.trim(), category: Value(category),
        occurredAt: date ?? now, createdAt: now,
      ));
      await into(transfers).insert(TransfersCompanion.insert(
        id: _uuid.v4(), transactionId: id, fromAccountId: fromAccountId,
        toAccountId: toAccountId, createdAt: now,
      ));
      await into(ledgerEntries).insert(LedgerEntriesCompanion.insert(
        id: _uuid.v4(), transactionId: id, accountId: fromAccountId,
        amountDelta: -amount, createdAt: now,
      ));
      await into(ledgerEntries).insert(LedgerEntriesCompanion.insert(
        id: _uuid.v4(), transactionId: id, accountId: toAccountId,
        amountDelta: amount, createdAt: now,
      ));
    });
  }

  Future<Transfer?> transferFor(String transactionId) =>
      (select(transfers)..where((t) => t.transactionId.equals(transactionId)))
          .getSingleOrNull();

  /// [toAccountId] hanya dipakai transfer; null berarti tujuan tetap.
  /// [occurredAt] null berarti tanggal tetap.
  Future<void> updateTransaction({
    required String transactionId,
    required String accountId,
    required int amount,
    required String title,
    String? category,
    String? toAccountId,
    DateTime? occurredAt,
  }) async {
    if (amount <= 0 || title.trim().isEmpty) {
      throw ArgumentError('Nominal dan deskripsi wajib valid.');
    }

    await transaction(() async {
      // Re-read all linked records inside the write transaction so edits
      // cannot race with another operation that changes the same ledger item.
      final current = await (select(financeTransactions)
        ..where((t) => t.id.equals(transactionId))).getSingleOrNull();
      if (current == null) throw StateError('Transaksi tidak ditemukan.');
      final linkedDebtPayment = await (select(debtPayments)
        ..where((payment) => payment.transactionId.equals(transactionId)))
        .getSingleOrNull();
      if (linkedDebtPayment != null) {
        throw StateError(
          'Transaksi pembayaran utang/piutang harus dikelola melalui menu utang/piutang.',
        );
      }
      final linkedBill = await (select(bills)
        ..where((b) => b.paymentTransactionId.equals(transactionId)))
        .getSingleOrNull();
      if (linkedBill != null) {
        throw StateError(
          'Transaksi pembayaran tagihan harus dikelola melalui menu tagihan.',
        );
      }

      final goalId = current.category?.startsWith('goal:') == true
          ? current.category!.substring(5)
          : null;
      FinancialGoal? linkedGoal;
      if (goalId != null) {
        if (category != current.category) {
          throw StateError(
            'Kategori setoran target tabungan tidak dapat diubah dari riwayat transaksi.',
          );
        }
        linkedGoal = await (select(financialGoals)
          ..where((g) => g.id.equals(goalId))).getSingleOrNull();
        if (linkedGoal == null) {
          throw StateError('Target tabungan terkait tidak ditemukan.');
        }
        final updatedSavedAmount =
            linkedGoal.savedAmount - current.amount + amount;
        if (updatedSavedAmount < 0 ||
            updatedSavedAmount > linkedGoal.targetAmount) {
          throw ArgumentError(
            'Perubahan nominal melebihi batas saldo target tabungan.',
          );
        }
        await (update(financialGoals)..where((g) => g.id.equals(goalId))).write(
          FinancialGoalsCompanion(
            savedAmount: Value(updatedSavedAmount),
          ),
        );
      }

      final account = await (select(accounts)..where((a) =>
        a.id.equals(accountId) & a.archived.equals(false))).getSingleOrNull();
      if (account == null) throw StateError('Rekening tidak ditemukan.');

      String? target;
      if (current.type == 'transfer') {
        target = toAccountId ?? (await transferFor(transactionId))?.toAccountId;
        final to = target == null
            ? null
            : await (select(accounts)..where((a) =>
                a.id.equals(target!) & a.archived.equals(false)))
                .getSingleOrNull();
        if (to == null) throw StateError('Rekening tujuan tidak ditemukan.');
        if (target == accountId) {
          throw ArgumentError('Rekening asal dan tujuan harus berbeda.');
        }
        await (update(transfers)
              ..where((t) => t.transactionId.equals(transactionId)))
            .write(TransfersCompanion(
          fromAccountId: Value(accountId),
          toAccountId: Value(target!),
        ));
      }

      final delta = current.type == 'income' ? amount : -amount;
      await (delete(ledgerEntries)
        ..where((entry) => entry.transactionId.equals(transactionId))).go();
      await (update(financeTransactions)
        ..where((t) => t.id.equals(transactionId))).write(
          FinanceTransactionsCompanion(
            accountId: Value(accountId),
            amount: Value(amount),
            title: Value(title.trim()),
            category: Value(category),
            occurredAt: Value(occurredAt ?? current.occurredAt),
          ),
        );
      await into(ledgerEntries).insert(LedgerEntriesCompanion.insert(
        id: _uuid.v4(),
        transactionId: transactionId,
        accountId: accountId,
        amountDelta: delta,
        createdAt: DateTime.now(),
      ));
      if (target != null) {
        await into(ledgerEntries).insert(LedgerEntriesCompanion.insert(
          id: _uuid.v4(),
          transactionId: transactionId,
          accountId: target,
          amountDelta: amount,
          createdAt: DateTime.now(),
        ));
      }
    });
  }

  Future<void> deleteTransaction(String transactionId) async {
    final current = await (select(financeTransactions)
      ..where((t) => t.id.equals(transactionId))).getSingleOrNull();
    if (current == null) throw StateError('Transaksi tidak ditemukan.');
    final linkedDebtPayment = await (select(debtPayments)
      ..where((payment) => payment.transactionId.equals(transactionId)))
      .getSingleOrNull();
    if (linkedDebtPayment != null) {
      throw StateError('Transaksi pembayaran utang/piutang harus dikelola melalui menu utang/piutang.');
    }
    await transaction(() async {
      final linkedBill = await (select(bills)
        ..where((b) => b.paymentTransactionId.equals(transactionId)))
        .getSingleOrNull();
      if (linkedBill != null) {
        throw StateError(
          'Transaksi pembayaran tagihan harus dikelola melalui menu tagihan.',
        );
      }
      final goalId = current.category?.startsWith('goal:') == true
          ? current.category!.substring(5)
          : null;
      if (goalId != null) {
        final goal = await (select(financialGoals)
          ..where((g) => g.id.equals(goalId))).getSingleOrNull();
        if (goal != null) {
          await (update(financialGoals)..where((g) => g.id.equals(goalId))).write(
            FinancialGoalsCompanion(
              savedAmount: Value(
                (goal.savedAmount - current.amount).clamp(0, goal.targetAmount).toInt(),
              ),
            ),
          );
        }
      }
      await (delete(ledgerEntries)
        ..where((entry) => entry.transactionId.equals(transactionId))).go();
      await (delete(transfers)
        ..where((transfer) => transfer.transactionId.equals(transactionId))).go();
      await (delete(financeTransactions)
        ..where((t) => t.id.equals(transactionId))).go();
    });
    await receipts?.delete(transactionId);
  }

  Future<bool> isPayment(String transactionId) async =>
      (await (select(bills)
                ..where((b) => b.paymentTransactionId.equals(transactionId)))
              .get())
          .isNotEmpty ||
      (await (select(debtPayments)
                ..where((p) => p.transactionId.equals(transactionId)))
              .get())
          .isNotEmpty;

  /// Membatalkan pembayaran tagihan atau utang/piutang: saldo kembali,
  /// tagihan jadi belum lunas, dan sisa utang bertambah lagi.
  Future<void> cancelPayment(String transactionId) async {
    await transaction(() async {
      final bill = await (select(bills)
            ..where((b) => b.paymentTransactionId.equals(transactionId)))
          .getSingleOrNull();
      final debtPayment = await (select(debtPayments)
            ..where((p) => p.transactionId.equals(transactionId)))
          .getSingleOrNull();
      if (bill == null && debtPayment == null) {
        throw StateError('Transaksi ini bukan pembayaran.');
      }
      if (bill != null) {
        final paidAt = bill.paidAt;
        if (bill.isMonthly && bill.recurrenceEndDate == null && paidAt != null) {
          // Tagihan bulan berikutnya dibuat bersamaan dengan pembayaran ini.
          final next = await (select(bills)
                ..where((b) =>
                    b.title.equals(bill.title) &
                    b.createdAt.equals(paidAt) &
                    b.id.equals(bill.id).not()))
              .get();
          if (next.any((b) => b.isPaid)) {
            throw StateError('Batalkan dulu pembayaran bulan sesudahnya.');
          }
          for (final item in next) {
            await (delete(bills)..where((b) => b.id.equals(item.id))).go();
          }
        }
        await (update(bills)..where((b) => b.id.equals(bill.id))).write(
          const BillsCompanion(
            isPaid: Value(false),
            paidAt: Value(null),
            paymentTransactionId: Value(null),
          ),
        );
      }
      if (debtPayment != null) {
        await (delete(debtPayments)
              ..where((p) => p.id.equals(debtPayment.id)))
            .go();
      }
      await (delete(ledgerEntries)
            ..where((e) => e.transactionId.equals(transactionId)))
          .go();
      await (delete(financeTransactions)
            ..where((t) => t.id.equals(transactionId)))
          .go();
    });
    await receipts?.delete(transactionId);
  }

  Future<int> balanceFor(String accountId) async {
    final account = await (select(accounts)
      ..where((a) => a.id.equals(accountId))).getSingle();
    final total = await customSelect(
      'SELECT COALESCE(SUM(amount_delta), 0) AS total FROM ledger_entries WHERE account_id = ?',
      variables: [Variable.withString(accountId)],
      readsFrom: {ledgerEntries},
    ).getSingle();
    return account.openingBalance + total.read<int>('total');
  }

  Future<String> exportBackupJson() async => transaction(() async {
    final backup = <String, dynamic>{
      'format': 'fintrack-backup',
      'version': 1,
      'createdAt': DateTime.now().toIso8601String(),
      'customCategories': (await select(customCategories).get())
          .map((row) => {'type': row.type, 'name': row.name}).toList(),
      'accounts': (await select(accounts).get()).map((row) => {
        'id': row.id, 'name': row.name, 'type': row.type,
        'openingBalance': row.openingBalance, 'archived': row.archived,
        'createdAt': row.createdAt.toIso8601String(),
      }).toList(),
      'financeTransactions': (await select(financeTransactions).get()).map((row) => {
        'id': row.id, 'type': row.type, 'accountId': row.accountId,
        'amount': row.amount, 'title': row.title, 'category': row.category,
        'occurredAt': row.occurredAt.toIso8601String(),
        'createdAt': row.createdAt.toIso8601String(),
      }).toList(),
      'ledgerEntries': (await select(ledgerEntries).get()).map((row) => {
        'id': row.id, 'transactionId': row.transactionId,
        'accountId': row.accountId, 'amountDelta': row.amountDelta,
        'createdAt': row.createdAt.toIso8601String(),
      }).toList(),
      'transfers': (await select(transfers).get()).map((row) => {
        'id': row.id, 'transactionId': row.transactionId,
        'fromAccountId': row.fromAccountId, 'toAccountId': row.toAccountId,
        'createdAt': row.createdAt.toIso8601String(),
      }).toList(),
      'budgets': (await select(budgets).get()).map((row) => {
        'id': row.id, 'category': row.category,
        'monthlyLimit': row.monthlyLimit,
        'month': row.month.toIso8601String(),
        'createdAt': row.createdAt.toIso8601String(),
      }).toList(),
      'debts': (await select(debts).get()).map((row) => {
        'id': row.id, 'direction': row.direction,
        'partyName': row.partyName, 'title': row.title,
        'amount': row.amount, 'dueDate': row.dueDate?.toIso8601String(),
        'notes': row.notes, 'createdAt': row.createdAt.toIso8601String(),
      }).toList(),
      'financialGoals': (await select(financialGoals).get()).map((row) => {
        'id': row.id, 'title': row.title, 'targetAmount': row.targetAmount,
        'savedAmount': row.savedAmount, 'targetDate': row.targetDate.toIso8601String(),
        'createdAt': row.createdAt.toIso8601String(),
      }).toList(),
      'debtPayments': (await select(debtPayments).get()).map((row) => {
        'id': row.id, 'debtId': row.debtId,
        'transactionId': row.transactionId, 'amount': row.amount,
        'paidAt': row.paidAt.toIso8601String(),
      }).toList(),
      'recurringTransactions': (await select(recurringTransactions).get()).map((row) => {
        'id': row.id, 'type': row.type, 'accountId': row.accountId,
        'amount': row.amount, 'title': row.title, 'category': row.category,
        'nextDueDate': row.nextDueDate.toIso8601String(),
        'dayOfMonth': row.dayOfMonth, 'endDate': row.endDate?.toIso8601String(),
        'isActive': row.isActive, 'createdAt': row.createdAt.toIso8601String(),
      }).toList(),
      'bills': (await select(bills).get()).map((row) => {
        'id': row.id, 'title': row.title, 'category': row.category,
        'amount': row.amount, 'dueDate': row.dueDate.toIso8601String(),
        'isPaid': row.isPaid, 'isMonthly': row.isMonthly,
        'recurrenceEndDate': row.recurrenceEndDate?.toIso8601String(),
        'paidAt': row.paidAt?.toIso8601String(),
        'paymentTransactionId': row.paymentTransactionId,
        'createdAt': row.createdAt.toIso8601String(),
      }).toList(),
    };
    final store = receipts;
    if (store != null) {
      final photos = <Map<String, String>>[];
      for (final tx in await select(financeTransactions).get()) {
        final bytes = await store.read(tx.id);
        if (bytes != null) {
          photos.add({'transactionId': tx.id, 'data': base64Encode(bytes)});
        }
      }
      backup['receipts'] = photos;
    }
    return const JsonEncoder.withIndent('  ').convert(backup);
  });

  Future<void> restoreBackupJson(String source) async {
    final decoded = jsonDecode(source);
    if (decoded is! Map<String, dynamic> ||
        decoded['format'] != 'fintrack-backup' ||
        decoded['version'] != 1) {
      throw const FormatException('Format backup FinTrack tidak dikenali.');
    }

    List<Map<String, dynamic>> rows(String key) {
      final value = decoded[key];
      if (value is! List) throw FormatException('Data $key tidak valid.');
      return value.map((item) {
        if (item is! Map) throw FormatException('Baris $key tidak valid.');
        return Map<String, dynamic>.from(item);
      }).toList();
    }

    final accountRows = rows('accounts');
    final transactionRows = rows('financeTransactions');
    final ledgerRows = rows('ledgerEntries');
    final transferRows = rows('transfers');
    final budgetRows = rows('budgets');
    final billRows = rows('bills');
    List<Map<String, dynamic>> optionalRows(String key) {
      if (!decoded.containsKey(key)) return <Map<String, dynamic>>[];
      return rows(key);
    }

    final debtRows = optionalRows('debts');
    final debtPaymentRows = optionalRows('debtPayments');
    final goalRows = optionalRows('financialGoals');
    final recurringRows = optionalRows('recurringTransactions');
    final categoryRows = optionalRows('customCategories');
    // Dibaca dan diperiksa sebelum data lama dihapus.
    final receiptOwners = transactionRows.map((row) => row['id']).toSet();
    final photos = <String, Uint8List>{};
    for (final row in optionalRows('receipts')) {
      final id = row['transactionId'];
      final data = row['data'];
      if (id is! String || data is! String || !receiptOwners.contains(id)) {
        throw const FormatException('Data foto struk tidak valid.');
      }
      receipts?.fileFor(id);
      photos[id] = base64Decode(data);
    }

    DateTime date(Map<String, dynamic> row, String key) {
      final value = row[key];
      if (value is! String) throw FormatException('Tanggal $key tidak valid.');
      return DateTime.parse(value);
    }

    String string(Map<String, dynamic> row, String key) {
      final value = row[key];
      if (value is! String) throw FormatException('Kolom $key tidak valid.');
      return value;
    }

    int integer(Map<String, dynamic> row, String key) {
      final value = row[key];
      if (value is! int) throw FormatException('Kolom $key tidak valid.');
      return value;
    }

    bool boolean(Map<String, dynamic> row, String key) {
      final value = row[key];
      if (value is! bool) throw FormatException('Kolom $key tidak valid.');
      return value;
    }

    // Validate primary keys and relationships before touching the active database.
    Set<String> ids(List<Map<String, dynamic>> source, String table) {
      final result = <String>{};
      for (final row in source) {
        final id = string(row, 'id');
        if (!result.add(id)) {
          throw FormatException('ID duplikat pada data $table.');
        }
      }
      return result;
    }

    final accountIds = ids(accountRows, 'accounts');
    final transactionIds = ids(transactionRows, 'financeTransactions');
    final debtIds = ids(debtRows, 'debts');
    final goalIds = ids(goalRows, 'financialGoals');
    ids(ledgerRows, 'ledgerEntries');
    ids(transferRows, 'transfers');
    ids(budgetRows, 'budgets');
    ids(billRows, 'bills');
    ids(debtPaymentRows, 'debtPayments');
    ids(recurringRows, 'recurringTransactions');

    void requireReference(bool exists, String relation) {
      if (!exists) throw FormatException('Relasi backup tidak valid: $relation.');
    }

    final goalContributionTotals = <String, int>{};
    for (final row in goalRows) {
      final target = integer(row, 'targetAmount');
      final saved = integer(row, 'savedAmount');
      if (target <= 0 || saved < 0 || saved > target) {
        throw const FormatException('Nominal target atau saldo tabungan tidak valid.');
      }
    }
    for (final row in transactionRows) {
      requireReference(accountIds.contains(string(row, 'accountId')),
          'transaksi ke rekening');
      final category = row['category'];
      if (category is String && category.startsWith('goal:')) {
        final goalId = category.substring(5);
        requireReference(goalIds.contains(goalId), 'setoran ke target tabungan');
        if (string(row, 'type') != 'transfer') {
          throw const FormatException('Setoran target tabungan harus berupa transfer.');
        }
        goalContributionTotals[goalId] =
            (goalContributionTotals[goalId] ?? 0) + integer(row, 'amount');
      }
    }
    for (final row in goalRows) {
      final goalId = string(row, 'id');
      if ((goalContributionTotals[goalId] ?? 0) > integer(row, 'savedAmount')) {
        throw const FormatException('Riwayat setoran melebihi saldo target tabungan.');
      }
    }
    final ledgerByTransaction = <String, List<Map<String, dynamic>>>{};
    for (final row in ledgerRows) {
      final transactionId = string(row, 'transactionId');
      (ledgerByTransaction[transactionId] ??= <Map<String, dynamic>>[]).add(row);
    }
    final transferByTransaction = <String, Map<String, dynamic>>{};
    for (final row in transferRows) {
      final transactionId = string(row, 'transactionId');
      if (transferByTransaction.containsKey(transactionId)) {
        throw const FormatException('Satu transaksi memiliki lebih dari satu relasi transfer.');
      }
      transferByTransaction[transactionId] = row;
    }

    for (final row in transactionRows) {
      final id = string(row, 'id');
      final type = string(row, 'type');
      final accountId = string(row, 'accountId');
      final amount = integer(row, 'amount');
      if (amount <= 0 || !['income', 'expense', 'transfer'].contains(type)) {
        throw const FormatException('Nominal atau tipe transaksi tidak valid.');
      }
      final entries = ledgerByTransaction[id] ?? const <Map<String, dynamic>>[];
      if (type == 'income' || type == 'expense') {
        final expectedDelta = type == 'income' ? amount : -amount;
        if (entries.length != 1 ||
            string(entries.single, 'accountId') != accountId ||
            integer(entries.single, 'amountDelta') != expectedDelta ||
            transferByTransaction.containsKey(id)) {
          throw const FormatException('Nilai ledger tidak sesuai dengan transaksi.');
        }
      } else {
        final transfer = transferByTransaction[id];
        if (transfer == null || entries.length != 2 ||
            string(transfer, 'fromAccountId') != accountId ||
            string(transfer, 'fromAccountId') == string(transfer, 'toAccountId')) {
          throw const FormatException('Relasi transfer tidak valid.');
        }
        final fromId = string(transfer, 'fromAccountId');
        final toId = string(transfer, 'toAccountId');
        final fromEntries = entries.where((entry) =>
            string(entry, 'accountId') == fromId &&
            integer(entry, 'amountDelta') == -amount).length;
        final toEntries = entries.where((entry) =>
            string(entry, 'accountId') == toId &&
            integer(entry, 'amountDelta') == amount).length;
        if (fromEntries != 1 || toEntries != 1) {
          throw const FormatException('Nilai ledger transfer tidak sesuai nominal.');
        }
      }
    }
    for (final row in ledgerRows) {
      requireReference(transactionIds.contains(string(row, 'transactionId')),
          'ledger ke transaksi');
      requireReference(accountIds.contains(string(row, 'accountId')),
          'ledger ke rekening');
    }
    if (ledgerByTransaction.length != transactionIds.length) {
      throw const FormatException('Terdapat transaksi tanpa catatan ledger.');
    }
    for (final row in transferRows) {
      requireReference(transactionIds.contains(string(row, 'transactionId')),
          'transfer ke transaksi');
      requireReference(accountIds.contains(string(row, 'fromAccountId')),
          'transfer dari rekening');
      requireReference(accountIds.contains(string(row, 'toAccountId')),
          'transfer ke rekening');
    }
    final transactionById = <String, Map<String, dynamic>>{
      for (final row in transactionRows) string(row, 'id'): row,
    };
    final debtById = <String, Map<String, dynamic>>{
      for (final row in debtRows) string(row, 'id'): row,
    };
    final paidByDebt = <String, int>{};
    final paymentTransactionIds = <String>{};
    for (final row in debtPaymentRows) {
      final debtId = string(row, 'debtId');
      final transactionId = string(row, 'transactionId');
      requireReference(debtIds.contains(debtId), 'pembayaran ke utang/piutang');
      requireReference(transactionIds.contains(transactionId), 'pembayaran ke transaksi');
      if (!paymentTransactionIds.add(transactionId)) {
        throw const FormatException('Transaksi digunakan lebih dari satu pembayaran utang/piutang.');
      }
      final paymentAmount = integer(row, 'amount');
      final debt = debtById[debtId]!;
      final linkedTransaction = transactionById[transactionId]!;
      final expectedType = string(debt, 'direction') == 'receivable'
          ? 'income'
          : 'expense';
      if (paymentAmount <= 0 ||
          integer(linkedTransaction, 'amount') != paymentAmount ||
          string(linkedTransaction, 'type') != expectedType) {
        throw const FormatException('Nominal atau tipe transaksi pembayaran utang/piutang tidak sesuai.');
      }
      paidByDebt[debtId] = (paidByDebt[debtId] ?? 0) + paymentAmount;
    }
    for (final entry in paidByDebt.entries) {
      if (entry.value > integer(debtById[entry.key]!, 'amount')) {
        throw const FormatException('Total pembayaran melebihi nilai utang/piutang.');
      }
    }
    for (final row in billRows) {
      final paymentId = row['paymentTransactionId'];
      final isPaid = boolean(row, 'isPaid');
      if (paymentId is String) {
        requireReference(transactionIds.contains(paymentId),
            'tagihan ke transaksi pembayaran');
        final payment = transactionById[paymentId]!;
        if (!isPaid ||
            string(payment, 'type') != 'expense' ||
            integer(payment, 'amount') != integer(row, 'amount')) {
          throw const FormatException('Status atau nominal pembayaran tagihan tidak sesuai.');
        }
      }
    }
    for (final row in recurringRows) {
      requireReference(accountIds.contains(string(row, 'accountId')),
          'jadwal berulang ke rekening');
    }
    await transaction(() async {
      await delete(recurringTransactions).go();
      await delete(debtPayments).go();
      await delete(ledgerEntries).go();
      await delete(transfers).go();
      await delete(financeTransactions).go();
      await delete(debts).go();
      await delete(budgets).go();
      await delete(bills).go();
      await delete(financialGoals).go();
      await delete(accounts).go();
      await delete(customCategories).go();
      for (final row in categoryRows) {
        await into(customCategories).insert(CustomCategoriesCompanion.insert(
          type: string(row, 'type'), name: string(row, 'name'),
        ));
      }

      for (final row in accountRows) {
        await into(accounts).insert(AccountsCompanion.insert(
          id: string(row, 'id'), name: string(row, 'name'),
          type: string(row, 'type'),
          openingBalance: Value(integer(row, 'openingBalance')),
          archived: Value(boolean(row, 'archived')),
          createdAt: date(row, 'createdAt'),
        ));
      }
      for (final row in transactionRows) {
        final category = row['category'];
        await into(financeTransactions).insert(FinanceTransactionsCompanion.insert(
          id: string(row, 'id'), type: string(row, 'type'),
          accountId: string(row, 'accountId'), amount: integer(row, 'amount'),
          title: string(row, 'title'),
          category: Value(category is String ? category : null),
          occurredAt: date(row, 'occurredAt'), createdAt: date(row, 'createdAt'),
        ));
      }
      for (final row in ledgerRows) {
        await into(ledgerEntries).insert(LedgerEntriesCompanion.insert(
          id: string(row, 'id'),
          transactionId: string(row, 'transactionId'),
          accountId: string(row, 'accountId'),
          amountDelta: integer(row, 'amountDelta'),
          createdAt: date(row, 'createdAt'),
        ));
      }
      for (final row in transferRows) {
        await into(transfers).insert(TransfersCompanion.insert(
          id: string(row, 'id'),
          transactionId: string(row, 'transactionId'),
          fromAccountId: string(row, 'fromAccountId'),
          toAccountId: string(row, 'toAccountId'),
          createdAt: date(row, 'createdAt'),
        ));
      }
      for (final row in budgetRows) {
        await into(budgets).insert(BudgetsCompanion.insert(
          id: string(row, 'id'), category: string(row, 'category'),
          monthlyLimit: integer(row, 'monthlyLimit'),
          month: date(row, 'month'), createdAt: date(row, 'createdAt'),
        ));
      }
      for (final row in debtRows) {
        final dueDate = row['dueDate'];
        final notes = row['notes'];
        await into(debts).insert(DebtsCompanion.insert(
          id: string(row, 'id'),
          direction: string(row, 'direction'),
          partyName: string(row, 'partyName'),
          title: string(row, 'title'),
          amount: integer(row, 'amount'),
          dueDate: Value(dueDate is String ? DateTime.parse(dueDate) : null),
          notes: Value(notes is String ? notes : null),
          createdAt: date(row, 'createdAt'),
        ));
      }
      for (final row in goalRows) {
        await into(financialGoals).insert(FinancialGoalsCompanion.insert(
          id: string(row, 'id'), title: string(row, 'title'),
          targetAmount: integer(row, 'targetAmount'),
          savedAmount: Value(integer(row, 'savedAmount')),
          targetDate: date(row, 'targetDate'), createdAt: date(row, 'createdAt'),
        ));
      }
      for (final row in recurringRows) {
        final category = row['category'];
        final endDate = row['endDate'];
        await into(recurringTransactions).insert(RecurringTransactionsCompanion.insert(
          id: string(row, 'id'), type: string(row, 'type'),
          accountId: string(row, 'accountId'), amount: integer(row, 'amount'),
          title: string(row, 'title'), category: Value(category is String ? category : null),
          nextDueDate: date(row, 'nextDueDate'), dayOfMonth: integer(row, 'dayOfMonth'),
          endDate: Value(endDate is String ? DateTime.parse(endDate) : null),
          isActive: Value(boolean(row, 'isActive')), createdAt: date(row, 'createdAt'),
        ));
      }
      for (final row in debtPaymentRows) {
        await into(debtPayments).insert(DebtPaymentsCompanion.insert(
          id: string(row, 'id'),
          debtId: string(row, 'debtId'),
          transactionId: string(row, 'transactionId'),
          amount: integer(row, 'amount'),
          paidAt: date(row, 'paidAt'),
        ));
      }
      for (final row in billRows) {
        final paidAt = row['paidAt'];
        await into(bills).insert(BillsCompanion.insert(
          id: string(row, 'id'), title: string(row, 'title'),
          category: string(row, 'category'), amount: integer(row, 'amount'),
          dueDate: date(row, 'dueDate'),
          isPaid: Value(boolean(row, 'isPaid')),
          isMonthly: Value(boolean(row, 'isMonthly')),
          recurrenceEndDate: Value(row['recurrenceEndDate'] is String ? DateTime.parse(row['recurrenceEndDate'] as String) : null),
          paidAt: Value(paidAt is String ? DateTime.parse(paidAt) : null),
          paymentTransactionId: Value(
            row['paymentTransactionId'] is String
                ? row['paymentTransactionId'] as String
                : null,
          ),
          createdAt: date(row, 'createdAt'),
        ));
      }
    });
    // Backup lama tanpa foto tidak menghapus foto yang ada.
    if (decoded.containsKey('receipts')) await receipts?.replaceAll(photos);
  }

  /// Menghapus seluruh data (termasuk foto struk) dan mengembalikan aplikasi
  /// ke keadaan baru.
  Future<void> deleteAllData() async {
    await transaction(() async {
      await delete(recurringTransactions).go();
      await delete(debtPayments).go();
      await delete(ledgerEntries).go();
      await delete(transfers).go();
      await delete(financeTransactions).go();
      await delete(debts).go();
      await delete(budgets).go();
      await delete(bills).go();
      await delete(financialGoals).go();
      await delete(accounts).go();
      await delete(customCategories).go();
    });
    await receipts?.replaceAll(const <String, Uint8List>{});
  }

  Future<void> closeDatabase() => close();
}
