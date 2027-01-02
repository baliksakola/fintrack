part of 'dashboard_screen.dart';

/// Halaman-halaman utama bertema Pipo.
const _emojis = {
  'Gaji': '💰',
  'Bonus': '🎁',
  'Usaha': '🏪',
  'Investasi': '📈',
  'Hadiah': '🎀',
  'Makanan': '🍜',
  'Transportasi': '🛵',
  'Belanja': '🛍️',
  'Tagihan': '🧾',
  'Kesehatan': '💊',
  'Pendidikan': '📚',
  'Hiburan': '🎮',
  'Lainnya': '✨',
};

String _emojiFor(String? category) =>
    _emojis[category == null ? null : parentCategory(category)] ?? '🏷️';

/// Ikon garis untuk tiap penanda, agar tampilan tenang dan seragam.
const _lineIcons = <String, IconData>{
  '💰': Icons.south_west_rounded,
  '💸': Icons.north_east_rounded,
  '🔁': Icons.swap_horiz_rounded,
  '📅': Icons.calendar_today_outlined,
  '🎁': Icons.card_giftcard_outlined,
  '🏪': Icons.storefront_outlined,
  '📈': Icons.trending_up_rounded,
  '🎀': Icons.redeem_outlined,
  '🍜': Icons.restaurant_outlined,
  '🛵': Icons.directions_car_outlined,
  '🛍️': Icons.shopping_bag_outlined,
  '🧾': Icons.receipt_long_outlined,
  '💊': Icons.medical_services_outlined,
  '📚': Icons.school_outlined,
  '🎮': Icons.sports_esports_outlined,
  '✨': Icons.more_horiz_rounded,
  '🏷️': Icons.sell_outlined,
  '🏦': Icons.account_balance_outlined,
  '📱': Icons.phone_iphone_outlined,
  '💵': Icons.payments_outlined,
  '🐷': Icons.savings_outlined,
  '👛': Icons.account_balance_wallet_outlined,
  '🎯': Icons.track_changes_outlined,
  '🤝': Icons.handshake_outlined,
  '📊': Icons.bar_chart_rounded,
  '🔍': Icons.search_rounded,
  '🔮': Icons.insights_outlined,
  '⚙️': Icons.settings_outlined,
};

const _accountEmojis = {
  'Bank': '🏦',
  'E-Wallet': '📱',
  'Tunai': '💵',
  'Tabungan': '🐷',
  'Lainnya': '👛',
};

/// Warna aksen yang konsisten untuk sebuah nama (kategori, jenis rekening).
Color _tintFor(String key) {
  final sum = key.codeUnits.fold<int>(0, (a, b) => (a * 31 + b) & 0x7fffffff);
  return _ceriaChartColors[sum % _ceriaChartColors.length];
}

const _accountTints = {
  'Bank': Color(0xFF7FB0F0),
  'E-Wallet': Color(0xFFFFB866),
  'Tunai': Color(0xFF7CC9A0),
};

const _ceriaChartColors = [
  Color(0xFFF28AAE), Color(0xFFFFB866), Color(0xFF7CC9A0), Color(0xFF7FB0F0),
  Color(0xFFB69CF0), Color(0xFF6FCFD0),
];

class _EmojiBubble extends StatelessWidget {
  const _EmojiBubble(this.emoji, {this.size = 42, this.color, this.tint});
  final String emoji;
  final double size;
  final Color? color;

  /// Warna aksen lembut untuk latar dan ikon (mis. per kategori).
  final Color? tint;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color ??
                (tint?.withValues(alpha: 0.18) ??
                    AppTheme.ink.withValues(alpha: 0.06)),
            shape: BoxShape.circle,
          ),
          child: Icon(_lineIcons[emoji] ?? Icons.sell_outlined,
              size: size * 0.5,
              color: tint != null && color == null
                  ? Color.lerp(tint, Colors.black, 0.3)
                  : color == Theme.of(context).colorScheme.primary
                  ? Theme.of(context).colorScheme.onPrimary
                  : Theme.of(context).colorScheme.primary.withValues(alpha: 0.9)),
        ),
      );
}

/// Kerangka halaman tema Ceria: kepala berwarna, lembar putih, menu bawah.
class _CeriaShell extends StatelessWidget {
  const _CeriaShell({
    required this.title,
    required this.greeting,
    required this.selected,
    required this.onSelect,
    required this.onCatat,
    required this.actions,
    required this.child,
    this.onTitleTap,
  });
  final String title;
  final String greeting;
  final int selected;
  final ValueChanged<int> onSelect;
  final VoidCallback onCatat;
  final VoidCallback? onTitleTap;
  final List<Widget> actions;
  final Widget child;

