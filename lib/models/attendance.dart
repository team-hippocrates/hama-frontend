// 출석 현황 (GET /api/v1/attendance/me)
class Attendance {
  const Attendance({
    required this.attendedToday,
    required this.totalDays,
    required this.streakDays,
    required this.dates,
  });

  final bool attendedToday; // 오늘 출석했는지 (오늘 첫 정답을 맞히면 출석)
  final int totalDays; // 누적 출석 일수
  final int streakDays; // 연속 출석 일수
  final Set<DateTime> dates; // 출석한 날짜들 (시간 없이 날짜만)

  factory Attendance.fromJson(Map<String, dynamic> json) {
    final rawDates = json['attendance_dates'] as List? ?? const [];
    return Attendance(
      attendedToday: json['attended_today'] as bool? ?? false,
      totalDays: json['total_attendance_days'] as int? ?? 0,
      streakDays: json['consecutive_attendance_days'] as int? ?? 0,
      dates: {
        for (final raw in rawDates)
          if (DateTime.tryParse('$raw') case final d?)
            DateTime(d.year, d.month, d.day),
      },
    );
  }

  // 다음 연속 출석 보너스 안내 ("내일 출석하면 7일 보너스" + "+5 코인")
  // TODO(백엔드): 연속 출석 보너스(7일 +5, 30일 +10)는 피그마 문구예요. 서버는 아직 연속 보너스를 안 줘요
  ({String prefix, String highlight, String short}) get nextBonus {
    const milestones = [(days: 7, coin: 5), (days: 30, coin: 10)];
    for (final m in milestones) {
      if (streakDays >= m.days) continue;
      final left = m.days - streakDays; // 더 출석해야 하는 날 수
      final when = attendedToday ? '내일' : '오늘';
      return (
        prefix: left == 1
            ? '$when 출석하면 ${m.days}일 보너스 '
            : '$left일 더 출석하면 ${m.days}일 보너스 ',
        highlight: '+${m.coin} 코인',
        short: left == 1
            ? '$when ${m.days}일 달성 시 +${m.coin}'
            : '$left일 뒤 ${m.days}일 달성 시 +${m.coin}',
      );
    }
    return (prefix: '30일 넘게 출석 중이에요! ', highlight: '', short: '30일 넘게 출석 중!');
  }
}
