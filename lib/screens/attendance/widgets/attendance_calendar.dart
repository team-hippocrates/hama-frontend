import 'package:flutter/material.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_text_styles.dart';

class AttendanceCalendar extends StatefulWidget {
  const AttendanceCalendar({
    super.key,
    required this.today,
    required this.attendedDates,
  });

  final DateTime today; // 오늘 날짜
  final Set<DateTime> attendedDates; // 출석한 날짜들

  @override
  State<AttendanceCalendar> createState() => _AttendanceCalendarState();
}

class _AttendanceCalendarState extends State<AttendanceCalendar> {
  late DateTime _month = DateTime(widget.today.year, widget.today.month);

  static const _weekdays = ['일', '월', '화', '수', '목', '금', '토'];

  void _changeMonth(int offset) {
    setState(() => _month = DateTime(_month.year, _month.month + offset));
  }

  @override
  Widget build(BuildContext context) {
    final daysInMonth = DateUtils.getDaysInMonth(_month.year, _month.month);
    final emptyCells = DateTime(_month.year, _month.month, 1).weekday % 7;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          // 이전 달 / 2026년 11월 / 다음 달
          Row(
            children: [
              _MonthButton(
                icon: Icons.chevron_left,
                onTap: () => _changeMonth(-1),
              ),
              Expanded(
                child: Text(
                  '${_month.year}년 ${_month.month}월',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.calendarDay.copyWith(
                    fontSize: 20,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              _MonthButton(
                icon: Icons.chevron_right,
                onTap: () => _changeMonth(1),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // 요일
          Row(
            children: _weekdays.map((day) {
              return Expanded(
                child: Text(
                  day,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 6),
          // 날짜 칸
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            itemCount: emptyCells + daysInMonth,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisExtent: 38,
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
            ),
            itemBuilder: (context, index) {
              if (index < emptyCells) return const SizedBox();
              final date = DateTime(
                _month.year,
                _month.month,
                index - emptyCells + 1,
              );
              return _DayCell(
                day: date.day,
                isToday: date == widget.today,
                attended: widget.attendedDates.contains(date),
                isFuture: date.isAfter(widget.today),
              );
            },
          ),
          const SizedBox(height: 13),
          // 범례
          Row(
            children: [
              _Legend(
                label: '출석',
                decoration: BoxDecoration(
                  color: AppColors.blue,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              const SizedBox(width: 15),
              _Legend(
                label: '오늘',
                decoration: BoxDecoration(
                  color: AppColors.yellow,
                  border: Border.all(color: AppColors.todayBorder, width: 2),
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// 이전·다음 달 버튼
class _MonthButton extends StatelessWidget {
  const _MonthButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, size: 20, color: AppColors.textPrimary),
      ),
    );
  }
}

// 날짜 한 칸
class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.isToday,
    required this.attended,
    required this.isFuture,
  });

  final int day;
  final bool isToday;
  final bool attended;
  final bool isFuture;

  @override
  Widget build(BuildContext context) {
    Color? background;
    BoxBorder? border;
    Color textColor = AppColors.textCalendar;

    if (isToday) {
      background = AppColors.yellow;
      border = Border.all(color: AppColors.todayBorder, width: 2);
      textColor = AppColors.textPrimary;
    } else if (attended) {
      background = AppColors.blue;
      textColor = AppColors.textOnButton;
    } else if (isFuture) {
      textColor = AppColors.textFuture;
    }

    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        border: border,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        '$day',
        style: AppTextStyles.calendarDay.copyWith(color: textColor),
      ),
    );
  }
}

// 범례 (네모 + 글자)
class _Legend extends StatelessWidget {
  const _Legend({required this.label, required this.decoration});

  final String label;
  final BoxDecoration decoration;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 6,
      children: [
        Container(width: 12, height: 12, decoration: decoration),
        Text(
          label,
          style: AppTextStyles.calendarDay.copyWith(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
