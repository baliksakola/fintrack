part of 'dashboard_screen.dart';

class _DebtGroup extends StatelessWidget {
  const _DebtGroup({required this.title, required this.icon, required this.debts, required this.database, required this.onEdit, required this.onDelete, required this.onPay});
  final String title;
  final IconData icon;
  final List<Debt> debts;
  final AppDatabase database;
  final void Function(Debt) onEdit;
  final void Function(Debt) onDelete;
  final void Function(Debt, int) onPay;

  @override
  Widget build(BuildContext context) {
    final accent = title.toLowerCase().contains('piutang')
        ? const Color(0xFF15966F)
        : const Color(0xFFE08A36);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
      initiallyExpanded: debts.isNotEmpty,
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.13),
          borderRadius: BorderRadius.circular(13),
        ),
        child: Icon(icon, color: accent),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text('${debts.length} catatan'),
      children: debts.isEmpty ? [const ListTile(title: Text('Belum ada data.'))] : debts.map((debt) => FutureBuilder<int>(
        future: database.debtRemaining(debt.id),
        builder: (context, snapshot) {
          final remaining = snapshot.data ?? debt.amount;
          final paid = remaining <= 0;
          final paidAmount = (debt.amount - remaining).clamp(0, debt.amount);
          final progress = debt.amount > 0 ? paidAmount / debt.amount : 0.0;
          return ListTile(
            dense: true,
            leading: CircleAvatar(
              radius: 17,
              backgroundColor: accent.withValues(alpha: 0.12),
              child: Icon(paid ? Icons.check_rounded : Icons.payments_outlined,
                size: 17, color: accent),
            ),
            title: Text(debt.title, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${debt.partyName} • Sisa ${_rupiah.format(remaining)}${debt.dueDate == null ? '' : ' • ${DateFormat('dd MMM yy','id_ID').format(debt.dueDate!)}'}'),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: progress.clamp(0.0, 1.0).toDouble(),
                    minHeight: 5,
                    color: accent,
                    backgroundColor: accent.withValues(alpha: 0.12),
                  ),
                ),
              ],
            ),
            trailing: PopupMenuButton<String>(
              onSelected: (action) {
                if (action == 'edit') onEdit(debt);
                if (action == 'delete') onDelete(debt);
                if (action == 'pay' && !paid) onPay(debt, remaining);
              },
              itemBuilder: (context) => [
                const PopupMenuItem(value: 'edit', child: Text('Edit')),
                const PopupMenuItem(value: 'delete', child: Text('Hapus')),
                if (!paid) const PopupMenuItem(value: 'pay', child: Text('Bayar')),
              ],
            ),
          );
        },
      )).toList(),
      ),
    );
  }
}

class DebtSection extends StatefulWidget {
  const DebtSection({super.key, required this.database});

  final AppDatabase database;

  @override
  State<DebtSection> createState() => _DebtSectionState();
}

