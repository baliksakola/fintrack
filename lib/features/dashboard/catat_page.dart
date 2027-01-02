part of 'dashboard_screen.dart';

Future<void> _openCatat(BuildContext context, AppDatabase db,
    {String type = 'expense', String? category}) async {
  final accounts = await db.watchAccounts().first;
  final expense = await _categoriesFor(db, 'expense');
  final income = await _categoriesFor(db, 'income');
  if (!context.mounted) return;
  if (accounts.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tambahkan rekening terlebih dahulu.')));
    return;
  }
  // Favorit: kombinasi yang sering diulang dalam 120 hari terakhir.
  final since = DateTime.now().subtract(const Duration(days: 120));
  final all = await db.watchTransactions().first;
  final counts = <String, ({FinanceTransaction tx, int n})>{};
  for (final tx in all) {
    if (tx.type == 'transfer' || tx.occurredAt.isBefore(since)) continue;
    final key = '${tx.type}|${tx.title}|${tx.category}|${tx.amount}|${tx.accountId}';
    final old = counts[key];
    counts[key] = (tx: old?.tx ?? tx, n: (old?.n ?? 0) + 1);
  }
  final favorites = [
    for (final e in (counts.values.where((e) => e.n >= 2).toList()
          ..sort((a, b) => b.n.compareTo(a.n)))
        .take(6))
      e.tx
  ];
  // Rekening terakhir yang dipakai menjadi pilihan awal.
  String? lastAccountId;
  for (final tx in all) {
    if (tx.type != 'transfer' && accounts.any((a) => a.id == tx.accountId)) {
      lastAccountId = tx.accountId;
      break;
    }
  }
  if (!context.mounted) return;
  await Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => _CatatPage(
        database: db, accounts: accounts, expense: expense, income: income,
        initialType: type, initialCategory: category,
        favorites: favorites, lastAccountId: lastAccountId),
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
    this.initialCategory,
    this.favorites = const [],
    this.lastAccountId,
  });
  final List<FinanceTransaction> favorites;
  final String? lastAccountId;
  final String initialType;
  final String? initialCategory;
  final AppDatabase database;
  final List<Account> accounts;
  final List<String> expense;
  final List<String> income;

  @override
  State<_CatatPage> createState() => _CatatPageState();
}

class _CatatPageState extends State<_CatatPage> {
  final _note = TextEditingController();
  late String _type = widget.initialType;
  String _digits = '';
  late String _category = () {
    final list =
        widget.initialType == 'income' ? widget.income : widget.expense;
    final wanted = widget.initialCategory;
    return wanted != null && list.contains(wanted) ? wanted : list.first;
  }();
  late String _fromId = widget.lastAccountId ??
      widget.accounts
          .firstWhere((a) => a.type == 'Tunai',
              orElse: () => widget.accounts.first)
          .id;
  String? _toId;
  bool _saving = false;
  DateTime? _date;
  /// Bagian struk yang sudah dipisah (hanya untuk pengeluaran).
  final _parts = <({String category, int amount})>[];

  int get _total => _parts.fold(_amount, (sum, p) => sum + p.amount);

  void _addPart() => setState(() {
        _parts.add((category: _category, amount: _amount));
        _digits = '';
      });

  int get _amount => evaluateExpression(_digits);

  /// Isi formulir dari transaksi favorit; tetap menunggu tombol simpan.
  void _useFavorite(FinanceTransaction tx) => setState(() {
        _type = tx.type;
        _parts.clear();
        final list = tx.type == 'income' ? widget.income : widget.expense;
        _category = tx.category != null && list.contains(tx.category)
            ? tx.category!
            : list.first;
        _note.text = tx.title == tx.category ? '' : tx.title;
        _digits = '${tx.amount}';
        if (widget.accounts.any((a) => a.id == tx.accountId)) {
          _fromId = tx.accountId;
        }
      });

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

  void _press(String key) =>
      setState(() => _digits = pressKey(_digits, key));

