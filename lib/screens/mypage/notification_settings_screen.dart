import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../models/notification_settings.dart';
import '../../services/notification_settings_service.dart';
import '../../services/review_reminder_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/hama_toggle.dart';
import '../../widgets/sub_page_header.dart';

// 알림 설정 (피그마 "마이페이지 - 알림 설정")
// 바꾸는 즉시 서버에 저장돼요
class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key, this.initialSettings});

  // 미리보기·테스트용: 넣으면 저장된 값을 불러오지 않고 이 값을 보여줘요
  final NotificationSettings? initialSettings;

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  NotificationSettings? _settings; // 불러오기 전엔 null

  @override
  void initState() {
    super.initState();
    _settings = widget.initialSettings;
    if (_settings == null) _load();
  }

  Future<void> _load() async {
    try {
      final settings = await NotificationSettingsService.load();
      if (mounted) setState(() => _settings = settings);
    } catch (e) {
      _showError(e);
    }
  }

  // 저장은 차례대로 (빨리 여러 번 눌러도 마지막 값이 남게)
  Future<void> _saving = Future.value();

  void _update(NotificationSettings settings) {
    final before = _settings;
    setState(() => _settings = settings);
    _saving = _saving.then((_) async {
      try {
        final saved = await NotificationSettingsService.save(settings);
        // 기기 복습 알림 예약도 새 설정에 맞춰요 (앱에서만)
        ReviewReminderService.sync(settings: saved).ignore();
      } catch (e) {
        // 저장에 실패하면 되돌려요
        if (mounted && identical(_settings, settings)) {
          setState(() => _settings = before);
        }
        _showError(e);
      }
    });
  }

  void _showError(Object e) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(e.toString())));
  }

  Future<void> _pickQuizTime() async {
    final settings = _settings;
    if (settings == null) return;
    final picked = await showTimePicker(
      context: context,
      initialTime: settings.dailyQuizTime,
      helpText: '오늘의 퀴즈 알림 시간',
      cancelText: '취소',
      confirmText: '확인',
    );
    if (picked != null && mounted) {
      _update(_settings!.copyWith(dailyQuizTime: picked));
    }
  }

  @override
  Widget build(BuildContext context) {
    // 피그마 기준 제목 줄은 위에서 65
    final top = math.max(65.0, MediaQuery.paddingOf(context).top + 12);
    final s = _settings;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: ListView(
        padding: EdgeInsets.fromLTRB(20, top, 20, 32),
        children: [
          const SubPageHeader(title: '알림 설정'),
          const SizedBox(height: 21),
          if (s == null)
            const Padding(
              padding: EdgeInsets.only(top: 80),
              child: Center(child: CircularProgressIndicator()),
            )
          else
            ..._sections(s),
        ],
      ),
    );
  }

  List<Widget> _sections(NotificationSettings s) {
    // 푸시 알림을 끄면 아래 알림은 흐리게 보이고 못 눌러요
    final enabled = s.push;

    Widget dimmed(Widget child) => AnimatedOpacity(
      duration: const Duration(milliseconds: 180),
      opacity: enabled ? 1 : 0.4,
      child: IgnorePointer(ignoring: !enabled, child: child),
    );

    return [
      // 푸시 알림 받기 (노란 카드)
      _Group(
        color: AppColors.yellow,
        bordered: false,
        rows: [
          _Row(
            title: '푸시 알림 받기',
            subtitle: '꺼두면 모든 알림이 오지 않아요',
            value: s.push,
            onChanged: (v) => _update(s.copyWith(push: v)),
          ),
        ],
      ),
      const SizedBox(height: 10),
      dimmed(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            const _Label('학습 알림'),
            _Group(
              rows: [
                _Row(
                  title: '오늘의 퀴즈',
                  below: _TimeChip(
                    text:
                        '매일 ${NotificationSettings.formatTime(s.dailyQuizTime)}',
                    onTap: _pickQuizTime,
                  ),
                  value: s.dailyQuiz,
                  onChanged: (v) => _update(s.copyWith(dailyQuiz: v)),
                ),
                _Row(
                  title: '복습 알림',
                  subtitle: '복습할 문제가 생기면 알려드려요',
                  value: s.review,
                  onChanged: (v) => _update(s.copyWith(review: v)),
                ),
                _Row(
                  title: '출석 체크 알림',
                  subtitle: '자정 전까지 출석하지 않았을 때',
                  value: s.attendance,
                  onChanged: (v) => _update(s.copyWith(attendance: v)),
                ),
              ],
            ),
            const _Label('혜택 · 소식'),
            _Group(
              rows: [
                _Row(
                  title: '코인 · 보상 소식',
                  subtitle: '연속 출석 보상, 코인 지급 안내',
                  value: s.reward,
                  onChanged: (v) => _update(s.copyWith(reward: v)),
                ),
                _Row(
                  title: '이벤트 · 새 아이템',
                  subtitle: '새 스티커와 꾸미기 아이템 소식',
                  value: s.event,
                  onChanged: (v) => _update(s.copyWith(event: v)),
                ),
              ],
            ),
            const _Label('방해 금지'),
            _Group(
              rows: [
                _Row(
                  title: '방해 금지 시간',
                  subtitle: '밤 10:00 ~ 오전 8:00에는 알림을 보내지 않아요',
                  value: s.doNotDisturb,
                  onChanged: (v) => _update(s.copyWith(doNotDisturb: v)),
                ),
              ],
            ),
          ],
        ),
      ),
    ];
  }
}

