part of 'dashboard_screen.dart';

Future<void> _openCatat(BuildContext context, AppDatabase db,
    {String type = 'expense'}) async {
  final accounts = await db.watchAccounts().first;
  final expense = await _categoriesFor(db, 'expense');
  final income = await _categoriesFor(db, 'income');
  if (!context.mounted) return;
  if (accounts.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tambahkan rekening terlebih dahulu.')));
    return;
  }
  await Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => _CatatPage(
        database: db, accounts: accounts, expense: expense, income: income,
        initialType: type),
  ));
}

/// Catat transaksi: nominal besar, kategori bulat, dan papan angka sendiri.
class _CatatPage extends StatefulWidget {
  const _CatatPage({
    required this.database,
    required this.accounts,
    required this.expense,
    required this.income,
    required this.initialType,
  });
  final String initialType;
  final AppDatabase database;
  final List<Account> accounts;
  final List<String> expense;
  final List<String> income;

  @override
  State<_CatatPage> createState() => _CatatPageState();
}

class _CatatPageState extends State<_CatatPage> {
  static const _keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', '000', '0', '⌫'];

  final _note = TextEditingController();
  late String _type = widget.initialType;
  String _digits = '';
  late String _category =
      (widget.initialType == 'income' ? widget.income : widget.expense).first;
  late String _fromId = widget.accounts
      .firstWhere((a) => a.type == 'Tunai', orElse: () => widget.accounts.first)
      .id;
  String? _toId;
  bool _saving = false;

  int get _amount => int.tryParse(_digits) ?? 0;

  /// Rekening tujuan transfer; selalu berbeda dari rekening asal.
  String? get _target {
    final others = widget.accounts.where((a) => a.id != _fromId);
    if (others.isEmpty) return null;
    return others.any((a) => a.id == _toId) ? _toId : others.first.id;
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _press(String key) => setState(() {
        if (key == '⌫') {
          if (_digits.isNotEmpty) _digits = _digits.substring(0, _digits.length - 1);
        } else if ((_digits + key).length <= 12) {
          _digits = int.parse(_digits + key) == 0 ? '' : _digits + key;
        }
      });

  void _setType(String type) => setState(() {
        _type = type;
        if (type == 'income') _category = widget.income.first;
        if (type == 'expense') _category = widget.expense.first;
      });

  Future<void> _save() async {
    final messenger = ScaffoldMessenger.of(context);
    final target = _target;
    if (_type == 'transfer' && target == null) {
      messenger.showSnackBar(const SnackBar(
          content: Text('Minimal dua rekening diperlukan untuk transfer.')));
      return;
    }
    setState(() => _saving = true);
    final note = _note.text.trim();
    try {
      final db = widget.database;
      if (_type == 'transfer') {
        await db.createTransfer(
            fromAccountId: _fromId,
            toAccountId: target!,
            amount: _amount,
            title: note.isEmpty ? 'Transfer antar rekening' : note);
      } else if (_type == 'income') {
        await db.addIncome(
            accountId: _fromId,
            amount: _amount,
            title: note.isEmpty ? _category : note,
            category: _category);
      } else {
        await db.addExpense(
            accountId: _fromId,
            amount: _amount,
            title: note.isEmpty ? _category : note,
            category: _category);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => _saving = false);
      messenger.showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Widget _accountPicker(String label, String value, Iterable<Account> accounts,
          ValueChanged<String> onChanged) =>
      DropdownButtonFormField<String>(
        key: ValueKey('$label-$value'),
        isExpanded: true,
        initialValue: value,
        decoration: InputDecoration(labelText: label),
        items: [
          for (final a in accounts) DropdownMenuItem(value: a.id, child: Text(a.name)),
        ],
        onChanged: (v) {
          if (v != null) setState(() => onChanged(v));
        },
      );

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final categories = _type == 'income' ? widget.income : widget.expense;
    final target = _target;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text('Catatan baru', style: AppTheme.display(27)),
        actions: [
          _HeaderActionButton(
              icon: Icons.close_rounded,
              tooltip: 'Batal',
              onTap: () => Navigator.pop(context)),
          const SizedBox(width: 16),
        ],
      ),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              children: [
                SizedBox(
                  height: 66,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(formatThousands(_amount),
                        style: AppTheme.display(52, color: primary)),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(alignment: WrapAlignment.center, spacing: 8, children: [
                  for (final (type, label) in const [
                    ('expense', 'Keluar'),
                    ('income', 'Masuk'),
                    ('transfer', 'Pindah'),
                  ])
                    ChoiceChip(
                      showCheckmark: false,
                      label: Text(label),
                      selected: _type == type,
                      onSelected: (_) => _setType(type),
                    ),
                ]),
                const SizedBox(height: 12),
                if (_type != 'transfer')
                  SizedBox(
                    height: 92,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (final name in categories)
                          SizedBox(
                            width: 72,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(36),
                              onTap: () => setState(() => _category = name),
                              child: Column(children: [
                                CircleAvatar(
                                  radius: 26,
                                  backgroundColor: _category == name ? primary : Colors.white,
                                  foregroundColor: _category == name ? Colors.white : primary,
                                  child: Text(name.characters.take(2).toString()),
                                ),
                                const SizedBox(height: 4),
                                Text(name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 11)),
                              ]),
                            ),
                          ),
                      ],
                    ),
                  ),
                const SizedBox(height: 4),
                _accountPicker(_type == 'transfer' ? 'Dari rekening' : 'Rekening',
                    _fromId, widget.accounts, (v) => _fromId = v),
                if (_type == 'transfer' && target != null) ...[
                  const SizedBox(height: 8),
                  _accountPicker('Ke rekening', target,
                      widget.accounts.where((a) => a.id != _fromId), (v) => _toId = v),
                ],
                const SizedBox(height: 8),
                TextField(
                  controller: _note,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(labelText: 'Keterangan (opsional)'),
                ),
              ],
            ),
          ),
          // Papan angka disembunyikan saat papan ketik HP terbuka.
          if (MediaQuery.viewInsetsOf(context).bottom == 0)
            LayoutBuilder(builder: (context, box) {
              final short = MediaQuery.sizeOf(context).height < 720;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Wrap(children: [
                  for (final key in _keys)
                    SizedBox(
                      width: (box.maxWidth - 40) / 3,
                      height: short ? 40 : 54,
                      child: TextButton(
                        onPressed: () => _press(key),
                        style: TextButton.styleFrom(foregroundColor: AppTheme.ink),
                        child: key == '⌫'
                            ? const Icon(Icons.backspace_outlined, semanticLabel: 'Hapus angka')
                            : Text(key, style: AppTheme.display(26)),
                      ),
                    ),
                ]),
              );
            }),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _saving || _amount <= 0 ? null : _save,
                child: Text(_saving ? 'Menyimpan...' : 'Simpan'),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