  static const _tabs = [
    (0, Icons.home_outlined, 'Buku kas'),
    (5, Icons.account_balance_wallet_outlined, 'Dompet'),
    (6, Icons.bar_chart_rounded, 'Analisis'),
    (4, Icons.more_horiz_rounded, 'Lainnya'),
  ];

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Scaffold(
      body: ColoredBox(
        color: AppTheme.header,
        child: SafeArea(
          bottom: false,
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 16, 14),
              child: Row(children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Sapaan hanya di Buku kas; halaman lain cukup judul.
                      if (selected == 0)
                        Text(greeting,
                            style: const TextStyle(
                                fontSize: 12, color: Colors.white)),
                      GestureDetector(
                        onTap: onTitleTap,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(title,
                              maxLines: 1,
                              style: AppTheme.display(21, color: Colors.white)),
                        ),
                      ),
                    ],
                  ),
                ),
                if (actions.isEmpty) const SizedBox(height: 44),
                ...actions,
              ]),
            ),
            Expanded(
              child: ClipRRect(
                // Beranda menyambung dengan latar Pipo.
                borderRadius: BorderRadius.vertical(
                    top: Radius.circular(selected == 0 ? 0 : 28)),
                // Material agar efek sentuh ListTile tetap terlihat.
                child: Material(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  child: child,
                ),
              ),
            ),
          ]),
        ),
      ),
      floatingActionButton: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.6, end: 1),
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutBack,
        builder: (context, v, child) => Transform.scale(scale: v, child: child),
        child: FloatingActionButton(
          tooltip: 'Catat',
          onPressed: onCatat,
          child: const Icon(Icons.edit_outlined),
        ),
      ),
      bottomNavigationBar: Material(
        color: AppTheme.surface,
        elevation: 8,
        child: SafeArea(
          top: false,
          child: Row(children: [
            for (final (index, icon, label) in _tabs)
              Expanded(
                child: Semantics(
                  selected: selected == index,
                  button: true,
                  child: InkWell(
                    onTap: () => onSelect(index),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        AnimatedContainer(
                          duration: _motion(context),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 2),
                          decoration: BoxDecoration(
                            color: selected == index
                                ? primary.withValues(alpha: 0.16)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: ExcludeSemantics(
                            child: Icon(icon,
                                size: 22,
                                color: selected == index
                                    ? primary
                                    : AppTheme.muted),
                          ),
                        ),
                        Text(label,
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: selected == index
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                              color: selected == index
                                  ? primary
                                  : AppTheme.muted,
                            )),
                      ]),
                    ),
                  ),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

/// Beranda Ceria: ringkasan bulan ini, anggaran, target, dan catatan terakhir.
class _CeriaBook extends StatefulWidget {
  const _CeriaBook({required this.database, required this.onOpen});
  final AppDatabase database;
  final ValueChanged<int> onOpen;

  @override
  State<_CeriaBook> createState() => _CeriaBookState();
}

class _CeriaBookState extends State<_CeriaBook> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  void _shift(int step) =>
      setState(() => _month = DateTime(_month.year, _month.month + step));

  @override
  Widget build(BuildContext context) {
    final database = widget.database;
    final onOpen = widget.onOpen;
    return ListView(
      padding: const EdgeInsets.only(bottom: 96),
      children: [
        _PipoHero(database: database),
        const SizedBox(height: 12),
        for (final child in [
        Wrap(spacing: 8, runSpacing: 4, children: [
          ActionChip(
            avatar: const Icon(Icons.list_alt_rounded, size: 18),
            label: const Text('Detail'),
            onPressed: () => onOpen(1),
          ),
          ActionChip(
            avatar: const Icon(Icons.calendar_month_outlined, size: 18),
            label: const Text('Kalender'),
            onPressed: () => onOpen(3),
          ),
        ]),
        _CeriaMonthCard(
          database: database,
          month: _month,
          onShift: _shift,
        ),
        _ShortfallCard(database: database),
        _CategoryChips(database: database),
        _CeriaBudget(database: database),
        _CeriaGoals(database: database),
        _CeriaRecent(database: database, onOpen: onOpen),
        _BackupReminder(database: database),
        const _SideloadReminder(),
        ])
          Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: child),
      ],
    );
  }
}

class _CeriaMonthCard extends StatelessWidget {
  const _CeriaMonthCard(
      {required this.database, required this.month, required this.onShift});
  final AppDatabase database;
  final DateTime month;
  final ValueChanged<int> onShift;

  @override
  Widget build(BuildContext context) => _ActiveTransactions(
        database: database,
        builder: (context, list) {
          var income = 0;
          var expense = 0;
          for (final tx in list) {
            if (tx.occurredAt.year != month.year ||
                tx.occurredAt.month != month.month) {
              continue;
            }
            if (tx.type == 'income') income += tx.amount;
            if (tx.type == 'expense') expense += tx.amount;
          }
          Widget total(String label, int value, Color color, IconData icon) =>
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.14),
                          shape: BoxShape.circle),
                      child: Icon(icon, size: 16, color: color),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(label,
                                style: TextStyle(
                                    fontSize: 11, color: AppTheme.muted)),
                          ),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(_money(value),
                                style: AppTheme.display(15, color: color)),
                          ),
                        ],
                      ),
                    ),
                  ]),
                ),
              );
          return _HomeCard(key: const Key('balance-card'), tint: true, children: [
            Row(children: [
              IconButton(
                  tooltip: 'Bulan sebelumnya',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => onShift(-1),
                  icon: const Icon(Icons.chevron_left_rounded)),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(DateFormat('MMMM yyyy', 'id_ID').format(month),
                      style: AppTheme.display(15)),
                ),
              ),
              IconButton(
                  tooltip: 'Bulan berikutnya',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => onShift(1),
                  icon: const Icon(Icons.chevron_right_rounded)),
              if (income > expense)
                Flexible(
                  child: Text('Rajin menabung',
                      textAlign: TextAlign.end,
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.income)),
                ),
            ]),
            const SizedBox(height: 8),
            Text('Total saldo',
                style: TextStyle(fontSize: 12, color: AppTheme.muted)),
            StreamBuilder<int>(
              stream: database.watchTotalBalance(),
              builder: (context, balance) => FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(_money(balance.data ?? 0),
                    style: AppTheme.display(34)),
              ),
            ),
            const SizedBox(height: 10),
            Row(children: [
              total('Masuk bulan ini', income, AppTheme.income,
                  Icons.south_west_rounded),
              const SizedBox(width: 10),
              total('Keluar bulan ini', expense, AppTheme.expense,
                  Icons.north_east_rounded),
            ]),
            const Divider(height: 18),
            _HomeLine('Sisa bulan ini',
                '${income < expense ? '- ' : ''}${_money((income - expense).abs())}',
                color: income < expense ? AppTheme.expense : null),
            _SafeToSpendLine(database: database),
          ]);
        },
      );
}

/// Pintasan kecil untuk mencatat pengeluaran per kategori.
class _CategoryChips extends StatelessWidget {
  const _CategoryChips({required this.database});
  final AppDatabase database;

