import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Preferensi kecil di perangkat: saldo tersembunyi dan waktu backup terakhir.
abstract final class AppPreferences {
  static const _storage = FlutterSecureStorage();
  static const _hideKey = 'hide_balance';
  static const _backupKey = 'last_backup_at';
  static const backupInterval = Duration(days: 7);

  static final hideBalance = ValueNotifier<bool>(false);

  /// true jika belum pernah backup atau sudah lebih dari [backupInterval].
  static final backupDue = ValueNotifier<bool>(false);

  static Future<void> load() async {
    try {
      hideBalance.value = await _storage.read(key: _hideKey) == 'true';
      final last = DateTime.tryParse(await _storage.read(key: _backupKey) ?? '');
      backupDue.value =
          last == null || DateTime.now().difference(last) >= backupInterval;
    } catch (e) {
      debugPrint('Preferensi tidak dapat dibaca: $e');
    }
  }

  static Future<void> toggleHideBalance() async {
    hideBalance.value = !hideBalance.value;
    try {
      await _storage.write(key: _hideKey, value: '${hideBalance.value}');
    } catch (e) {
      debugPrint('Preferensi tidak dapat disimpan: $e');
    }
  }

  static Future<void> markBackupDone() async {
    backupDue.value = false;
    try {
      await _storage.write(
          key: _backupKey, value: DateTime.now().toIso8601String());
    } catch (e) {
      debugPrint('Waktu backup tidak dapat disimpan: $e');
    }
  }
}
