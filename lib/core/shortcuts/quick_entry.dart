import 'package:flutter/foundation.dart';
import 'package:quick_actions/quick_actions.dart';

/// Pintasan "Catat" saat ikon aplikasi ditekan lama.
abstract final class QuickEntry {
  /// Jenis catatan yang diminta lewat pintasan; dibuka setelah kunci terbuka.
  static final pending = ValueNotifier<String?>(null);

  static Future<void> initialize() async {
    const actions = QuickActions();
    try {
      await actions.initialize((type) => pending.value = type);
      await actions.setShortcutItems(const [
        ShortcutItem(type: 'expense', localizedTitle: 'Catat pengeluaran'),
        ShortcutItem(type: 'income', localizedTitle: 'Catat pemasukan'),
      ]);
    } catch (e) {
      debugPrint('Pintasan aplikasi tidak tersedia: $e');
    }
  }
}
