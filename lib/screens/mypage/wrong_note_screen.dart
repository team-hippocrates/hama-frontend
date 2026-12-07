import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../models/quiz.dart';
import '../../models/wrong_note.dart';
import '../../services/review_service.dart';
import '../../services/user_service.dart';
import '../../services/wrong_note_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/sub_page_header.dart';
import '../quiz/quiz_play_screen.dart';

// 오답 노트 (피그마 "마이페이지 - 오답 노트")
// 틀린 문제를 모아 보고, 복습할 날이 된 문제는 바로 다시 풀 수 있어요
class WrongNoteScreen extends StatefulWidget {
  const WrongNoteScreen({super.key});

  @override
  State<WrongNoteScreen> createState() => _WrongNoteScreenState();
}

// 필터: 전체 / 복습 대기 / 분야 이름
const _all = '전체';
const _due = '복습 대기';

class _WrongNoteScreenState extends State<WrongNoteScreen> {
  String _filter = _all;

  @override
  void initState() {
    super.initState();
    // 들어올 때마다 서버에서 새로 받아요 (방금 틀린 문제도 보이게)
    WrongNoteService.load().catchError((Object e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(e.toString())));
      }
    });
  }

  Future<void> _play(List<DueReview> reviews) async {
    if (reviews.isEmpty) return;
    await playReviews(Navigator.of(context), reviews);
    try {
      await Future.wait([ReviewService.refresh(), UserService.refresh()]);
    } catch (_) {}
  }

  void _openEntry(WrongNoteEntry entry) {
    final review = entry.review;
    if (review != null) {
      _play([review]);
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('복습할 날이 되면 다시 풀 수 있어요')));
  }

  @override
  Widget build(BuildContext context) {
    // 피그마 기준 제목 줄은 위에서 65
    final top = math.max(65.0, MediaQuery.paddingOf(context).top + 12);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: ListenableBuilder(
        listenable: Listenable.merge([
          WrongNoteService.notes,
          ReviewService.due,
        ]),
        builder: (context, _) {
          final notes = WrongNoteService.notes.value;
          final due = ReviewService.due.value ?? const <DueReview>[];
          final entries = notes == null
              ? null
              : WrongNoteEntry.build(notes, due, DateTime.now());

          return ListView(
            padding: EdgeInsets.only(top: top, bottom: 32),
            children: [
              _padded(_header(entries?.length)),
              if (entries == null)
                const Padding(
                  padding: EdgeInsets.only(top: 80),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (entries.isEmpty)
                _empty()
              else
                ..._content(entries),
            ],
          );
        },
      ),
    );
  }

  Widget _padded(Widget child) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: child,
  );

  // 뒤로 가기 + "오답 노트" + 오른쪽 "총 N문제"
  Widget _header(int? count) {
    return Row(
      children: [
        const Expanded(child: SubPageHeader(title: '오답 노트')),
        if (count != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.surface,
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '총 $count문제',
              style: AppTextStyles.noto(
                13,
                FontWeight.w700,
                color: AppColors.textSecondary,
                lineHeight: 18,
              ),
            ),
          ),
      ],
    );
  }

  List<Widget> _content(List<WrongNoteEntry> entries) {
    // 요약 카드는 오답 중 오늘 복습할 문제만 세요 (피그마: "오늘 복습할 문제 2개" = "복습 대기 2")
    final due = [for (final e in entries) ?e.review];
    // 분야별 개수 (많은 순, 같으면 이름순)
    final categories = <String, int>{};
    for (final e in entries) {
      final c = e.note.categoryName;
      if (c != null && c.isNotEmpty) categories[c] = (categories[c] ?? 0) + 1;
    }
    final categoryNames = categories.keys.toList()
      ..sort((a, b) {
        final c = categories[b]! - categories[a]!;
        return c != 0 ? c : a.compareTo(b);
      });
    final dueCount = due.length;

    // 고른 분야가 사라졌으면 전체로
    final filter =
        _filter == _all || _filter == _due || categories.containsKey(_filter)
        ? _filter
        : _all;
    final shown = switch (filter) {
      _all => entries,
      _due => entries.where((e) => e.isDue).toList(),
      _ => entries.where((e) => e.note.categoryName == filter).toList(),
    };

    return [
      if (due.isNotEmpty) ...[
        const SizedBox(height: 21), // 제목 아래(95) ~ 카드 위(116)
        _padded(_summary(due)),
        const SizedBox(height: 16), // 카드 아래(220) ~ 칩 위(236)
      ] else
        const SizedBox(height: 21),
      // 칩은 화면 오른쪽 끝까지 이어져요 (가로로 밀기)
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          spacing: 8,
          children: [
            _chip(_all, '$_all ${entries.length}', filter),
            _chip(_due, '$_due $dueCount', filter),
            for (final c in categoryNames)
              _chip(c, '$c ${categories[c]}', filter),
          ],
        ),
      ),
      const SizedBox(height: 14), // 칩 아래(270) ~ 목록 위(284)
      if (shown.isEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 40),
          child: Text(
            filter == _due ? '오늘 복습할 오답이 없어요' : '해당하는 문제가 없어요',
            textAlign: TextAlign.center,
            style: AppTextStyles.subtitle,
          ),
        )
      else
        _padded(
          Column(
            spacing: 10,
            children: [
              for (final e in shown)
                _WrongCard(entry: e, onTap: () => _openEntry(e)),
            ],
          ),
        ),
    ];
  }

  // 하늘색 요약 카드: "오늘 복습할 문제 N개" + 복습 시작 (오답 중 오늘 복습할 것만)
  Widget _summary(List<DueReview> due) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.blueLight,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        spacing: 12,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text(
                  '복습할 시간이에요',
                  style: AppTextStyles.noto(
                    13,
                    FontWeight.w700,
                    color: AppColors.blueDeep,
                    lineHeight: 18,
                  ),
                ),
                Text(
                  '오늘 복습할 문제 ${due.length}개',
                  style: AppTextStyles.jua(21, lineHeight: 26),
                ),
                Text(
                  '복습 단계에 맞춰 다시 출제돼요',
                  style: AppTextStyles.noto(
                    12,
                    FontWeight.w500,
                    color: AppColors.textSecondary,
                    lineHeight: 16,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => _play(due),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.blue,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                '복습 시작',
                style: AppTextStyles.noto(
                  14,
                  FontWeight.w700,
                  color: AppColors.textOnButton,
                  lineHeight: 19,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 필터 칩 (고르면 검정 바탕 + 흰 글자)
  Widget _chip(String value, String text, String current) {
    final selected = value == current;
    return GestureDetector(
      onTap: () => setState(() => _filter = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppColors.textPrimary : AppColors.surface,
          border: selected ? null : Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          text,
          style: AppTextStyles.noto(
            13,
            selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? Colors.white : AppColors.textSecondary,
            lineHeight: 18,
          ),
        ),
      ),
    );
  }

  // 틀린 문제가 하나도 없을 때 (피그마에 없어서 보관함 빈 화면과 같은 모양)
  Widget _empty() {
    return Padding(
      padding: const EdgeInsets.only(top: 60),
      child: Text(
        '아직 틀린 문제가 없어요\n퀴즈에서 틀린 문제가 여기에 모여요',
        textAlign: TextAlign.center,
        style: AppTextStyles.subtitle,
      ),
    );
  }
}

// 오답 카드 한 장
class _WrongCard extends StatelessWidget {
  const _WrongCard({required this.entry, required this.onTap});

  final WrongNoteEntry entry;
  final VoidCallback onTap;

  static const _myAnswerColor = Color(0xFF8A5048);

  @override
  Widget build(BuildContext context) {
    final note = entry.note;
    final stage = entry.stage;
    final dueLabel = entry.dueLabel(DateTime.now());
    // 지난 복습은 빨강, 오늘은 파랑, 내일·N일 후는 회색 (피그마)
    final labelColor = switch (dueLabel) {
      final l? when l.endsWith('지남') => AppColors.danger,
      '오늘' => AppColors.blueDeep,
      _ => AppColors.textSecondary,
    };
    final showMeta =
        note.categoryName != null || stage != null || dueLabel != null;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0D1F334D), // rgba(31,51,77,0.05)
              blurRadius: 18,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            if (showMeta)
              Row(
                spacing: 6,
                children: [
                  if (note.categoryName != null)
                    _tag(
                      note.categoryName!,
                      AppColors.blueLight,
                      AppColors.blueDeep,
                    ),
                  if (stage != null)
                    _tag(
                      '복습 $stage단계',
                      AppColors.chip,
                      AppColors.textSecondary,
                    ),
                  const Spacer(),
                  if (dueLabel != null)
                    Text(
                      dueLabel,
                      style: AppTextStyles.noto(
                        12,
                        FontWeight.w700,
                        color: labelColor,
                        lineHeight: 16,
                      ),
                    ),
                ],
              ),
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: Text(
                    note.question,
                    style: AppTextStyles.noto(
                      15,
                      FontWeight.w700,
                      lineHeight: 21,
                    ),
                  ),
                ),
                SvgPicture.asset(
                  'assets/icons/ic_chevron_row.svg',
                  width: 16,
                  height: 16,
                ),
              ],
            ),
            Row(
              spacing: 6,
              children: [
                SvgPicture.asset(
                  'assets/icons/ic_wrong.svg',
                  width: 14,
                  height: 14,
                ),
                Text(
                  '내 답',
                  style: AppTextStyles.noto(
                    12,
                    FontWeight.w500,
                    color: AppColors.danger,
                    lineHeight: 16,
                  ),
                ),
                Flexible(
                  child: Text(
                    note.myAnswer,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        AppTextStyles.noto(
                          13,
                          FontWeight.w500,
                          color: _myAnswerColor,
                          lineHeight: 18,
                        ).copyWith(
                          decoration: TextDecoration.lineThrough,
                          decorationColor: _myAnswerColor,
                        ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // "역사", "복습 2단계" 작은 태그
  Widget _tag(String text, Color background, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: AppTextStyles.noto(
          11,
          FontWeight.w700,
          color: color,
          lineHeight: 16,
        ),
      ),
    );
  }
}
