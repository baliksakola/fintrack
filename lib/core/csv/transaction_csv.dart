import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../database/app_database.dart';

const csvHeader = [
  'tanggal', 'jenis', 'rekening', 'rekening_tujuan', 'nominal', 'kategori',
  'keterangan',
];

const _types = {
  'income': 'pemasukan',
  'expense': 'pengeluaran',
  'transfer': 'transfer',
};

String _two(int v) => v.toString().padLeft(2, '0');

String _date(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)} '
    '${_two(d.hour)}:${_two(d.minute)}:${_two(d.second)}';

String _cell(String value) {
  // Awalan ini bisa dijalankan sebagai rumus oleh aplikasi spreadsheet.
  var text = RegExp(r'^[=+\-@]').hasMatch(value) ? "'$value" : value;
  if (text.contains(RegExp('[;,"\r\n]'))) {
    text = '"${text.replaceAll('"', '""')}"';
  }
  return text;
}

String _unescape(String value) =>
    RegExp(r"^'[=+\-@]").hasMatch(value) ? value.substring(1) : value;

/// Pemisah (titik koma atau koma) ditentukan dari baris judul.
List<List<String>> parseCsv(String source) {
  final text = source.startsWith('﻿') ? source.substring(1) : source;
  final firstLine = text.split('\n').first;
  final separator = firstLine.contains(';') ? ';' : ',';
  final rows = <List<String>>[];
  var row = <String>[];
  final cell = StringBuffer();
  var quoted = false;
  void endCell() {
    row.add(cell.toString());
    cell.clear();
  }

  void endRow() {
    endCell();
    if (row.any((c) => c.trim().isNotEmpty)) rows.add(row);
    row = <String>[];
  }

  for (var i = 0; i < text.length; i++) {
    final char = text[i];
    if (quoted) {
      if (char != '"') {
        cell.write(char);
      } else if (i + 1 < text.length && text[i + 1] == '"') {
        cell.write('"');
        i++;
      } else {
        quoted = false;
      }
    } else if (char == '"' && cell.isEmpty) {
      quoted = true;
    } else if (char == separator) {
      endCell();
    } else if (char == '\n') {
      endRow();
    } else if (char != '\r') {
      cell.write(char);
    }
  }
  if (quoted) throw const FormatException('Tanda kutip CSV tidak ditutup.');
  endRow();
  return rows;
}

Future<String> exportTransactionsCsv(AppDatabase db) async {
  final names = {for (final a in await db.getAllAccounts()) a.id: a.name};
  final targets = {
    for (final t in await db.select(db.transfers).get())
      t.transactionId: t.toAccountId,
  };
  final list = await (db.select(db.financeTransactions)
        ..orderBy([(t) => OrderingTerm.asc(t.occurredAt)]))
      .get();
  final lines = [
    csvHeader.join(';'),
    for (final tx in list)
      [
        _date(tx.occurredAt),
        _types[tx.type] ?? tx.type,
        names[tx.accountId] ?? '',
        names[targets[tx.id]] ?? '',
        '${tx.amount}',
        tx.category?.startsWith('goal:') == true ? '' : tx.category ?? '',
        tx.title,
      ].map(_cell).join(';'),
  ];
  return '﻿${lines.join('\r\n')}\r\n';
}

class CsvImportResult {
  const CsvImportResult(this.added, this.skipped);
  final int added;
  final int skipped;
}

