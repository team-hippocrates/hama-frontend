import 'package:flutter_test/flutter_test.dart';
import 'package:smart_hama/models/attendance.dart';

void main() {
  test('서버 응답을 읽어요', () {
    final a = Attendance.fromJson({
      'attended_today': true,
      'total_attendance_days': 10,
      'consecutive_attendance_days': 6,
      'attendance_dates': ['2026-12-03', '2026-12-04'],
    });
    expect(a.attendedToday, isTrue);
    expect(a.totalDays, 10);
    expect(a.streakDays, 6);
    expect(a.dates, {DateTime(2026, 12, 3), DateTime(2026, 12, 4)});
  });

  Attendance make(int streak, {bool today = true}) => Attendance(
    attendedToday: today,
    totalDays: streak,
    streakDays: streak,
    dates: const {},
  );

  test('다음 보너스 문구', () {
    expect(make(6).nextBonus.prefix, '내일 출석하면 7일 보너스 ');
    expect(make(6).nextBonus.short, '내일 7일 달성 시 +5');
    expect(make(6, today: false).nextBonus.prefix, '오늘 출석하면 7일 보너스 ');
    expect(make(3).nextBonus.prefix, '4일 더 출석하면 7일 보너스 ');
    expect(make(7).nextBonus.highlight, '+10 코인');
    expect(make(30).nextBonus.highlight, '');
  });
}
