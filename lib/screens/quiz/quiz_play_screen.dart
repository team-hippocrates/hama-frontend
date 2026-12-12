import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../models/quiz.dart';
import '../../models/quiz_options.dart';
import '../../services/api_client.dart';
import '../../services/wrong_note_service.dart';
import '../../services/quiz_service.dart';
import '../../services/review_reminder_service.dart';
import '../../services/statistics_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/fit_on_screen.dart';
import '../../widgets/primary_button.dart';
import 'widgets/exit_block_dialog.dart';
import 'widgets/quiz_result_view.dart';

// 문제를 연달아 풀어요: "다음 문제"를 누르면 같은 유형으로 다음 문제를 받아 이어서 보여줘요
// 퀴즈 탭에서 시작할 때, 앱을 다시 켜서 풀던 문제로 돌아올 때 같이 써요
Future<void> playQuizzes(
  NavigatorState navigator,
  Quiz firstQuiz, {
  required QuizType type,
  required QuizDifficulty difficulty,
  int? categoryId, // 고른 분야 (없으면 다음 문제도 조건 없이)
  String from = '퀴즈 탭', // 어느 화면에서 열었는지 (서버 상태 오류를 알릴 때 같이 남겨요)
  ScaffoldMessengerState? messenger,
}) async {
  var quiz = firstQuiz;
  while (navigator.mounted) {
    var stale = false;
    // 문제 풀이 화면에서 "다음 문제"를 누르면 true 가 돌아와요
    final next = await navigator.push<bool>(
      MaterialPageRoute(
        builder: (_) => QuizPlayScreen(
          quiz: quiz,
          difficulty: difficulty,
          from: from,
          onStale: () => stale = true,
        ),
      ),
    );
    if (!navigator.mounted) break;
    if (stale) {
      // 서버에서 이미 끝났거나 바뀐 문제였어요 → 진행 중인 문제를 서버에서 다시 받아요
      final staleId = quiz.id;
      Quiz? active;
      try {
        active = await QuizService.fetchActive();
      } catch (e) {
        debugPrint('진행 중인 문제 다시 불러오기 실패: $e');
      }
      if (active == null || active.id == staleId || !navigator.mounted) break;
      messenger?.showSnackBar(
        const SnackBar(content: Text('진행 중인 문제를 다시 불러왔어요.')),
      );
      quiz = active;
      continue;
    }
    if (next != true) break;
    quiz = await QuizService.fetchNext(
      type,
      difficulty: categoryId == null ? null : difficulty,
      categoryId: categoryId,
    );
  }
}

// 복습 문제를 차례로 풀어요: 맞히고 "다음 문제"를 누르면 다음 복습으로 넘어가요
Future<void> playReviews(
  NavigatorState navigator,
  List<DueReview> reviews,
) async {
  for (final review in reviews) {
    if (!navigator.mounted) return;
    final next = await navigator.push<bool>(
      MaterialPageRoute(
        builder: (_) => QuizPlayScreen.review(
          quiz: review.quiz,
          reviewId: review.reviewId,
          laterReviewIds: review.laterReviewIds,
        ),
      ),
    );
    if (next != true) return;
  }
}

// 문제 풀이 화면
// 일반 퀴즈는 정답을 맞히기 전에는 나갈 수 없어요 (X, 뒤로 가기 모두 막아요)
// 복습(reviewId 있음)은 풀기 전엔 나갈 수 있고, 틀리면 맞힐 때까지 못 나가요
class QuizPlayScreen extends StatefulWidget {
  const QuizPlayScreen({
    super.key,
    required this.quiz,
    required QuizDifficulty this.difficulty,
    this.from = '퀴즈 탭',
    this.onStale,
  }) : reviewId = null,
       laterReviewIds = const [];

  // 복습 문제 풀기 (POST /api/v1/reviews/{reviewId}/submit 으로 채점)
  const QuizPlayScreen.review({
    super.key,
    required this.quiz,
    required int this.reviewId,
    this.laterReviewIds = const [],
  }) : difficulty = null,
       from = '복습',
       onStale = null;

  final Quiz quiz;
  final QuizDifficulty? difficulty; // 퀴즈 화면에서 고른 난이도 (태그에 보여줘요)
  final int? reviewId;
  final List<int> laterReviewIds; // 같은 문제의 밀린 다음 차례 복습 (맞히면 같이 끝내요)
  final String from; // 어느 화면에서 열었는지 (홈 이어서 풀기 / 퀴즈 탭 / 복습)
  // 서버가 "이미 완료한 퀴즈" / "진행 상태가 변경" 이라고 하면 불러요 (나간 뒤 진행 문제를 다시 받아요)
  final VoidCallback? onStale;