/// Semua baris diperiksa dulu; satu baris salah membatalkan seluruh impor.
/// Transaksi yang sudah ada dilewati. [dryRun] hanya menghitung.
Future<CsvImportResult> importTransactionsCsv(
  AppDatabase db,
  String source, {
  bool dryRun = false,
}) async {
  final rows = parseCsv(source);
  if (rows.isEmpty ||
      rows.first.map((c) => c.trim().toLowerCase()).join(';') !=
          csvHeader.join(';')) {
    throw FormatException('Baris judul harus: ${csvHeader.join(';')}');
  }
  const uuid = Uuid();
  return db.transaction(() async {
    final accounts = <String, String>{};
    for (final a in await db.getAllAccounts()) {
      if (a.archived) continue;
      final key = a.name.trim().toLowerCase();
      // Nama kembar tidak bisa ditentukan rekeningnya.
      accounts[key] = accounts.containsKey(key) ? '' : a.id;
    }
    String key(DateTime date, String type, String from, String? to,
            int amount, String title) =>
        [_date(date), type, from, to ?? '', amount, title].join('\u0000');
    final targets = {
      for (final t in await db.select(db.transfers).get())
        t.transactionId: t.toAccountId,
    };
    final existing = <String, int>{};
    for (final tx in await db.select(db.financeTransactions).get()) {
      final k = key(tx.occurredAt, tx.type, tx.accountId, targets[tx.id],
          tx.amount, tx.title);
      existing[k] = (existing[k] ?? 0) + 1;
    }

    var added = 0;
    var skipped = 0;
    for (var i = 1; i < rows.length; i++) {
      Never fail(String reason) =>
          throw FormatException('Baris ${i + 1}: $reason');
      final row = rows[i];
      if (row.length != csvHeader.length) fail('jumlah kolom harus 7.');
      final dateText = row[0].trim();
      final date = DateTime.tryParse(dateText);
      // DateTime menggeser tanggal mustahil, misalnya 31 Februari.
      if (date == null ||
          dateText.length < 10 ||
          !_date(date).startsWith(dateText.substring(0, 10))) {
        fail('tanggal harus berformat 2026-12-31 atau 2026-12-31 14:30:00.');
      }
      final type = _types.entries
          .where((e) => e.value == row[1].trim().toLowerCase())
          .map((e) => e.key)
          .firstOrNull;
      if (type == null) fail('jenis harus pemasukan, pengeluaran, atau transfer.');
      String account(String name) {
        final id = accounts[_unescape(name).trim().toLowerCase()];
        if (id == null || id.isEmpty) {
          fail('rekening "$name" tidak ada atau namanya kembar.');
        }
        return id;
      }

      final from = account(row[2]);
      final to = type == 'transfer' ? account(row[3]) : null;
      if (from == to) fail('rekening asal dan tujuan sama.');
      final amount = int.tryParse(row[4].trim());
      if (amount == null || amount <= 0) {
        fail('nominal harus angka bulat tanpa titik, lebih dari 0.');
      }
      final category = _unescape(row[5]).trim();
      if (category.startsWith('goal:')) fail('kategori tidak valid.');
      final title = _unescape(row[6]).trim();
      if (title.isEmpty) fail('keterangan wajib diisi.');

      final k = key(date, type, from, to, amount, title);
      if ((existing[k] ?? 0) > 0) {
        existing[k] = existing[k]! - 1;
        skipped++;
        continue;
      }
      added++;
      if (dryRun) continue;

      final id = uuid.v4();
      await db.into(db.financeTransactions).insert(
            FinanceTransactionsCompanion.insert(
              id: id,
              type: type,
              accountId: from,
              amount: amount,
              title: title,
              category: Value(category.isEmpty ? null : category),
              occurredAt: date,
              createdAt: DateTime.now(),
            ),
          );
      Future<void> ledger(String accountId, int delta) => db
          .into(db.ledgerEntries)
          .insert(LedgerEntriesCompanion.insert(
            id: uuid.v4(),
            transactionId: id,
            accountId: accountId,
            amountDelta: delta,
            createdAt: DateTime.now(),
          ));
      await ledger(from, type == 'income' ? amount : -amount);
      if (to != null) {
        await ledger(to, amount);
        await db.into(db.transfers).insert(TransfersCompanion.insert(
              id: uuid.v4(),
              transactionId: id,
              fromAccountId: from,
              toAccountId: to,
              createdAt: DateTime.now(),
            ));
      }
    }
    return CsvImportResult(added, skipped);
  });
}