// 묶음 제목 ("학습 알림") — 위 8, 양옆 4
class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
      child: Text(
        text,
        style: AppTextStyles.noto(
          13,
          FontWeight.w700,
          color: AppColors.textSecondary,
          lineHeight: 18,
        ),
      ),
    );
  }
}

// 둥근 카드 묶음 (위아래 4, 줄 사이 구분선)
class _Group extends StatelessWidget {
  const _Group({
    required this.rows,
    this.color = AppColors.surface,
    this.bordered = true,
  });

  final List<Widget> rows;
  final Color color;
  final bool bordered;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: color,
        border: bordered ? Border.all(color: AppColors.border) : null,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0)
              // 피그마: 구분선은 왼쪽 끝부터 318 길이 (오른쪽만 비어 있어요)
              const Align(
                alignment: Alignment.centerLeft,
                child: SizedBox(
                  width: 318,
                  child: Divider(
                    height: 1,
                    thickness: 1,
                    color: AppColors.border,
                  ),
                ),
              ),
            rows[i],
          ],
        ],
      ),
    );
  }
}

// 한 줄: 제목 + 설명(또는 시간 칩) + 토글 (양옆 16, 위아래 14)
class _Row extends StatelessWidget {
  const _Row({
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.below,
  });

  final String title;
  final String? subtitle;
  final Widget? below; // 설명 대신 들어가는 것 (오늘의 퀴즈 시간)
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        spacing: 12,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 3,
              children: [
                Text(
                  title,
                  style: AppTextStyles.noto(
                    15,
                    FontWeight.w700,
                    lineHeight: 21,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: AppTextStyles.noto(
                      12,
                      FontWeight.w500,
                      color: AppColors.textSecondary,
                      lineHeight: 17,
                    ),
                  ),
                ?below,
              ],
            ),
          ),
          HamaToggle(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

// "매일 오후 8:00 >" 하늘색 칩 — 누르면 시간 고르기
class _TimeChip extends StatelessWidget {
  const _TimeChip({required this.text, required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 3, 6, 3),
        decoration: BoxDecoration(
          color: AppColors.blueLight,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 2,
          children: [
            Text(
              text,
              style: AppTextStyles.noto(
                12,
                FontWeight.w700,
                color: AppColors.blueDeep,
                lineHeight: 16,
              ),
            ),
            SvgPicture.asset(
              'assets/icons/ic_chevron_time.svg',
              width: 12,
              height: 12,
            ),
          ],
        ),
      ),
    );
  }
}