  static const _items = [
    ('Makanan', 'Makan'),
    ('Transportasi', 'Jalan'),
    ('Belanja', 'Belanja'),
    ('Tagihan', 'Tagihan'),
  ];

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(children: [
          for (final (category, label) in _items)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: ActionChip(
              avatar: Icon(_lineIcons[_emojiFor(category)],
                  size: 16, color: Theme.of(context).colorScheme.primary),
              label: Text(label),
              backgroundColor: AppTheme.surface,
              side: BorderSide(color: AppTheme.line),
              shape: const StadiumBorder(),
              onPressed: () =>
                  _openCatat(context, database, category: category),
            )),
          ]),
        ),
      );
}

/// Peringatan saat saldo tidak cukup untuk tagihan 7 hari ke depan.
class _ShortfallCard extends StatelessWidget {
  const _ShortfallCard({required this.database});
  final AppDatabase database;

  Future<void> _enable(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    var message = 'Notifikasi belum diizinkan. Aktifkan di pengaturan HP.';
    try {
      final service = BillNotificationService.instance;
      if (await service.requestPermission()) {
        await service.syncShortfall(await database.watchBills().first,
            await database.watchTotalBalance().first,
            hideAmount: AppPreferences.hideBalance.value);
        message = 'Peringatan uang kurang aktif.';
      }
    } catch (e) {
      message = 'Notifikasi gagal diaktifkan: $e';
    }
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Bill>>(
        stream: database.watchBills(),
        builder: (context, bills) => StreamBuilder<int>(
          stream: database.watchTotalBalance(),
          builder: (context, balance) {
            final total = balance.data;
            if (total == null) return const SizedBox.shrink();
            final short = billShortfall(
                bills.data ?? const <Bill>[], total, DateTime.now());
            if (short == 0) return const SizedBox.shrink();
            return _HomeCard(children: [
              Row(children: [
                Icon(Icons.warning_amber_rounded,
                    color: AppTheme.expense),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                      'Uang kurang ${_money(short)} untuk tagihan 7 hari ke depan.',
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppTheme.expense)),
                ),
              ]),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                    onPressed: () => _enable(context),
                    child: const Text('Ingatkan lewat notifikasi')),
              ),
            ]);
          },
        ),
      );
}

/// Sisa anggaran bulan ini; tersembunyi bila belum ada anggaran.
class _CeriaBudget extends StatelessWidget {
  const _CeriaBudget({required this.database});
  final AppDatabase database;

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Budget>>(
        stream: database.watchBudgetsForMonth(DateTime.now()),
        builder: (context, budgets) => _ActiveTransactions(
          database: database,
          builder: (context, list) {
            final items = budgets.data ?? const <Budget>[];
            if (items.isEmpty) return const SizedBox.shrink();
            final spent = expenseByCategory(list, DateTime.now());
            final limit =
                items.fold<int>(0, (sum, b) => sum + b.monthlyLimit);
            final used = items.fold<int>(
                0, (sum, b) => sum + (spent[b.category] ?? 0));
            return _HomeCard(children: [
              Row(children: [
                Expanded(
                    child: Text('Anggaran', style: AppTheme.display(15))),
                Flexible(
                  child: Text(
                      used > limit
                          ? 'Lewat ${_money(used - limit)}'
                          : 'Sisa ${_money(limit - used)}',
                      textAlign: TextAlign.end,
                      style: TextStyle(
                          fontSize: 12,
                          color: used > limit
                              ? AppTheme.expense
                              : AppTheme.muted)),
                ),
              ]),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: limit <= 0 ? 0 : (used / limit).clamp(0, 1).toDouble(),
                minHeight: 10,
                borderRadius: BorderRadius.circular(8),
              ),
            ]);
          },
        ),
      );
}

class _CeriaGoals extends StatelessWidget {
  const _CeriaGoals({required this.database});
  final AppDatabase database;

  @override
  Widget build(BuildContext context) => StreamBuilder<List<FinancialGoal>>(
        stream: database.watchFinancialGoals(),
        builder: (context, snapshot) {
          final goals = (snapshot.data ?? const <FinancialGoal>[])
              .where((g) => g.savedAmount < g.targetAmount)
              .take(2)
              .toList();
          if (goals.isEmpty) return const SizedBox.shrink();
          return _HomeCard(children: [
            Text('Lumbung tabungan', style: AppTheme.display(15)),
            for (final goal in goals) ...[
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                    child: Text(goal.title,
                        maxLines: 1, overflow: TextOverflow.ellipsis)),
                Text('${goal.savedAmount * 100 ~/ goal.targetAmount}%',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ]),
              const SizedBox(height: 4),
              LinearProgressIndicator(
                value: goal.savedAmount / goal.targetAmount,
                minHeight: 8,
                borderRadius: BorderRadius.circular(8),
              ),
            ],
          ]);
        },
      );
}

class _CeriaRecent extends StatelessWidget {
  const _CeriaRecent({required this.database, required this.onOpen});
  final AppDatabase database;
  final ValueChanged<int> onOpen;

