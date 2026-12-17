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

Future<void> _showTransactionDialog(BuildContext context, AppDatabase db, String type) async {
  final accounts = await db.watchAccounts().first;
  if (!context.mounted) return;
  if (accounts.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tambahkan rekening terlebih dahulu.')));
    return;
  }
  final title = TextEditingController();
  final amount = TextEditingController();
  String accountId = accounts.first.id;
  final categories = await _categoriesFor(db, type);
  if (!context.mounted) return;
  String category = categories.first;
  bool isSaving = false;
  await showDialog<void>(context: context, builder: (dialogContext) => StatefulBuilder(
    builder: (context, setState) => AlertDialog(
      title: Text(type == 'income' ? 'Catat pemasukan' : 'Catat pengeluaran'),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
            controller: title,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(prefixIcon: Icon(Icons.edit_note_rounded), labelText: 'Keterangan'),
          ), const SizedBox(height: 12),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final value in _quickAmounts)
              ActionChip(
                label: Text('${value ~/ 1000} rb'),
                onPressed: () => amount.text = formatThousands(value),
              ),
          ]),
          const SizedBox(height: 8),
          TextField(
            controller: amount,
            keyboardType: TextInputType.number, inputFormatters: const [RupiahInputFormatter()],
            decoration: const InputDecoration(prefixIcon: Icon(Icons.payments_outlined), labelText: 'Nominal (Rp)'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(isExpanded: true, 
            initialValue: accountId,
            items: accounts.map((a) => DropdownMenuItem(value: a.id, child: Text(a.name))).toList(),
            onChanged: (v) => setState(() => accountId = v ?? accounts.first.id),
            decoration: const InputDecoration(prefixIcon: Icon(Icons.account_balance_wallet_outlined), labelText: 'Rekening'),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(isExpanded: true, 
            initialValue: category,
            items: categories.map((value) => DropdownMenuItem(value: value, child: Text(value))).toList(),
            onChanged: (value) => setState(() => category = value ?? categories.first),
            decoration: const InputDecoration(prefixIcon: Icon(Icons.category_outlined), labelText: 'Kategori'),
          ),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Batal')),
        FilledButton(onPressed: isSaving ? null : () async {
          final value = int.tryParse(amount.text.replaceAll('.', '').replaceAll(',', '')) ?? 0;
          if (title.text.trim().isEmpty || value <= 0) {
            ScaffoldMessenger.of(dialogContext).showSnackBar(
              const SnackBar(content: Text('Isi keterangan dan masukkan nominal lebih dari Rp 0.')),
            );
            return;
          }
          setState(() => isSaving = true);
          try {
            if (type == 'income') {
              await db.addIncome(accountId: accountId, amount: value, title: title.text, category: category);
            } else {
              await db.addExpense(accountId: accountId, amount: value, title: title.text, category: category);
            }
            if (dialogContext.mounted) Navigator.pop(dialogContext);
          } catch (e) {
            if (dialogContext.mounted) {
              setState(() => isSaving = false);
              ScaffoldMessenger.of(dialogContext).showSnackBar(
                SnackBar(content: Text(e.toString())),
              );
            }
          }
        }, child: Text(isSaving ? 'Menyimpan...' : 'Simpan')),
      ],
    ),
  ));
  title.dispose();
  amount.dispose();
}