  // 서버에서 이미 끝났거나 바뀐 문제라는 응답인지
  static bool isStaleError(Object e) {
    if (e is! ApiException) return false;
    final text = e.message;
    return text.contains('이미 완료한 퀴즈') ||
        text.contains('진행 상태가 변경') ||
        e.statusCode == 409;
  }

  bool get isReview => reviewId != null;

  @override
  State<QuizPlayScreen> createState() => _QuizPlayScreenState();
}

class _QuizPlayScreenState extends State<QuizPlayScreen> {
  String? _selected; // 고른 답의 key
  bool _submitting = false;
  QuizResult? _result;
  String? _submittedAnswer; // 결과 화면에 보여줄 "내 답"

  bool _wrongOnce = false; // 한 번이라도 틀렸는지
  String? _staleMessage; // 서버에서 이미 끝났거나 바뀐 문제 (있으면 나갈 수 있어요)
  bool get _stale => _staleMessage != null;

  // 정답을 맞혔을 때만 나갈 수 있어요 (틀리면 같은 문제를 다시 풀어야 해요)
  // 복습은 풀기 전엔 나갈 수 있지만, 틀렸으면 맞힐 때까지 못 나가요
  bool get _solved => _result?.isCorrect ?? false;
  bool get _canExit => _stale || _solved || (widget.isReview && !_wrongOnce);

  // 아직 못 풀었으면 "나가기 막기" 팝업만 띄우고 그대로 있어요
  void _tryExit([bool? result]) {
    if (_canExit) {
      Navigator.of(context).pop(result ?? false);
      return;
    }
    showExitBlockDialog(context);
  }

  // OX 문제인데 서버가 보기를 안 주면 O/X 를 직접 만들어요
  List<QuizChoice> get _choices {
    final quiz = widget.quiz;
    if (quiz.options.isNotEmpty) return quiz.options;
    if (quiz.isOx) {
      return const [
        QuizChoice(key: 'O', content: 'O'),
        QuizChoice(key: 'X', content: 'X'),
      ];
    }
    return const [];
  }

  Future<void> _submit() async {
    final answer = _selected;
    if (answer == null || _submitting) return;
    setState(() => _submitting = true);
    try {
      final reviewId = widget.reviewId;
      final result = reviewId != null
          ? await QuizService.submitReview(
              reviewId,
              answer,
              laterReviewIds: widget.laterReviewIds,
            )
          : await QuizService.submit(widget.quiz.id, answer);
      if (!mounted) return;
      if (!result.isCorrect && !widget.isReview) {
        // 서버가 오답을 기록해요 → 오답 노트 개수를 새로 받아요 (실패해도 괜찮아요)
        WrongNoteService.load().ignore();
      }
      if (!widget.isReview) {
        // 홈 "오늘 정답률"을 바로 새로 받아요 (실패해도 괜찮아요)
        StatisticsService.refresh().ignore();
      }
      if (!mounted) return;
      // 처음 맞힌 문제 (복습은 틀렸다가 맞혀 일정이 다시 시작될 때) → 복습할 날 알림 예약
      if (result.isCorrect && (!widget.isReview || _wrongOnce)) {
        ReviewReminderService.onLearned().ignore();
      }
      setState(() {
        if (!result.isCorrect) _wrongOnce = true;
        _result = result;
        _submittedAnswer = answer;
      });
    } catch (e) {
      if (!mounted) return;
      if (QuizPlayScreen.isStaleError(e)) {
        // 재현되면 백엔드에 알려 줄 수 있게 문제 ID·화면을 남겨요
        debugPrint(
          '[퀴즈 상태 오류] 문제 ID ${widget.quiz.id} / 화면: ${widget.from} / 서버: $e',
        );
        widget.onStale?.call();
        setState(() => _staleMessage = e.toString());
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _canExit,
      // 안드로이드 뒤로 가기·브라우저 뒤로 가기도 막아요
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _tryExit();
      },
      child: _buildContent(context),
    );
  }