  /// Baris terbaru, dikelompokkan per hari dengan judul hari.
  List<Widget> _recentRows(
      BuildContext context, List<FinanceTransaction> items) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final out = <Widget>[];
    DateTime? last;
    for (final tx in items) {
      final day = DateTime(
          tx.occurredAt.year, tx.occurredAt.month, tx.occurredAt.day);
      if (day != last) {
        last = day;
        out.add(Container(
          width: double.infinity,
          color: AppTheme.background,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Text(
              day == today
                  ? 'Hari ini'
                  : day == DateTime(now.year, now.month, now.day - 1)
                      ? 'Kemarin'
                      : DateFormat('EEE, d MMM', 'id_ID').format(day),
              style: TextStyle(fontSize: 12, color: AppTheme.muted)),
        ));
      }
      out.add(ListTile(
        leading: _EmojiBubble(
            tx.type == 'transfer' ? '🔁' : _emojiFor(tx.category),
            tint: tx.type == 'transfer'
                ? null
                : _tintFor(tx.category ?? tx.title)),
        title: Text(tx.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: tx.category == null ||
                tx.category!.isEmpty ||
                tx.category == tx.title
            ? null
            : Text(tx.category!),
        trailing: Text(
          '${tx.type == 'income' ? '+' : tx.type == 'expense' ? '-' : ''}${_money(tx.amount)}',
          style: TextStyle(
              fontWeight: FontWeight.w700,
              color: tx.type == 'income'
                  ? AppTheme.income
                  : tx.type == 'expense'
                      ? AppTheme.expense
                      : AppTheme.muted),
        ),
        onTap: () => onOpen(1),
      ));
    }
    return out;
  }

  @override
  Widget build(BuildContext context) => _ActiveTransactions(
        database: database,
        builder: (context, list) {
          final recent = [...list]
            ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
          return Card(
            clipBehavior: Clip.antiAlias,
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 6, 0),
                child: Row(children: [
                  Expanded(
                      child: Text('Jejak terakhir',
                          style: AppTheme.display(15))),
                  TextButton(
                      onPressed: () => onOpen(1),
                      child: const Text('Semua')),
                ]),
              ),
              if (recent.isEmpty)
                _EmptyState(
                  icon: Icons.edit_note_rounded,
                  text: 'Belum ada catatan. Ketuk + untuk mulai.',
                  action: 'Catat sekarang',
                  onAction: () => _openCatat(context, database),
                ),
              ..._recentRows(context, recent.take(8).toList()),
            ]),
          );
        },
      );
}

/// Dompet: aset bersih, lalu rekening per jenis.
class _CeriaWallet extends StatelessWidget {
  const _CeriaWallet({required this.database});
  final AppDatabase database;

  Future<int> _payable(List<Debt> debts) async {
    var total = 0;
    for (final d in debts) {
      if (d.direction == 'payable') {
        total += await database.debtRemaining(d.id);
      }
    }
    return total;
  }

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
        children: [
          StreamBuilder<int>(
            stream: database.watchTotalBalance(),
            builder: (context, total) => StreamBuilder<List<Debt>>(
              stream: database.watchDebts(),
              builder: (context, debts) => FutureBuilder<int>(
                future: _payable(debts.data ?? const <Debt>[]),
                builder: (context, payable) {
                  final assets = total.data ?? 0;
                  final owed = payable.data ?? 0;
                  return _FadeIn(child: _HomeCard(tint: true, children: [
                    Text('Aset bersih',
                        style:
                            TextStyle(fontSize: 13, color: AppTheme.muted)),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(_money(assets - owed),
                          style: AppTheme.display(30)),
                    ),
                    const Divider(height: 18),
                    _HomeLine('Aset', _money(assets)),
                    _HomeLine('Utang', _money(owed)),
                  ]));
                },
              ),
            ),
          ),
          _FadeIn(delay: 80, child: _WalletTrend(database: database)),
          StreamBuilder<List<(Account, int)>>(
            stream: database.watchAccountsByBalance(),
            builder: (context, snapshot) {
              final items = snapshot.data ?? const <(Account, int)>[];
              if (items.isEmpty) {
                return _EmptyState(
                  icon: Icons.account_balance_wallet_outlined,
                  text: 'Belum ada rekening. Tambahkan yang pertama.',
                  action: 'Tambah rekening',
                  onAction: () => _showAccountDialog(context, database),
                );
              }
              final types = <String>{for (final (a, _) in items) a.type};
              return Column(children: [
                _WalletShare(items: items),
                for (final type in types)
                  Card(
                    child: Column(children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                        child: Row(children: [
                          Expanded(
                              child:
                                  Text(type, style: AppTheme.display(14))),
                          Text(
                              _money(items
                                  .where((e) => e.$1.type == type)
                                  .fold<int>(0, (sum, e) => sum + e.$2)),
                              style: TextStyle(
                                  fontSize: 12, color: AppTheme.muted)),
                        ]),
                      ),
                      for (final (account, balance) in items)
                        if (account.type == type)
                          ListTile(
                            leading: _EmojiBubble(
                                _accountEmojis[type] ?? '👛',
                                tint: _accountTints[type]),
                            title: Text(account.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis),
                            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                              Text(_money(balance),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700)),
                              Icon(Icons.chevron_right_rounded,
                                  size: 18, color: AppTheme.muted),
                            ]),
                            onTap: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                    builder: (_) => _AccountDetailPage(
                                        database: database,
                                        account: account))),
                          ),
                    ]),
                  ),
              ]);
            },
          ),
          _ArchivedAccounts(database: database),
        ],
      );
}

/// Laporan: donat per kategori, atau selisih bersih enam bulan terakhir.
class _CeriaAnalysis extends StatefulWidget {
  const _CeriaAnalysis({required this.database});
  final AppDatabase database;

  @override
  State<_CeriaAnalysis> createState() => _CeriaAnalysisState();
}

class _CeriaAnalysisState extends State<_CeriaAnalysis> {
  String _mode = 'expense';
  String _group = 'category';
  Map<String, String> _accountNames = {};
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTimeRange? _range;
  String _rangeLabel = '';

