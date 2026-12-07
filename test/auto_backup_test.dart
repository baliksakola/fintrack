import 'package:fintrack/core/backup/auto_backup.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('only the oldest automatic backups are deleted', () {
    final names = [
      for (var day = 1; day <= 7; day++) autoBackupName(DateTime(2026, 12, day)),
      'foto.jpg',
      'fintrack-manual.ftbackup',
    ];

    expect(backupsToDelete(names), [
      autoBackupName(DateTime(2026, 12, 2)),
      autoBackupName(DateTime(2026, 12, 1)),
    ]);
  });
}
