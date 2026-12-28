part of 'dashboard_screen.dart';

Future<void> _showAccountDialog(
  BuildContext context, AppDatabase db, {Account? account}) async {
  final current = account == null ? 0 : await db.balanceFor(account.id);
  if (!context.mounted) return;
  final name = TextEditingController(text: account?.name ?? '');
  final balance = TextEditingController(text: formatThousands(current));
  String type = account?.type ?? 'Bank';
  await showDialog<void>(context: context, builder: (dialogContext) => StatefulBuilder(
    builder: (context, setState) => AlertDialog(
      title: Text(account == null ? 'Tambah rekening' : 'Edit rekening'),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
            controller: name,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(prefixIcon: Icon(Icons.account_balance_wallet_outlined), labelText: 'Nama rekening'),
          ), const SizedBox(height: 12),
          TextField(
            controller: balance,
            keyboardType: TextInputType.number, inputFormatters: const [RupiahInputFormatter()],
            decoration: InputDecoration(prefixIcon: const Icon(Icons.payments_outlined), labelText: account == null ? 'Saldo awal (Rp)' : 'Saldo saat ini (Rp)'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(isExpanded: true, 
            initialValue: type,
            items: const ['Bank', 'E-Wallet', 'Tunai', 'Tabungan', 'Lainnya']
              .map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
            onChanged: (v) => setState(() => type = v ?? 'Bank'),
            decoration: const InputDecoration(prefixIcon: Icon(Icons.account_balance_wallet_outlined), labelText: 'Jenis rekening'),
          ),
        ]),
      ),
      actions: [
        if (account != null)
          TextButton(onPressed: () async {
            try {
              await db.setAccountArchived(account.id, true);
              if (dialogContext.mounted) Navigator.pop(dialogContext);
            } on StateError catch (e) {
              if (dialogContext.mounted) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  SnackBar(content: Text(e.message)),
                );
              }
            }
          }, child: const Text('Arsipkan')),
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Batal')),
        FilledButton(onPressed: () async {
          final amountText = balance.text.trim();
          final amount = int.tryParse(amountText.replaceAll('.', '').replaceAll(',', ''));
          if (name.text.trim().isEmpty || amount == null ||
              (amount < 0 && !(account != null && amount == current))) {
            ScaffoldMessenger.of(dialogContext).showSnackBar(
              const SnackBar(content: Text('Nama rekening wajib diisi dan saldo tidak boleh negatif.')),
            );
            return;
          }
          try {
            if (account == null) {
              await db.addAccount(name.text.trim(), type, amount);
            } else {
              await db.updateAccount(account.id, name.text.trim(), type, amount);
            }
            if (dialogContext.mounted) Navigator.pop(dialogContext);
          } catch (e) {
            if (dialogContext.mounted) {
              ScaffoldMessenger.of(dialogContext).showSnackBar(
                SnackBar(content: Text(e.toString())),
              );
            }
          }
        }, child: const Text('Simpan')),
      ],
    ),
  ));
  name.dispose();
  balance.dispose();
}