  Map<String, int> _byCategory(List<FinanceTransaction> list, DateTime month,
      {bool custom = true}) {
    final range = custom ? _range : null;
    if (range == null && _group == 'category' && _mode == 'expense') {
      return expenseByCategory(list, month);
    }
    final type = _mode == 'income' ? 'income' : 'expense';
    final totals = <String, int>{};
    for (final tx in list) {
      final inside = range == null
          ? tx.occurredAt.year == month.year &&
              tx.occurredAt.month == month.month
          : !tx.occurredAt.isBefore(range.start) &&
              tx.occurredAt.isBefore(DateTime(
                  range.end.year, range.end.month, range.end.day + 1));
      if (tx.type != type || !inside) {
        continue;
      }
      final name = _group == 'account'
          ? (_accountNames[tx.accountId] ?? 'Rekening')
          : (tx.category ?? 'Tanpa kategori');
      totals[name] = (totals[name] ?? 0) + tx.amount;
    }
    return totals;
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Account>>(
        stream: widget.database.watchAccounts(),
        builder: (context, accounts) {
          _accountNames = {
            for (final a in accounts.data ?? const <Account>[]) a.id: a.name
          };
          return _ActiveTransactions(
            database: widget.database,
            builder: (context, list) => _MonthSwipe(
              month: _month,
              onShift: _shift,
              child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
              children: [
                _Segments(
                  value: _mode,
                  options: const [
                    ('expense', 'Pengeluaran'),
                    ('income', 'Penghasilan'),
                    ('net', 'Bersih'),
                    ('budget', 'Anggaran'),
                  ],
                  onChanged: (v) => setState(() => _mode = v),
                ),
                if (_mode == 'expense' || _mode == 'income') ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: SizedBox(
                      width: 190,
                      child: _Segments(
                        value: _group,
                        small: true,
                        options: const [
                          ('category', 'Kategori'),
                          ('account', 'Akun'),
                        ],
                        onChanged: (v) => setState(() => _group = v),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                if (_mode == 'net')
                  ..._net(list)
                else if (_mode == 'budget')
                  ..._budgets(list)
                else
                  ..._breakdown(list),
              ],
            )),
          );
        },
      );

  void _shift(int step) => setState(() {
        final base = _range?.start ?? _month;
        _month = DateTime(base.year, base.month + step);
        _range = null;
      });

  Future<void> _choosePeriod() async {
    final p = await _pickPeriod(context, _month);
    if (p == null) return;
    setState(() {
      if (p.month != null) {
        _month = p.month!;
        _range = null;
      } else {
        _range = p.range;
        _rangeLabel = p.label;
      }
    });
  }

  Future<void> _chooseMonth() async {
    final picked = await _pickMonth(context, _month);
    if (picked != null) {
      setState(() {
        _month = picked;
        _range = null;
      });
    }
  }

  Widget _monthBar({bool period = false}) {
    void shift(int step) => _shift(step);
    return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      IconButton(
          tooltip: 'Bulan sebelumnya',
          onPressed: () => shift(-1),
          icon: const Icon(Icons.chevron_left_rounded)),
      Flexible(
        child: InkWell(
          key: const Key('pilih-periode'),
          borderRadius: BorderRadius.circular(12),
          onTap: period ? _choosePeriod : _chooseMonth,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Flexible(
                child: Text(
                    period && _range != null
                        ? _rangeLabel
                        : DateFormat('MMMM yyyy', 'id_ID').format(_month),
                    style: AppTheme.display(16)),
              ),
              Icon(Icons.arrow_drop_down_rounded,
                  color: Theme.of(context).colorScheme.primary),
            ]),
          ),
        ),
      ),
      IconButton(
          tooltip: 'Bulan berikutnya',
          onPressed: () => shift(1),
          icon: const Icon(Icons.chevron_right_rounded)),
    ]);
  }

  String _icon(String key) => _group == 'account' ? '🏦' : _emojiFor(key);

  Widget _budgetTile(Budget b, int used) {
    final over = used > b.monthlyLimit;
    return ListTile(
      leading: _EmojiBubble(_emojiFor(b.category), tint: _tintFor(b.category)),
      title: Text(b.category, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        LinearProgressIndicator(
          value: b.monthlyLimit <= 0
              ? 0
              : (used / b.monthlyLimit).clamp(0, 1).toDouble(),
          minHeight: 6,
          color: over ? AppTheme.expense : null,
          borderRadius: BorderRadius.circular(6),
        ),
        Text('${_money(used)} dari ${_money(b.monthlyLimit)}',
            style: TextStyle(fontSize: 11, color: AppTheme.muted)),
      ]),
      trailing: Text(
          over
              ? 'Lewat ${_money(used - b.monthlyLimit)}'
              : 'Sisa ${_money(b.monthlyLimit - used)}',
          style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: over ? AppTheme.expense : null)),
    );
  }

  List<Widget> _budgets(List<FinanceTransaction> list) {
    final spent = expenseByCategory(list, _month);
    return [
      _monthBar(),
      StreamBuilder<List<Budget>>(
        stream: widget.database.watchBudgetsForMonth(_month),
        builder: (context, snapshot) {
          final items = snapshot.data ?? const <Budget>[];
          if (items.isEmpty) {
            return const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                  'Belum ada anggaran bulan ini. Atur lewat Lainnya, Anggaran.',
                  textAlign: TextAlign.center),
            );
          }
          return Card(
            child: Column(children: [
              for (final b in items) _budgetTile(b, spent[b.category] ?? 0),
            ]),
          );
        },
      ),
    ];
  }

  /// Total per kategori bulan sebelumnya. Untuk bulan berjalan hanya sampai
  /// tanggal yang sama, agar perbandingannya adil.
  Map<String, int> _previous(List<FinanceTransaction> list) {
    final now = DateTime.now();
    final current = _month.year == now.year && _month.month == now.month;
    final month = DateTime(_month.year, _month.month - 1);
    return _byCategory(
        [
          for (final tx in list)
            if (!current || tx.occurredAt.day <= now.day) tx,
        ],
        month,
        custom: false);
  }

  Widget _change(int now, int before) {
    if (_range != null) return const SizedBox.shrink();
    final text = changeLabel(now, before);
    // Naik itu baik untuk pemasukan, kurang baik untuk pengeluaran.
    final good = _mode == 'income' ? now > before : now < before;
    return Text(text,
        textAlign: TextAlign.center,
        style: TextStyle(
            fontSize: 11,
            color: now == before || before == 0
                ? AppTheme.muted
                : good
                    ? AppTheme.income
                    : AppTheme.expense));
  }

  List<Widget> _breakdown(List<FinanceTransaction> list) {
    final previous = _previous(list);
    final before = previous.values.fold<int>(0, (sum, v) => sum + v);
    final entries = _byCategory(list, _month).entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final total = entries.fold<int>(0, (sum, e) => sum + e.value);
    return [
      _monthBar(period: true),
      Center(child: _donut(entries, total)),
      if (total > 0) _change(total, before),
      const SizedBox(height: 12),
      if (entries.isNotEmpty)
        Card(
          child: Column(children: [
            for (var i = 0; i < entries.length; i++)
              ListTile(
                leading: _EmojiBubble(_icon(entries[i].key), tint: _tintFor(entries[i].key)),
                title: Text(entries[i].key,
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: entries[i].value / total),
                      duration: const Duration(milliseconds: 600),
                      curve: Curves.easeOutCubic,
                      builder: (context, v, _) => LinearProgressIndicator(
                        value: v,
                        minHeight: 6,
                        color: _ceriaChartColors[i % _ceriaChartColors.length],
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    _change(entries[i].value, previous[entries[i].key] ?? 0),
                  ],
                ),
                trailing: Text(_money(entries[i].value),
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
          ]),
        ),
    ];
  }

  Widget _donut(List<MapEntry<String, int>> entries, int total) {
    const box = 200.0;
    return SizedBox(
      width: box,
      height: box,
      child: TweenAnimationBuilder<double>(
        key: ValueKey('$_mode-$_group-$_month'),
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (context, t, _) => Stack(children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _DonutPainter([for (final e in entries) e.value],
                  _ceriaChartColors, AppTheme.line, t),
            ),
          ),
          Positioned.fill(
            child: Center(
              child: SizedBox(
                width: 110,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(total == 0 ? 'Belum ada data' : 'Total',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: AppTheme.muted)),
                  if (total > 0)
                    FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(_money(total),
                            style: AppTheme.display(15))),
                ]),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  List<Widget> _net(List<FinanceTransaction> list) {
    final (income, expense) = _monthTotals(list, DateTime.now());
    final net = income - expense;
    final worried = expense > income;
    final now = DateTime.now();
    final rows = [
      for (var i = 5; i >= 0; i--)
        (
          DateTime(now.year, now.month - i),
          _monthTotals(list, DateTime(now.year, now.month - i))
        )
    ];
    final top = rows.fold<int>(
        1, (a, r) => math.max(a, math.max(r.$2.$1, r.$2.$2)));
    final spent = expenseByCategory(list, now).entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    Widget bar(int value, Color color) => Container(
          width: 11,
          height: 110 * value / top,
          decoration: BoxDecoration(
              color: color, borderRadius: BorderRadius.circular(5)),
        );
    return [
      _HomeCard(children: [
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(worried ? 'Kurang bulan ini' : 'Tersisa bulan ini',
                  style: TextStyle(fontSize: 12, color: AppTheme.muted)),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(_money(net.abs()),
                    style: AppTheme.display(24,
                        color: worried ? AppTheme.expense : AppTheme.income)),
              ),
              Text(
                  worried
                      ? 'Pipo cemas, rem dulu belanjanya.'
                      : 'Pipo senang, lumbungmu aman.',
                  style: TextStyle(fontSize: 12, color: AppTheme.muted)),
            ]),
          ),
          _Pipo(size: 84, worried: worried),
        ]),
      ]),
      _HomeCard(children: [
        Text('Masuk dan keluar', style: AppTheme.display(14)),
        Text('Hijau masuk, merah keluar',
            style: TextStyle(fontSize: 11, color: AppTheme.muted)),
        const SizedBox(height: 10),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          for (final (month, (i, e)) in rows)
            Expanded(
              child: Semantics(
                label: '${DateFormat('MMMM', 'id_ID').format(month)}: '
                    'masuk ${_money(i)}, keluar ${_money(e)}',
                child: Column(children: [
                  SizedBox(
                    height: 110,
                    child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          bar(i, AppTheme.income),
                          const SizedBox(width: 3),
                          bar(e, AppTheme.expense),
                        ]),
                  ),
                  const SizedBox(height: 4),
                  Text(DateFormat('MMM', 'id_ID').format(month),
                      style: const TextStyle(fontSize: 11)),
                ]),
              ),
            ),
        ]),
      ]),
      if (spent.isNotEmpty)
        Card(
          child: Column(children: [
            const ListTile(title: Text('Paling banyak keluar')),
            for (final entry in spent.take(3))
              ListTile(
                leading: _EmojiBubble(_emojiFor(entry.key), tint: _tintFor(entry.key)),
                title: Text(entry.key,
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: Text(_money(entry.value),
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
          ]),
        ),
    ];
  }
}

