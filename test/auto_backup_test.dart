import 'package:fintrack/core/backup/auto_backup.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('automatic backup is due once per calendar day', () {
    final last = DateTime(2026, 12, 24, 23, 50);

    expect(autoBackupDue(null, last), isTrue);
    expect(autoBackupDue(last, DateTime(2026, 12, 24, 23, 59)), isFalse);
    expect(autoBackupDue(last, DateTime(2026, 12, 25, 0, 5)), isTrue);
  });

  test('only the oldest automatic backups are deleted', () {
    final names = [
      for (var day = 1; day <= 9; day++) autoBackupName(DateTime(2026, 12, day)),
      'foto.jpg',
      'fintrack-manual.ftbackup',
    ];

    expect(backupsToDelete(names), [
      autoBackupName(DateTime(2026, 12, 2)),
      autoBackupName(DateTime(2026, 12, 1)),
    ]);
  });
}