Future<void> _showTransferDialog(BuildContext context, AppDatabase db) async {
  final accounts = await db.watchAccounts().first;
  if (!context.mounted) return;
  if (accounts.length < 2) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Minimal dua rekening diperlukan untuk transfer.')));
    return;
  }
  final title = TextEditingController(text: 'Transfer antar rekening');
  final amount = TextEditingController();
  String fromId = accounts.first.id;
  String toId = accounts[1].id;
  bool isSaving = false;
  await showDialog<void>(context: context, builder: (dialogContext) => StatefulBuilder(
    builder: (context, setState) => AlertDialog(
      title: const Text('Transfer antar rekening'),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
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
            initialValue: fromId,
            items: accounts.map((a) => DropdownMenuItem(value: a.id, child: Text('Dari: ${a.name}'))).toList(),
            onChanged: (v) => setState(() {
              fromId = v ?? fromId;
              if (fromId == toId) toId = accounts.firstWhere((a) => a.id != fromId).id;
            }),
            decoration: const InputDecoration(prefixIcon: Icon(Icons.account_balance_wallet_outlined), labelText: 'Rekening asal'),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(isExpanded: true, 
            initialValue: toId,
            items: accounts.map((a) => DropdownMenuItem(value: a.id, child: Text('Ke: ${a.name}'))).toList(),
            onChanged: (v) => setState(() => toId = v ?? toId),
            decoration: const InputDecoration(prefixIcon: Icon(Icons.account_balance_wallet_outlined), labelText: 'Rekening tujuan'),
          ),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Batal')),
        FilledButton(onPressed: isSaving ? null : () async {
          final value = int.tryParse(amount.text.replaceAll('.', '').replaceAll(',', '')) ?? 0;
          if (title.text.trim().isEmpty || value <= 0 || fromId == toId) {
            ScaffoldMessenger.of(dialogContext).showSnackBar(
              const SnackBar(content: Text('Periksa keterangan, nominal, serta rekening asal dan tujuan.')),
            );
            return;
          }
          setState(() => isSaving = true);
          try {
            await db.createTransfer(fromAccountId: fromId, toAccountId: toId, amount: value, title: title.text.trim());
            if (dialogContext.mounted) Navigator.pop(dialogContext);
          } catch (e) {
            if (dialogContext.mounted) {
              setState(() => isSaving = false);
              ScaffoldMessenger.of(dialogContext).showSnackBar(
                SnackBar(content: Text(e.toString())),
              );
            }
          }
        }, child: Text(isSaving ? 'Memproses...' : 'Transfer')),
      ],
    ),
  ));
  title.dispose();
  amount.dispose();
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
  String category = existingCategory != null &&
          existingCategory.isNotEmpty &&
          categories.contains(existingCategory)
      ? existingCategory
      : categories.first;

  await showDialog<void>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(transaction.type == 'income' ? 'Edit pemasukan' : 'Edit pengeluaran'),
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
                decoration: const InputDecoration(prefixIcon: Icon(Icons.account_balance_wallet_outlined), labelText: 'Rekening'),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(isExpanded: true, 
                initialValue: category,
                items: categories.map((value) => DropdownMenuItem(value: value, child: Text(value))).toList(),
                onChanged: (value) => setState(() => category = value ?? category),
                decoration: const InputDecoration(prefixIcon: Icon(Icons.category_outlined), labelText: 'Kategori'),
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
                  category: category,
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

const _quickAmounts = [5000, 10000, 20000, 50000, 100000];

/// Catat pengeluaran dengan sesedikit mungkin ketikan.
Future<void> _showQuickExpense(BuildContext context, AppDatabase db) async {
  final accounts = await db.watchAccounts().first;
  final categories = await _categoriesFor(db, 'expense');
  if (!context.mounted) return;
  if (accounts.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tambahkan rekening terlebih dahulu.')));
    return;
  }
  var accountId = accounts
      .firstWhere((a) => a.type == 'Tunai', orElse: () => accounts.first)
      .id;
  var category = categories.first;
  var amount = '';
  var note = '';
  var saving = false;
  final amountController = TextEditingController();
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        scrollable: true,
        title: const Text('Catat cepat'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final value in _quickAmounts)
              ChoiceChip(
                label: Text('${value ~/ 1000} rb'),
                selected: amount == '$value',
                onSelected: (_) => setState(() {
                  amount = '$value';
                  amountController.text = formatThousands(value);
                }),
              ),
          ]),
          const SizedBox(height: 12),
          TextField(
            controller: amountController,
            keyboardType: TextInputType.number,
            inputFormatters: const [RupiahInputFormatter()],
            onChanged: (value) =>
                setState(() => amount = value.replaceAll('.', '')),
            decoration: const InputDecoration(labelText: 'Nominal (Rp)'),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: category,
            items: [
              for (final value in categories)
                DropdownMenuItem(value: value, child: Text(value)),
            ],
            onChanged: (value) => category = value ?? category,
            decoration: const InputDecoration(labelText: 'Kategori'),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: accountId,
            items: [
              for (final a in accounts)
                DropdownMenuItem(value: a.id, child: Text(a.name)),
            ],
            onChanged: (value) => accountId = value ?? accountId,
            decoration: const InputDecoration(labelText: 'Rekening'),
          ),
          const SizedBox(height: 10),
          TextField(
            textCapitalization: TextCapitalization.sentences,
            onChanged: (value) => note = value,
            decoration:
                const InputDecoration(labelText: 'Keterangan (opsional)'),
          ),
        ]),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: saving || (int.tryParse(amount) ?? 0) <= 0
                ? null
                : () async {
                    setState(() => saving = true);
                    try {
                      await db.addExpense(
                        accountId: accountId,
                        amount: int.parse(amount),
                        title: note.trim().isEmpty ? category : note,
                        category: category,
                      );
                      if (dialogContext.mounted) Navigator.pop(dialogContext);
                    } catch (e) {
                      if (dialogContext.mounted) {
                        setState(() => saving = false);
                        ScaffoldMessenger.of(dialogContext)
                            .showSnackBar(SnackBar(content: Text('$e')));
                      }
                    }
                  },
            child: const Text('Simpan'),
          ),
        ],
      ),
    ),
  );
  amountController.dispose();
}
