import 'package:fintrack/core/notifications/bill_notification_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/timezone.dart' as tz;

void main() {
  test('daily reminder picks today or tomorrow', () {
    final now = tz.TZDateTime(tz.UTC, 2026, 12, 31, 20, 0);

    expect(nextDailyTime(now, 21 * 60), tz.TZDateTime(tz.UTC, 2026, 12, 31, 21));
    expect(nextDailyTime(now, 20 * 60), tz.TZDateTime(tz.UTC, 2027, 1, 1, 20));
  });
}
