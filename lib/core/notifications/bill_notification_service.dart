import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../database/app_database.dart';
import '../finance/bill_summary.dart';

class BillNotificationService {
  BillNotificationService._();

  static final BillNotificationService instance = BillNotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  // ID tagihan hasil hash tidak pernah 0, jadi 0 aman untuk pengingat harian.
  static const _dailyId = 0;
  static const _shortfallId = -1;
  static const _dailyKey = 'daily_reminder_minutes';
  static const _storage = FlutterSecureStorage();

  /// Jam pengingat harian dalam menit sejak tengah malam; null jika mati.
  Future<int?> dailyReminderMinutes() async =>
      int.tryParse(await _storage.read(key: _dailyKey) ?? '');

  Future<void> setDailyReminder(int? minutes) async {
    await initialize();
    await _plugin.cancel(_dailyId);
    if (minutes == null) {
      await _storage.delete(key: _dailyKey);
      return;
    }
    await _plugin.zonedSchedule(
      _dailyId,
      'Sudah catat pengeluaran hari ini?',
      'Buka FinTrack dan catat sebelum lupa.',
      nextDailyTime(tz.TZDateTime.now(tz.local), minutes),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'fintrack_daily_reminder',
          'Pengingat harian',
          channelDescription: 'Pengingat untuk mencatat transaksi.',
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
    await _storage.write(key: _dailyKey, value: '$minutes');
  }

  Future<void> initialize() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));

    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      // Izin iOS diminta saat pengguna menyalakan pengingat, bukan saat dibuka.
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );
    await _plugin.initialize(settings);
    _initialized = true;
  }

  Future<bool> requestPermission() async {
    await initialize();
    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    if (ios != null) {
      return await ios.requestPermissions(alert: true, sound: true) ?? false;
    }
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    return await android?.requestNotificationsPermission() ?? false;
  }

  Future<bool> hasPermission() async {
    await initialize();
    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    if (ios != null) {
      return (await ios.checkPermissions())?.isEnabled ?? false;
    }
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    return await android?.areNotificationsEnabled() ?? false;
  }

  Future<void> syncBills(List<Bill> bills) async {
    await initialize();
    if (!await hasPermission()) return;

    // Pengingat harian dan peringatan uang kurang tidak ikut dibatalkan.
    for (final pending in await _plugin.pendingNotificationRequests()) {
      if (pending.id != _dailyId && pending.id != _shortfallId) {
        await _plugin.cancel(pending.id);
      }
    }
    final now = tz.TZDateTime.now(tz.local);

    for (final bill in bills.where((item) => !item.isPaid)) {
      final due = bill.dueDate;
      final reminder = tz.TZDateTime(
        tz.local, due.year, due.month, due.day - 1, 9,
      );
      final dueMorning = tz.TZDateTime(
        tz.local, due.year, due.month, due.day, 8,
      );

      if (reminder.isAfter(now)) {
        await _schedule(
          id: _notificationId(bill.id, 'before'),
          title: 'Pengingat tagihan FinTrack',
          body: 'Besok jatuh tempo: ${bill.title}. Nominal Rp ${bill.amount}.',
          date: reminder,
          payload: bill.id,
        );
      }
      if (dueMorning.isAfter(now)) {
        await _schedule(
          id: _notificationId(bill.id, 'due'),
          title: 'Tagihan jatuh tempo hari ini',
          body: '${bill.title} sebesar Rp ${bill.amount} perlu dibayar hari ini.',
          date: dueMorning,
          payload: bill.id,
        );
      }
    }
  }

  /// Menjadwalkan satu peringatan pukul 08.00 berikutnya bila saldo tidak
  /// cukup untuk tagihan 7 hari ke depan; dibatalkan bila sudah cukup.
  Future<void> syncShortfall(List<Bill> bills, int balance,
      {bool hideAmount = false}) async {
    await initialize();
    await _plugin.cancel(_shortfallId);
    final at = nextDailyTime(tz.TZDateTime.now(tz.local), 8 * 60);
    final short = billShortfall(bills, balance, at);
    if (short == 0 || !await hasPermission()) return;
    await _plugin.zonedSchedule(
      _shortfallId,
      'Uang kurang untuk tagihan',
      hideAmount
          ? 'Saldo belum cukup untuk tagihan 7 hari ke depan.'
          : 'Kurang Rp $short untuk tagihan 7 hari ke depan.',
      at,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'fintrack_shortfall',
          'Peringatan uang kurang',
          channelDescription: 'Saldo tidak cukup untuk tagihan yang segera jatuh tempo.',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  Future<void> _schedule({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime date,
    required String payload,
  }) async {
    await _plugin.zonedSchedule(
      id,
      title,
      body,
      date,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'fintrack_bill_reminders',
          'Pengingat tagihan',
          channelDescription: 'Pengingat sebelum dan pada tanggal jatuh tempo tagihan.',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: payload,
    );
  }

  int _notificationId(String value, String suffix) {
    var hash = 0;
    for (final unit in '$value:$suffix'.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return hash == 0 ? 1 : hash;
  }
}

tz.TZDateTime nextDailyTime(tz.TZDateTime now, int minutes) {
  tz.TZDateTime at(int day) => tz.TZDateTime(
      now.location, now.year, now.month, day, minutes ~/ 60, minutes % 60);
  final today = at(now.day);
  return today.isAfter(now) ? today : at(now.day + 1);
}