/// Nominal ringkas, misalnya "25rb" atau "1,5jt".
String _shortMoney(int value) {
  if (AppPreferences.hideBalance.value) return '•••';
  final size = value.abs();
  String short(double n) => (n >= 10 ? n.round().toString() : n.toStringAsFixed(1))
      .replaceAll('.0', '')
      .replaceAll('.', ',');
  final sign = value < 0 ? '-' : '';
  if (size >= 1000000000) return '$sign${short(size / 1000000000)}M';
  if (size >= 1000000) return '$sign${short(size / 1000000)}jt';
  if (size >= 1000) return '$sign${short(size / 1000)}rb';
  return '$sign$size';
}

/// Kisi menu berikon di halaman Lainnya.
class _CeriaTiles extends StatelessWidget {
  const _CeriaTiles({required this.database, required this.onOpen});
  final AppDatabase database;
  final ValueChanged<int> onOpen;

  void _push(BuildContext context, Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    void plan(int menu) => _push(
          context,
          Scaffold(
            appBar: AppBar(title: const Text('Rencana')),
            body: _PlanningPage(database: database, initial: menu),
          ),
        );
    final planning = <(String, String, VoidCallback)>[
      ('🐷', 'Target', () => plan(3)),
      ('🧾', 'Tagihan', () => plan(0)),
      ('🎯', 'Anggaran', () => plan(2)),
      ('🤝', 'Utang', () => plan(1)),
      ('🔁', 'Berulang', () => plan(4)),
    ];
    final tools = <(String, String, VoidCallback)>[
      ('🏷️', 'Kategori',
          () => _push(context, _CategoriesPage(database: database))),
      ('📅', 'Kalender', () => onOpen(3)),
      ('📊', 'PDF/Excel', () => _openReports(context, database)),
      ('🔍', 'Cari', () => onOpen(1)),
      ('🔮', 'Prediksi',
          () => _push(context, _AnalysisPage(database: database))),
    ];
    Widget group(String title, List<(String, String, VoidCallback)> items,
            int delay) =>
        _FadeIn(
          delay: delay,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 14, 8, 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(
                  padding: const EdgeInsets.only(left: 10, bottom: 4),
                  child: Text(title, style: AppTheme.display(14)),
                ),
                LayoutBuilder(
                  builder: (context, box) => Wrap(children: [
                    for (final (emoji, label, onTap) in items)
                      SizedBox(
                        width: box.maxWidth / 4,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: onTap,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Column(children: [
                              _EmojiBubble(emoji, size: 40, tint: _tintFor(label)),
                              const SizedBox(height: 4),
                              FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(label,
                                      style: const TextStyle(fontSize: 12))),
                            ]),
                          ),
                        ),
                      ),
                  ]),
                ),
              ]),
            ),
          ),
        );
    return Column(children: [
      group('Rencana keuangan', planning, 0),
      group('Alat bantu', tools, 80),
      _FadeIn(
        delay: 160,
        child: Card(
          child: ListTile(
            leading: const _EmojiBubble('⚙️'),
            title: const Text('Tampilan, keamanan & data'),
            subtitle: const Text('Tema warna, PIN, cadangan'),
            trailing: Icon(Icons.chevron_right_rounded, color: AppTheme.muted),
            onTap: () => _push(
              context,
              Scaffold(
                appBar: AppBar(title: const Text('Pengaturan')),
                body: _SettingsPage(database: database),
              ),
            ),
          ),
        ),
      ),
    ]);
  }
}

