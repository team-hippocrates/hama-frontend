import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

// 켜기/끄기 스위치 (피그마 "Toggle - on / off", 50x30)
// 켜짐: 파랑 바탕 + 오른쪽 흰 동그라미, 꺼짐: 회색 바탕 + 왼쪽 흰 동그라미
class HamaToggle extends StatelessWidget {
  const HamaToggle({super.key, required this.value, this.onChanged});

  final bool value;
  final ValueChanged<bool>? onChanged; // null 이면 못 눌러요

  static const _duration = Duration(milliseconds: 180);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      toggled: value,
      enabled: onChanged != null,
      child: GestureDetector(
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: AnimatedContainer(
          duration: _duration,
          width: 50,
          height: 30,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: value ? AppColors.blue : AppColors.toggleOff,
            borderRadius: BorderRadius.circular(15),
          ),
          child: AnimatedAlign(
            duration: _duration,
            curve: Curves.easeOut,
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: 24,
              height: 24,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Color(0x26000000), // 15%
                    blurRadius: 3,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