Future<void> _showEditTransactionDialog(
  BuildContext context,
  AppDatabase db,
  FinanceTransaction transaction,
) async {
  final accounts = await db.watchAccounts().first;
  if (!context.mounted || accounts.isEmpty) return;
  if (!accounts.any((account) => account.id == transaction.accountId)) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Transaksi ini terkait rekening yang tidak aktif. Riwayat tetap tersimpan, tetapi transaksi tidak dapat diedit.'),
      ),
    );
    return;
  }
  final isTransfer = transaction.type == 'transfer';
  String toId = '';
  if (isTransfer) {
    toId = (await db.transferFor(transaction.id))?.toAccountId ?? '';
    if (!context.mounted) return;
    if (!accounts.any((account) => account.id == toId)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Rekening tujuan transfer ini sudah tidak aktif.')));
      return;
    }
  }
  var date = transaction.occurredAt;
  final title = TextEditingController(text: transaction.title);
  final amount = TextEditingController(text: formatThousands(transaction.amount));
  String accountId = transaction.accountId;
  final categories = [
    ...await _categoriesFor(db, transaction.type),
  ];
  if (!context.mounted) return;
  final existingCategory = transaction.category?.trim();
  if (existingCategory != null &&
      existingCategory.isNotEmpty &&
      !categories.contains(existingCategory)) {
    categories.add(existingCategory);
  }
  String category = !isTransfer &&
          existingCategory != null &&
          existingCategory.isNotEmpty &&
          categories.contains(existingCategory)
      ? existingCategory
      : categories.first;

  await showDialog<void>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(isTransfer
            ? 'Edit transfer'
            : transaction.type == 'income'
                ? 'Edit pemasukan'
                : 'Edit pengeluaran'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: title,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(prefixIcon: Icon(Icons.edit_note_rounded), labelText: 'Keterangan'),
              ), const SizedBox(height: 12),
              TextField(
                controller: amount,
                keyboardType: TextInputType.number, inputFormatters: const [RupiahInputFormatter()],
                decoration: const InputDecoration(prefixIcon: Icon(Icons.payments_outlined), labelText: 'Nominal (Rp)'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(isExpanded: true, 
                initialValue: accountId,
                items: accounts.map((a) => DropdownMenuItem(
                  value: a.id,
                  child: Text(a.name),
                )).toList(),
                onChanged: (value) => setState(() => accountId = value ?? accountId),
                decoration: InputDecoration(prefixIcon: const Icon(Icons.account_balance_wallet_outlined), labelText: isTransfer ? 'Dari rekening' : 'Rekening'),
              ),
              const SizedBox(height: 8),
              if (isTransfer)
                DropdownButtonFormField<String>(isExpanded: true,
                  initialValue: toId,
                  items: accounts.map((a) => DropdownMenuItem(
                    value: a.id,
                    child: Text(a.name),
                  )).toList(),
                  onChanged: (value) => setState(() => toId = value ?? toId),
                  decoration: const InputDecoration(prefixIcon: Icon(Icons.swap_horiz_rounded), labelText: 'Ke rekening'),
                )
              else
              DropdownButtonFormField<String>(isExpanded: true, 
                initialValue: category,
                items: categories.map((value) => DropdownMenuItem(value: value, child: Text(value))).toList(),
                onChanged: (value) => setState(() => category = value ?? category),
                decoration: const InputDecoration(prefixIcon: Icon(Icons.category_outlined), labelText: 'Kategori'),
              ),
              const SizedBox(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.calendar_today_outlined),
                title: const Text('Tanggal'),
                subtitle: Text(DateFormat('d MMMM yyyy', 'id_ID').format(date)),
                onTap: () async {
                  final now = DateTime.now();
                  final first = DateTime(now.year - 5);
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: date,
                    firstDate: date.isBefore(first) ? date : first,
                    lastDate: date.isAfter(now) ? date : now,
                  );
                  if (picked == null || !context.mounted) return;
                  // Jam transaksi tidak berubah.
                  setState(() => date = DateTime(picked.year, picked.month,
                      picked.day, date.hour, date.minute, date.second));
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () async {
              final value = int.tryParse(
                amount.text.replaceAll('.', '').replaceAll(',', ''),
              ) ?? 0;
              if (title.text.trim().isEmpty || value <= 0) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(content: Text('Isi keterangan dan masukkan nominal lebih dari Rp 0.')),
                );
                return;
              }
              try {
                await db.updateTransaction(
                  transactionId: transaction.id,
                  accountId: accountId,
                  amount: value,
                  title: title.text,
                  category: isTransfer ? transaction.category : category,
                  toAccountId: isTransfer ? toId : null,
                  occurredAt: date,
                );
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              } catch (e) {
                if (dialogContext.mounted) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    SnackBar(content: Text(e.toString())),
                  );
                }
              }
            },
            child: const Text('Simpan perubahan'),
          ),
        ],
      ),
    ),
  );
  title.dispose();
  amount.dispose();
}

Future<void> _confirmDeleteTransaction(
  BuildContext context,
  AppDatabase db,
  FinanceTransaction transaction,
) async {
  final payment = await db.isPayment(transaction.id);
  if (!context.mounted) return;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(payment ? 'Batalkan pembayaran?' : 'Hapus transaksi?'),
      content: Text(payment
          ? '"${transaction.title}" akan dihapus, saldo rekening kembali, dan tagihan atau utangnya jadi belum terbayar.'
          : 'Transaksi "${transaction.title}" akan dihapus dan saldo rekening akan disesuaikan.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Theme.of(dialogContext).colorScheme.error),
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(payment ? 'Batalkan pembayaran' : 'Hapus'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;
  try {
    if (payment) {
      await db.cancelPayment(transaction.id);
    } else {
      await db.deleteTransaction(transaction.id);
    }
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }
}
