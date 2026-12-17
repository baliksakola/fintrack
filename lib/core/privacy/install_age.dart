import 'dart:io';

import 'package:flutter/foundation.dart';

/// Perkiraan waktu aplikasi terakhir dipasang, dari berkas aplikasi itu
/// sendiri. Hanya dipakai di iPhone; di platform lain mengembalikan null.
Future<DateTime?> installedAt() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return null;
  try {
    return (await File(Platform.resolvedExecutable).stat()).modified;
  } catch (e) {
    debugPrint('Waktu pemasangan tidak dapat dibaca: $e');
    return null;
  }
}