  void _setType(String type) => setState(() {
        _type = type;
        _parts.clear();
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
            title: note.isEmpty ? 'Transfer antar rekening' : note,
            date: _date);
      } else if (_type == 'income') {
        await db.addIncome(
            accountId: _fromId,
            amount: _amount,
            title: note.isEmpty ? _category : note,
            category: _category,
            date: _date);
      } else if (_parts.isNotEmpty) {
        await db.addSplitExpense(
            accountId: _fromId,
            parts: [
              ..._parts,
              if (_amount > 0) (category: _category, amount: _amount),
            ],
            title: note,
            date: _date);
      } else {
        await db.addExpense(
            accountId: _fromId,
            amount: _amount,
            title: note.isEmpty ? _category : note,
            category: _category,
            date: _date);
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

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
        context: context,
        initialDate: _date ?? now,
        firstDate: DateTime(now.year - 5),
        lastDate: now);
    if (picked == null || !mounted) return;
    // Jam tetap mengikuti saat dicatat.
    setState(() => _date = DateTime(
        picked.year, picked.month, picked.day, now.hour, now.minute));
  }

  static const _ceriaKeys = [
    '×', '7', '8', '9',
    '÷', '4', '5', '6',
    '−', '1', '2', '3',
    '+', '000', '0', '⌫',
  ];

  /// "2000+3000" menjadi "2.000 + 3.000".
  String get _expression => _digits.splitMapJoin(RegExp(r'[+−×÷]'),
      onMatch: (m) => ' ${m[0]} ',
      onNonMatch: (n) => n.isEmpty ? '' : formatThousands(int.parse(n)));

  @override
  Widget build(BuildContext context) {
    final categories =
        _type == 'income' ? widget.income : widget.expense;
    final target = _target;
    final primary = Theme.of(context).colorScheme.primary;
    final soft = Color.lerp(AppTheme.surface, primary, 0.12)!;
    final short = MediaQuery.sizeOf(context).height < 720;
    final calculating = RegExp(r'[+−×÷]').hasMatch(_digits);
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text('Catatan baru', style: AppTheme.display(22)),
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
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              children: [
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
                const SizedBox(height: 8),
                if (widget.favorites.isNotEmpty && _type != 'transfer') ...[
                  SizedBox(
                    height: 40,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (final tx in widget.favorites)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ActionChip(
                              avatar: const Icon(Icons.star_rounded, size: 16),
                              label: Text(
                                  '${tx.title} · ${formatThousands(tx.amount)}'),
                              onPressed: () => _useFavorite(tx),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                if (_parts.isNotEmpty)
                  Wrap(spacing: 6, children: [
                    for (final (i, part) in _parts.indexed)
                      InputChip(
                        label: Text(
                            '${part.category} · ${formatThousands(part.amount)}'),
                        deleteButtonTooltipMessage: 'Hapus bagian',
                        onDeleted: () => setState(() => _parts.removeAt(i)),
                      ),
                  ]),
                if (_type != 'transfer')
                  LayoutBuilder(
                    builder: (context, box) => Wrap(children: [
                      for (final name in categories)
                        SizedBox(
                          width: box.maxWidth / 4,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () => setState(() => _category = name),
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 6),
                              child: Column(children: [
                                _EmojiBubble(_emojiFor(name),
                                    size: 46,
                                    tint: _tintFor(name),
                                    color:
                                        _category == name ? primary : null),
                                const SizedBox(height: 4),
                                Text(name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: _category == name
                                            ? FontWeight.w800
                                            : FontWeight.w500)),
                              ]),
                            ),
                          ),
                        ),
                    ]),
                  ),
                Row(children: [
                  const _Pipo(size: 56),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _PipoSays(switch (_type) {
                      'income' => 'Asyik, ada rezeki masuk! 🌰',
                      'transfer' => 'Pindah kantong, ya?',
                      _ => 'Jajan apa hari ini?',
                    }),
                  ),
                ]),
                Align(
                  alignment: Alignment.centerLeft,
                  child: ActionChip(
                    avatar: const Icon(Icons.event_rounded, size: 18),
                    label: Text(_date == null
                        ? 'Hari ini'
                        : DateFormat('d MMM yyyy', 'id_ID').format(_date!)),
                    onPressed: _pickDate,
                  ),
                ),
                const SizedBox(height: 8),
                _accountPicker(
                    _type == 'transfer' ? 'Dari rekening' : 'Rekening',
                    _fromId,
                    widget.accounts,
                    (v) => _fromId = v),
                if (_type == 'transfer' && target != null) ...[
                  const SizedBox(height: 8),
                  _accountPicker(
                      'Ke rekening',
                      target,
                      widget.accounts.where((a) => a.id != _fromId),
                      (v) => _toId = v),
                ],
                const SizedBox(height: 8),
                TextField(
                  controller: _note,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                      labelText: 'Keterangan (opsional)'),
                ),
              ],
            ),
          ),
          Material(
            color: soft,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(26)),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: Column(children: [
                if (calculating || _parts.isNotEmpty)
                  Text(
                      calculating
                          ? _expression
                          : '${_parts.length} bagian · total ${formatThousands(_total)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 12, color: AppTheme.muted)),
                SizedBox(
                  height: 34,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(formatThousands(_amount),
                        style: AppTheme.display(32, color: primary)),
                  ),
                ),
                // Papan angka disembunyikan saat papan ketik HP terbuka.
                if (MediaQuery.viewInsetsOf(context).bottom == 0)
                  LayoutBuilder(
                    builder: (context, box) => Wrap(children: [
                      for (final key in _ceriaKeys)
                        SizedBox(
                          width: box.maxWidth / 4,
                          height: short ? 40 : 52,
                          child: Padding(
                            padding: const EdgeInsets.all(2),
                            child: TextButton(
                              onPressed: () => _press(key),
                              style: TextButton.styleFrom(
                                minimumSize: Size.zero,
                                padding: EdgeInsets.zero,
                                tapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                                backgroundColor: AppTheme.surface,
                                foregroundColor: '×÷−+'.contains(key)
                                    ? primary
                                    : AppTheme.ink,
                              ),
                              child: key == '⌫'
                                  ? const Icon(Icons.backspace_outlined,
                                      semanticLabel: 'Hapus angka')
                                  : Text(key, style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w700)),
                            ),
                          ),
                        ),
                    ]),
                  ),
                const SizedBox(height: 6),
                Row(children: [
                  if (_type == 'expense') ...[
                    Tooltip(
                      message: 'Simpan bagian ini, lalu isi kategori lain',
                      child: OutlinedButton(
                        onPressed:
                            _saving || _amount <= 0 ? null : _addPart,
                        style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 48)),
                        child: const Text('+ Pisah'),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: FilledButton(
                      onPressed: _saving || _total <= 0 ? null : _save,
                      child: Text(_saving ? 'Menyimpan...' : 'Simpan'),
                    ),
                  ),
                ]),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}