/// Kalender Ceria: selisih masuk dan keluar tiap hari.
class _CeriaMonth extends StatelessWidget {
  const _CeriaMonth({required this.database, required this.month});
  final AppDatabase database;
  final DateTime month;

  @override
  Widget build(BuildContext context) => _ActiveTransactions(
        database: database,
        builder: (context, list) {
          final count = DateTime(month.year, month.month + 1, 0).day;
          final net = List<int>.filled(count + 1, 0);
          final used = List<bool>.filled(count + 1, false);
          for (final tx in list) {
            final at = tx.occurredAt;
            if (tx.type == 'transfer' ||
                at.year != month.year ||
                at.month != month.month) {
              continue;
            }
            net[at.day] += tx.type == 'income' ? tx.amount : -tx.amount;
            used[at.day] = true;
          }
          final primary = Theme.of(context).colorScheme.primary;
          final now = DateTime.now();
          final blanks = DateTime(month.year, month.month).weekday - 1;
          Widget cell(int day) {
            final today = now.year == month.year &&
                now.month == month.month &&
                now.day == day;
            final color = net[day] < 0 ? AppTheme.expense : AppTheme.income;
            return DecoratedBox(
              decoration: BoxDecoration(
                color: today ? primary.withValues(alpha: 0.14) : null,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('$day',
                        textScaler: TextScaler.noScaling,
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight:
                                today ? FontWeight.w800 : FontWeight.w500)),
                    SizedBox(
                      height: 14,
                      child: !used[day]
                          ? null
                          : FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(_shortMoney(net[day]),
                                  style:
                                      TextStyle(fontSize: 10, color: color)),
                            ),
                    ),
                  ]),
            );
          }

          return Card(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(children: [
                Row(children: [
                  for (final d in const [
                    'Sn', 'Sl', 'Rb', 'Km', 'Jm', 'Sb', 'Mg'
                  ])
                    Expanded(
                        child: Center(
                            child: Text(d,
                                style: TextStyle(
                                    fontSize: 11, color: AppTheme.muted)))),
                ]),
                const SizedBox(height: 6),
                GridView.count(
                  crossAxisCount: 7,
                  childAspectRatio: 0.85,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  children: [
                    for (var i = 0; i < blanks; i++) const SizedBox(),
                    for (var day = 1; day <= count; day++) cell(day),
                  ],
                ),
              ]),
            ),
          );
        },
      );
}

/// Garis saldo rekening di akhir tiap bulan, enam bulan terakhir.
class _WalletTrend extends StatelessWidget {
  const _WalletTrend({required this.database});
  final AppDatabase database;