  Widget _buildContent(BuildContext context) {
    final quiz = widget.quiz;
    final result = _result;
    final choices = _choices;

    // 제출했으면 결과 화면 (피그마 "정답이에요!" / "땡! 아쉬워요")
    if (result != null) {
      return Scaffold(
        body: QuizResultView(
          isCorrect: result.isCorrect,
          question: quiz.question,
          myAnswer: _answerLabel(_submittedAnswer),
          correctAnswer: result.isCorrect
              ? _answerLabel(result.correctAnswer ?? _submittedAnswer)
              : null,
          explanation: result.explanation,
          earnedCoins: result.earnedCoins,
          // TODO(백엔드): 연속 정답·복습 단계 정보가 API에 생기면 그 문구로 바꾸기
          notice: result.isCorrect
              ? (widget.isReview ? '복습을 완료했어요.' : '복습 1단계에 등록됐어요.')
              : (result.message ?? '해설을 확인하고 다시 풀어보세요.'),
          onExit: () => _tryExit(false),
          onNext: () => Navigator.of(context).pop(true),
          // 틀리면 같은 문제를 다시 풀어요
          onRetry: () => setState(() {
            _result = null;
            _selected = null;
          }),
        ),
      );
    }

    // 피그마 "객관식 문제" / "OX 퀴즈 - 문제" / "OX 퀴즈 - O 선택" (390x844 기준)
    final padding = MediaQuery.paddingOf(context);
    final isOxLayout = quiz.isOx && choices.length == 2;

    return Scaffold(
      backgroundColor: AppColors.background,
      // 한 화면에 들어가면 스크롤 없음
      // 조금 넘치면(화면이 낮거나 문제가 조금 길 때) 빈 간격부터 줄여 한 화면에 맞추고,
      // 다 줄여도 넘칠 만큼 문제가 길 때만 화면 전체가 스크롤
      body: FitOnScreen(
        maxShrink: _maxShrink,
        baseShrink: (height) =>
            math.min(math.max(0.0, 844 - height), _maxShrink),
        builder: (shrink, controller) => LayoutBuilder(
          builder: (context, constraints) {
            // 줄인 정도 (0 = 피그마 그대로, 1 = 빈 간격을 가장 작게)
            final t = (shrink / _maxShrink).clamp(0.0, 1.0);
            double gap(double figma, double min) => figma - (figma - min) * t;
            // 닫기 버튼은 위에서 66, 제출 버튼은 아래에서 40
            final top = math.max(gap(66, 16), padding.top + 16);
            final bottom = math.max(gap(40, 24), padding.bottom + 12);
            return SingleChildScrollView(
              controller: controller,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(20, top, 20, bottom),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // 닫기 (24x24 영역 안에 X)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: GestureDetector(
                            onTap: _tryExit,
                            behavior: HitTestBehavior.opaque,
                            child: SizedBox(
                              width: 24,
                              height: 24,
                              child: Center(
                                child: SvgPicture.asset(
                                  'assets/icons/ic_close.svg',
                                  width: 14.2,
                                  height: 14.2,
                                ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: gap(32, 16)),
                        Row(
                          spacing: 6,
                          children: [
                            if (quiz.categoryName != null)
                              _tag(
                                quiz.categoryName!,
                                background: AppColors.blueLight,
                                color: AppColors.blueDeep,
                              ),
                            // 문제의 실제 난이도 (없으면 고른 난이도)
                            _tag(
                              widget.isReview
                                  ? '복습'
                                  : '난이도 ${(quiz.difficulty ?? widget.difficulty)?.label ?? ''}',
                              background: AppColors.yellow,
                              color: AppColors.difficultyText,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _questionCard(quiz.question),
                        SizedBox(
                          height: isOxLayout ? gap(40, 20) : gap(78.88, 24),
                        ),
                        if (isOxLayout)
                          Row(
                            spacing: 12,
                            children: [
                              for (final c in choices)
                                Expanded(child: _oxCard(c)),
                            ],
                          )
                        else
                          Column(
                            spacing: 10,
                            children: [
                              for (var i = 0; i < choices.length; i++)
                                _choiceTile(choices[i], i + 1),
                            ],
                          ),
                        const Spacer(),
                        SizedBox(height: gap(24, 16)),
                        // 서버에서 이미 끝났거나 바뀐 문제 → 버튼 위에 이유와 문제 ID·화면
                        if (_staleMessage case final message?) ...[
                          Text(
                            '$message\n나가면 진행 중인 문제를 다시 불러와요.\n'
                            '(문제 ID ${quiz.id} · ${widget.from})',
                            textAlign: TextAlign.center,
                            style: AppTextStyles.noto(
                              13,
                              FontWeight.w500,
                              color: AppColors.danger,
                              lineHeight: 19,
                            ),
                          ),
                          const SizedBox(height: 12),
                        ]
                        // 답을 고르면 버튼 위에 안내 문구가 나와요
                        else if (_selected != null) ...[
                          Text(
                            quiz.isOx
                                ? '제출하면 바로 채점돼요'
                                : '앱을 닫아도 풀던 문제는 그대로 남아 있어요',
                            textAlign: TextAlign.center,
                            style: quiz.isOx
                                ? AppTextStyles.noto(
                                    13,
                                    FontWeight.w500,
                                    color: AppColors.textSecondary,
                                  )
                                : const TextStyle(
                                    fontFamily: 'Pretendard',
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textSecondary,
                                  ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        PrimaryButton(
                          // 서버에서 이미 끝난 문제면 "나가기" (나간 뒤 진행 문제를 다시 받아요)
                          text: _stale
                              ? '나가기'
                              : (_submitting ? '채점 중…' : '제출하기'),
                          onPressed: _stale
                              ? () => _tryExit(false)
                              : _selected == null || _submitting
                              ? null
                              : _submit,
                          disabledBackgroundColor: AppColors.blueDisabled,
                          disabledForegroundColor: AppColors.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // 줄일 수 있는 빈 간격 합 (위 50 + 닫기 아래 16 + 문제 카드 아래 54.88 + 버튼 위 8 + 아래 16)
  static const _maxShrink = 145.0;

  // "역사", "난이도 중" 태그
  Widget _tag(String text, {required Color background, required Color color}) {
    return Container(
      height: 29,
      padding: const EdgeInsets.symmetric(horizontal: 12.5),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: AppTextStyles.noto(12, FontWeight.w700, color: color),
      ),
    );
  }

  // "Q + 문제" 흰 카드 (오른쪽에 고민하는 하마)
  Widget _questionCard(String question) {
    return Container(
      constraints: const BoxConstraints(minHeight: 141),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Stack(
        children: [
          Padding(
            // 글자 칸 너비 209 (카드 350 기준)
            padding: const EdgeInsets.fromLTRB(19, 16, 120, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Q',
                  style: AppTextStyles.jua(22, color: AppColors.blueDeep),
                ),
                Text(
                  question,
                  style: AppTextStyles.noto(
                    15,
                    FontWeight.w500,
                    lineHeight: 21,
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            top: 24,
            right: 22,
            child: Image.asset(
              'assets/images/hama_quiz.png',
              width: 87,
              height: 100,
              fit: BoxFit.contain,
            ),
          ),
        ],
      ),
    );
  }

  // OX 카드 ("맞아요" / "아니에요")
  Widget _oxCard(QuizChoice choice) {
    final selected = choice.key == _selected;
    final isO = choice.key.toUpperCase() == 'O';

    return GestureDetector(
      onTap: _submitting ? null : () => setState(() => _selected = choice.key),
      child: Container(
        height: 230,
        decoration: BoxDecoration(
          color: selected ? AppColors.blueLight : AppColors.surface,
          border: Border.all(
            color: selected ? AppColors.blue : AppColors.border,
            width: selected ? 3 : 2,
          ),
          borderRadius: BorderRadius.circular(28),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 14,
          children: [
            SvgPicture.asset(
              isO ? 'assets/icons/ic_ox_o.svg' : 'assets/icons/ic_ox_x.svg',
              width: 96,
              height: 96,
            ),
            Text(
              isO ? '맞아요' : '아니에요',
              style: AppTextStyles.noto(17, FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }

  // 답 key → 화면 글자 ("O · 맞아요", "B. 1446년")
  String _answerLabel(String? key) {
    if (key == null) return '-';
    if (widget.quiz.isOx) {
      return key.toUpperCase() == 'O' ? 'O · 맞아요' : 'X · 아니에요';
    }
    for (final c in _choices) {
      if (c.key.toUpperCase() == key.toUpperCase()) {
        return '${c.key}. ${c.content}';
      }
    }
    return key;
  }

  // 객관식 보기 한 줄 (왼쪽 번호 네모 + 내용)
  Widget _choiceTile(QuizChoice choice, int number) {
    final selected = choice.key == _selected;

    return GestureDetector(
      onTap: _submitting ? null : () => setState(() => _selected = choice.key),
      child: Container(
        constraints: const BoxConstraints(minHeight: 62),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.blueLight : AppColors.surface,
          border: Border.all(
            color: selected ? AppColors.blue : AppColors.border,
            width: 2,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? AppColors.blue : AppColors.chip,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '$number',
                style: TextStyle(
                  fontFamily: 'Pretendard',
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: selected
                      ? AppColors.textOnButton
                      : AppColors.textSecondary,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                choice.content,
                style: const TextStyle(
                  fontFamily: 'Pretendard',
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
