import 'package:flutter/material.dart';
import '../../models/quiz.dart';
import '../../services/quiz_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/primary_button.dart';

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
        if (!result.isCorrect) _selected = null; // 다시 고르도록 선택 해제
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
              if (result != null) ...[
                _ResultCard(result: result),
                const SizedBox(height: 20),
              ],
              if (result != null && result.isCorrect)
                PrimaryButton(
                  text: '다음 문제',
                  onPressed: () => Navigator.of(context).pop(true),
                )
              else
                // 틀리면 힌트를 보고 같은 문제를 다시 풀어요
                PrimaryButton(
                  text: _submitting
                      ? '채점 중…'
                      : (result == null ? '정답 제출' : '다시 제출'),
                  onPressed: _selected == null || _submitting ? null : _submit,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _choiceTile(QuizChoice choice, {bool big = false}) {
    final selected = choice.key == _selected;
    final locked = (_result?.isCorrect ?? false) || _submitting;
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

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.result});

  final QuizResult result;

  @override
  Widget build(BuildContext context) {
    final correct = result.isCorrect;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: correct ? AppColors.blueLight : const Color(0xFFFBEAE7),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Text(
            correct ? '정답이에요! 🎉' : '아쉬워요, 틀렸어요',
            style: AppTextStyles.cardTitle.copyWith(
              color: correct ? AppColors.blueDeep : AppColors.danger,
            ),
          ),
          if (!correct && result.correctAnswer != null)
            Text('정답: ${result.correctAnswer}', style: AppTextStyles.body),
          if (result.explanation != null && result.explanation!.isNotEmpty)
            Text(
              correct ? result.explanation! : '힌트: ${result.explanation!}',
              style: AppTextStyles.optionDesc.copyWith(height: 1.5),
            ),
          if (!correct) Text('다시 골라서 제출해 보세요.', style: AppTextStyles.caption),
          if (result.earnedCoins > 0)
            Text('+${result.earnedCoins} 코인', style: AppTextStyles.caption),
        ],
      ),
    );
  }
}