  @override
  Widget build(BuildContext context) => StreamBuilder<int>(
        stream: database.watchTotalBalance(),
        builder: (context, total) => StreamBuilder<List<(DateTime, int)>>(
          stream: database.watchBalanceChanges(),
          builder: (context, changes) {
            final rows = balanceHistory(total.data ?? 0,
                changes.data ?? const [], DateTime.now());
            final diff = rows.last.$2 - rows.first.$2;
            return _FoldCard(
              title: 'Perkembangan saldo',
              subtitle: diff == 0
                  ? 'Tetap dalam 6 bulan'
                  : '${diff > 0 ? 'Naik' : 'Turun'} '
                      '${_money(diff.abs())} dalam 6 bulan',
              subtitleColor: diff < 0 ? AppTheme.expense : AppTheme.muted,
              initiallyOpen: true,
              children: [
              const SizedBox(height: 12),
              ExcludeSemantics(
                child: SizedBox(
                  height: 90,
                  child: CustomPaint(
                    painter: _LinePainter([for (final r in rows) r.$2],
                        Theme.of(context).colorScheme.primary),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Row(children: [
                for (final (month, value) in rows)
                  Expanded(
                    child: Column(children: [
                      Text(DateFormat('MMM', 'id_ID').format(month),
                          style: const TextStyle(fontSize: 11)),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(_shortMoney(value),
                            style: TextStyle(
                                fontSize: 10, color: AppTheme.muted)),
                      ),
                    ]),
                  ),
              ]),
            ]);
          },
        ),
      );
}

/// Garis dengan titik di tengah tiap kolom bulan.
class _LinePainter extends CustomPainter {
  const _LinePainter(this.values, this.color);
  final List<int> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final low = values.reduce(math.min);
    final high = values.reduce(math.max);
    final step = size.width / values.length;
    final points = [
      for (var i = 0; i < values.length; i++)
        Offset(
            step * (i + 0.5),
            high == low
                ? size.height / 2
                : 6 + (size.height - 12) * (high - values[i]) / (high - low)),
    ];
    final line = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      line.lineTo(p.dx, p.dy);
    }
    final area = Path.from(line)
      ..lineTo(points.last.dx, size.height)
      ..lineTo(points.first.dx, size.height)
      ..close();
    canvas.drawPath(area, Paint()..color = color.withValues(alpha: 0.12));
    canvas.drawPath(
        line,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round);
    for (final p in points) {
      canvas.drawCircle(p, 4, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      !listEquals(old.values, values) || old.color != color;
}

/// Porsi saldo per jenis rekening.
class _WalletShare extends StatelessWidget {
  const _WalletShare({required this.items});
  final List<(Account, int)> items;

  @override
  Widget build(BuildContext context) {
    final totals = <String, int>{};
    for (final (account, balance) in items) {
      if (balance > 0) {
        totals[account.type] = (totals[account.type] ?? 0) + balance;
      }
    }
    final entries = totals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final total = entries.fold<int>(0, (sum, e) => sum + e.value);
    if (total == 0) return const SizedBox.shrink();
    return _FoldCard(title: 'Porsi per jenis rekening', children: [
      const SizedBox(height: 12),
      Row(children: [
        ExcludeSemantics(
          child: CustomPaint(
            size: const Size(104, 104),
            painter: _DonutPainter([for (final e in entries) e.value],
                _ceriaChartColors, AppTheme.line),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(children: [
            for (var i = 0; i < entries.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(children: [
                  CircleAvatar(
                      radius: 5,
                      backgroundColor:
                          _ceriaChartColors[i % _ceriaChartColors.length]),
                  const SizedBox(width: 8),
                  Expanded(
                      child: Text(entries[i].key,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12))),
                  Text('${(entries[i].value * 100 / total).round()}%',
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w700)),
                ]),
              ),
          ]),
        ),
      ]),
    ]);
  }
}

/// Pilihan ringkas satu baris, dengan penanda yang bergeser halus.
class _Segments extends StatelessWidget {
  const _Segments(
      {required this.value,
      required this.options,
      required this.onChanged,
      this.small = false});
  final String value;
  final List<(String, String)> options;
  final ValueChanged<String> onChanged;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(children: [
        for (final (key, label) in options)
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onChanged(key),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOut,
                padding: EdgeInsets.symmetric(vertical: small ? 6 : 9),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: value == key ? primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(label,
                      style: TextStyle(
                          fontSize: small ? 12 : 13,
                          fontWeight: FontWeight.w700,
                          color: value == key ? Colors.white : primary)),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

/// Keadaan kosong: ikon, penjelasan singkat, dan satu tombol aksi.
class _EmptyState extends StatelessWidget {
  const _EmptyState(
      {required this.icon,
      required this.text,
      required this.action,
      required this.onAction});
  final IconData icon;
  final String text;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) => _FadeIn(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(children: [
            _EmojiBubbleIcon(icon),
            const SizedBox(height: 10),
            Text(text,
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.muted)),
            const SizedBox(height: 8),
            FilledButton.tonal(onPressed: onAction, child: Text(action)),
          ]),
        ),
      );
}

class _EmojiBubbleIcon extends StatelessWidget {
  const _EmojiBubbleIcon(this.icon);
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
          color: primary.withValues(alpha: 0.1), shape: BoxShape.circle),
      child: Icon(icon, color: primary, size: 28),
    );
  }
}

/// Kartu yang bisa dilipat: judul tetap tampil, isi membuka dengan halus.
class _FoldCard extends StatefulWidget {
  const _FoldCard(
      {required this.title,
      required this.children,
      this.subtitle,
      this.subtitleColor,
      this.initiallyOpen = false});
  final String title;
  final String? subtitle;
  final Color? subtitleColor;
  final bool initiallyOpen;
  final List<Widget> children;

  @override
  State<_FoldCard> createState() => _FoldCardState();
}

class _FoldCardState extends State<_FoldCard> {
  late bool _open = widget.initiallyOpen;

  @override
  Widget build(BuildContext context) => _HomeCard(children: [
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => setState(() => _open = !_open),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(widget.title, style: AppTheme.display(14)),
                if (widget.subtitle != null)
                  Text(widget.subtitle!,
                      style: TextStyle(
                          fontSize: 12,
                          color: widget.subtitleColor ?? AppTheme.muted)),
              ]),
            ),
            AnimatedRotation(
              turns: _open ? 0.5 : 0,
              duration: const Duration(milliseconds: 200),
              child: Icon(Icons.expand_more_rounded, color: AppTheme.muted),
            ),
          ]),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: _open
              ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: widget.children)
              : const SizedBox(width: double.infinity),
        ),
      ]);
}
