import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Preferensi kecil di perangkat: saldo tersembunyi dan waktu backup terakhir.
abstract final class AppPreferences {
  static const _storage = FlutterSecureStorage();
  static const _hideKey = 'hide_balance';
  static const _backupKey = 'last_backup_at';
  static const backupInterval = Duration(days: 7);

  static const _decimalKey = 'show_decimals';
  static const _themeKey = 'theme_color';

  static final hideBalance = ValueNotifier<bool>(false);

  /// Tampilkan angka desimal (",00") pada nominal rupiah.
  static final showDecimals = ValueNotifier<bool>(false);

  /// Indeks warna tema; lihat AppTheme.palette.
  static final themeColor = ValueNotifier<int>(0);

  static const _hiddenKey = 'hidden_categories';

  /// Kategori bawaan yang disembunyikan pengguna, berbentuk "jenis|nama".
  static final hiddenCategories = ValueNotifier<Set<String>>(<String>{});

  static const _modeKey = 'theme_mode';

  /// 0 mengikuti HP, 1 terang, 2 gelap.
  static final themeMode = ValueNotifier<int>(0);

  /// true jika belum pernah backup atau sudah lebih dari [backupInterval].
  static final backupDue = ValueNotifier<bool>(false);

  static Future<void> load() async {
    try {
      hideBalance.value = await _storage.read(key: _hideKey) == 'true';
      showDecimals.value = await _storage.read(key: _decimalKey) == 'true';
      themeColor.value =
          int.tryParse(await _storage.read(key: _themeKey) ?? '') ?? 0;
      themeMode.value =
          (int.tryParse(await _storage.read(key: _modeKey) ?? '') ?? 0)
              .clamp(0, 2);
      hiddenCategories.value = {
        for (final line
            in (await _storage.read(key: _hiddenKey) ?? '').split('\n'))
          if (line.contains('|')) line
      };
      final last = DateTime.tryParse(await _storage.read(key: _backupKey) ?? '');
      backupDue.value =
          last == null || DateTime.now().difference(last) >= backupInterval;
    } catch (e) {
      debugPrint('Preferensi tidak dapat dibaca: $e');
    }
  }

  static Future<void> setCategoryHidden(
      String type, String name, bool hidden) async {
    final next = {...hiddenCategories.value};
    hidden ? next.add('$type|$name') : next.remove('$type|$name');
    hiddenCategories.value = next;
    try {
      await _storage.write(key: _hiddenKey, value: next.join('\n'));
    } catch (e) {
      debugPrint('Preferensi tidak dapat disimpan: $e');
    }
  }

  static Future<void> restoreCategories() async {
    hiddenCategories.value = <String>{};
    try {
      await _storage.write(key: _hiddenKey, value: '');
    } catch (e) {
      debugPrint('Preferensi tidak dapat disimpan: $e');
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

  static Future<void> setShowDecimals(bool value) async {
    showDecimals.value = value;
    try {
      await _storage.write(key: _decimalKey, value: '$value');
    } catch (e) {
      debugPrint('Preferensi tidak dapat disimpan: $e');
    }
  }

  static Future<void> setThemeColor(int index) async {
    themeColor.value = index;
    try {
      await _storage.write(key: _themeKey, value: '$index');
    } catch (e) {
      debugPrint('Preferensi tidak dapat disimpan: $e');
    }
  }

  static Future<void> setThemeMode(int value) async {
    themeMode.value = value;
    try {
      await _storage.write(key: _modeKey, value: '$value');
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
