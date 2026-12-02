import 'package:flutter/material.dart';
import '../../models/quiz.dart';
import '../../services/quiz_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/primary_button.dart';
import 'widgets/quiz_result_view.dart';

// 문제 풀이 화면
class QuizPlayScreen extends StatefulWidget {
  const QuizPlayScreen({super.key, required this.quiz});

  final Quiz quiz;

  @override
  State<QuizPlayScreen> createState() => _QuizPlayScreenState();
}

class _QuizPlayScreenState extends State<QuizPlayScreen> {
  String? _selected; // 고른 답의 key
  bool _submitting = false;
  QuizResult? _result;
  String? _submittedAnswer; // 결과 화면에 보여줄 "내 답"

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
      final result = await QuizService.submit(widget.quiz.id, answer);
      if (!mounted) return;
      setState(() {
        _result = result;
        _submittedAnswer = answer;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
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
              ? '복습 1단계에 등록됐어요.'
              : (result.message ?? '해설을 확인하고 다시 풀어보세요.'),
          onExit: () => Navigator.of(context).pop(false),
          onNext: () => Navigator.of(context).pop(true),
          // 틀리면 같은 문제를 다시 풀어요
          onRetry: () => setState(() {
            _result = null;
            _selected = null;
          }),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: AppColors.textPrimary,
        title: Text(
          quiz.isOx ? 'OX 퀴즈' : '객관식 퀴즈',
          style: AppTextStyles.optionTitle,
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (quiz.categoryName != null) ...[
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.chip,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      quiz.categoryName!,
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.yellow,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  quiz.question,
                  style: AppTextStyles.cardTitle.copyWith(height: 1.4),
                ),
              ),
              const SizedBox(height: 20),
              if (quiz.isOx && choices.length == 2)
                Row(
                  spacing: 12,
                  children: choices
                      .map((c) => Expanded(child: _choiceTile(c, big: true)))
                      .toList(),
                )
              else
                Column(
                  spacing: 10,
                  children: choices.map((c) => _choiceTile(c)).toList(),
                ),
              const SizedBox(height: 20),
              PrimaryButton(
                text: _submitting ? '채점 중…' : '정답 제출',
                onPressed: _selected == null || _submitting ? null : _submit,
              ),
            ],
          ),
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

  Widget _choiceTile(QuizChoice choice, {bool big = false}) {
    final selected = choice.key == _selected;
    final locked = _submitting;
    final showOxContent = big; // OX는 글자를 크게, 객관식은 번호 + 내용

    return GestureDetector(
      onTap: locked ? null : () => setState(() => _selected = choice.key),
      child: Container(
        height: big ? 120 : null,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        alignment: big ? Alignment.center : Alignment.centerLeft,
        decoration: BoxDecoration(
          color: selected ? AppColors.blueLight : AppColors.surface,
          border: Border.all(
            color: selected ? AppColors.blue : AppColors.border,
            width: 2,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: showOxContent
            ? Text(choice.content, style: AppTextStyles.jua(48))
            : Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected ? AppColors.surface : AppColors.yellow,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(choice.key, style: AppTextStyles.badge),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      choice.content,
                      style: AppTextStyles.optionTitle,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