class _DebtSectionState extends State<DebtSection> {
  Future<void> _addDebt(String direction) async {
    final party = TextEditingController();
    final title = TextEditingController();
    final amount = TextEditingController();
    final notes = TextEditingController();
    DateTime? dueDate;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(direction == 'payable' ? 'Catat utang' : 'Catat piutang'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                controller: party,
                decoration: InputDecoration(
                  prefixIcon: Icon(Icons.person_outline_rounded), labelText: direction == 'payable' ? 'Nama pemberi pinjaman' : 'Nama peminjam',
                ),
              ), const SizedBox(height: 12),
              TextField(controller: title, decoration: const InputDecoration(prefixIcon: Icon(Icons.edit_note_rounded), labelText: 'Keterangan')), const SizedBox(height: 12),
              TextField(
                controller: amount,
                keyboardType: TextInputType.number, inputFormatters: const [RupiahInputFormatter()],
                decoration: const InputDecoration(prefixIcon: Icon(Icons.payments_outlined), labelText: 'Total nominal (Rp)'),
              ), const SizedBox(height: 12),
              TextField(controller: notes, decoration: const InputDecoration(prefixIcon: Icon(Icons.notes_rounded), labelText: 'Catatan (opsional)')),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Jatuh tempo (opsional)'),
                subtitle: Text(dueDate == null
                    ? 'Belum ditentukan'
                    : DateFormat('dd MMMM yyyy', 'id_ID').format(dueDate!)),
                trailing: const Icon(Icons.calendar_month),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: dialogContext,
                    initialDate: dueDate ?? DateTime.now(),
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) setDialogState(() => dueDate = picked);
                },
              ),
            ]),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () async {
                final value = int.tryParse(amount.text.replaceAll('.', '').replaceAll(',', '')) ?? 0;
                try {
                  await widget.database.addDebt(
                    direction: direction,
                    partyName: party.text,
                    title: title.text,
                    amount: value,
                    dueDate: dueDate,
                    notes: notes.text,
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
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    party.dispose();
    title.dispose();
    amount.dispose();
    notes.dispose();
  }

  Future<void> _editDebt(Debt debt) async {
    final party = TextEditingController(text: debt.partyName);
    final title = TextEditingController(text: debt.title);
    final amount = TextEditingController(text: formatThousands(debt.amount));
    final notes = TextEditingController(text: debt.notes ?? '');
    DateTime? dueDate = debt.dueDate;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(debt.direction == 'payable' ? 'Edit utang' : 'Edit piutang'),
          content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: party, decoration: const InputDecoration(prefixIcon: Icon(Icons.person_outline_rounded), labelText: 'Nama pihak terkait')), const SizedBox(height: 12),
            TextField(controller: title, decoration: const InputDecoration(prefixIcon: Icon(Icons.edit_note_rounded), labelText: 'Keterangan')), const SizedBox(height: 12),
            TextField(controller: amount, keyboardType: TextInputType.number, inputFormatters: const [RupiahInputFormatter()], decoration: const InputDecoration(prefixIcon: Icon(Icons.payments_outlined), labelText: 'Total nominal (Rp)')), const SizedBox(height: 12),
            TextField(controller: notes, decoration: const InputDecoration(prefixIcon: Icon(Icons.notes_rounded), labelText: 'Catatan')),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Jatuh tempo'),
              subtitle: Text(dueDate == null ? 'Belum ditentukan' : DateFormat('dd MMM yyyy', 'id_ID').format(dueDate!)),
              trailing: const Icon(Icons.calendar_month),
              onTap: () async {
                final picked = await showDatePicker(context: dialogContext, initialDate: dueDate ?? DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2100));
                if (picked != null) setDialogState(() => dueDate = picked);
              },
            ),
          ])),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Batal')),
            FilledButton(onPressed: () async {
              final value = int.tryParse(amount.text.replaceAll('.', '').replaceAll(',', '')) ?? 0;
              try {
                await widget.database.updateDebt(debtId: debt.id, partyName: party.text, title: title.text, amount: value, dueDate: dueDate, notes: notes.text);
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              } catch (e) {
                if (dialogContext.mounted) ScaffoldMessenger.of(dialogContext).showSnackBar(SnackBar(content: Text(e.toString())));
              }
            }, child: const Text('Simpan perubahan')),
          ],
        ),
      ),
    );
    party.dispose(); title.dispose(); amount.dispose(); notes.dispose();
  }

  Future<void> _deleteDebt(Debt debt) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus rencana?'),
        content: Text('Data "${debt.title}" akan dihapus. Data dengan riwayat pembayaran tidak dapat dihapus.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await widget.database.deleteDebt(debt.id);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _payDebt(Debt debt, int remaining) async {
    final accounts = await widget.database.watchAccounts().first;
    if (!mounted) return;
    if (accounts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tambahkan rekening terlebih dahulu.')),
      );
      return;
    }
    final amount = TextEditingController(text: formatThousands(remaining));
    String accountId = accounts.first.id;
    final value = await showDialog<int>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(scrollable: true, 
          title: Text(debt.direction == 'payable' ? 'Bayar utang' : 'Terima pembayaran piutang'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('Sisa: ${_rupiah.format(remaining)}'),
            TextField(
              controller: amount,
              keyboardType: TextInputType.number, inputFormatters: const [RupiahInputFormatter()],
              decoration: const InputDecoration(prefixIcon: Icon(Icons.payments_outlined), labelText: 'Nominal pembayaran (Rp)'),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(isExpanded: true, 
              initialValue: accountId,
              decoration: const InputDecoration(prefixIcon: Icon(Icons.account_balance_wallet_outlined), labelText: 'Rekening'),
              items: accounts.map((a) => DropdownMenuItem(value: a.id, child: Text(a.name))).toList(),
              onChanged: (v) => setDialogState(() => accountId = v ?? accountId),
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Batal')),
            FilledButton(
              onPressed: () {
                final parsed = int.tryParse(amount.text.replaceAll('.', '').replaceAll(',', '')) ?? 0;
                Navigator.pop(dialogContext, parsed);
              },
              child: const Text('Simpan pembayaran'),
            ),
          ],
        ),
      ),
    );
    amount.dispose();
    if (value == null || value <= 0) return;
    try {
      await widget.database.addDebtPayment(
        debtId: debt.id,
        accountId: accountId,
        amount: value,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Utang & piutang', style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(child: FilledButton.tonalIcon(
          onPressed: () => _addDebt('payable'),
          icon: const Icon(Icons.call_made, size: 18),
          label: const Text('Utang'),
        )),
        const SizedBox(width: 10),
        Expanded(child: FilledButton.tonalIcon(
          onPressed: () => _addDebt('receivable'),
          icon: const Icon(Icons.call_received, size: 18),
          label: const Text('Piutang'),
        )),
      ]),
      const SizedBox(height: 10),
      StreamBuilder<List<Debt>>(
        stream: widget.database.watchDebts(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Text('Data utang/piutang tidak dapat dimuat.');
          final items = snapshot.data ?? [];
          if (items.isEmpty) {
            return const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('Belum ada catatan utang atau piutang.'),
              ),
            );
          }
          final payable = items.where((d) => d.direction == 'payable').toList();
          final receivable = items.where((d) => d.direction == 'receivable').toList();
          return Column(children: [
            _DebtGroup(title: 'Pinjaman / Utang', icon: Icons.call_made, debts: payable, database: widget.database, onEdit: _editDebt, onDelete: _deleteDebt, onPay: _payDebt),
            const SizedBox(height: 8),
            _DebtGroup(title: 'Piutang', icon: Icons.call_received, debts: receivable, database: widget.database, onEdit: _editDebt, onDelete: _deleteDebt, onPay: _payDebt),
          ]);
        },
      ),
    ],
  );
}
