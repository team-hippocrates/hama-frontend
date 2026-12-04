import 'package:flutter/material.dart';
import '../../models/quiz_options.dart';
import '../../services/quiz_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/primary_button.dart';
import 'quiz_play_screen.dart';
import 'widgets/difficulty_selector.dart';
import 'widgets/quiz_type_option.dart';

class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  QuizType _type = QuizType.multipleChoice; // 처음엔 객관식 선택
  QuizDifficulty _difficulty = QuizDifficulty.normal; // 처음엔 난이도 중

  static const _categories = ['역사', '직장생활 예의', '문화', '일반상식'];

  bool _loading = false;

  // TODO(백엔드): 난이도(_difficulty)는 API에 아직 없어서 보내지 않아요
  Future<void> _requestQuiz() async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      final navigator = Navigator.of(context);
      final messenger = ScaffoldMessenger.of(context);
      var quiz = await QuizService.fetchNext(_type);
      if (quiz.type != _type.apiValue) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              '풀던 ${quiz.isOx ? 'OX 퀴즈' : '객관식'} 문제가 있어요. 먼저 이어서 풀어요!',
            ),
          ),
        );
      }
      while (mounted) {
        // 문제 풀이 화면에서 "다음 문제"를 누르면 true 가 돌아와요
        final next = await navigator.push<bool>(
          MaterialPageRoute(
            builder: (_) => QuizPlayScreen(quiz: quiz, difficulty: _difficulty),
          ),
        );
        if (next != true || !mounted) break;
        quiz = await QuizService.fetchNext(_type);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('어떤 퀴즈를 풀까요?', style: AppTextStyles.headline),
            const SizedBox(height: 7),
            const Text('분야는 하마가 4개 중에서 골라 드려요.', style: AppTextStyles.subtitle),
            const SizedBox(height: 24),
            const Text('문제 유형', style: AppTextStyles.sectionLabel),
            const SizedBox(height: 11),
            Column(
              spacing: 10,
              children: QuizType.values.map((type) {
                return QuizTypeOption(
                  type: type,
                  selected: type == _type,
                  onTap: () => setState(() => _type = type),
                );
              }).toList(),
            ),
            const SizedBox(height: 22),
            const Text('난이도', style: AppTextStyles.sectionLabel),
            const SizedBox(height: 11),
            DifficultySelector(
              selected: _difficulty,
              onChanged: (level) => setState(() => _difficulty = level),
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _categories.map((name) => _CategoryChip(name)).toList(),
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              text: _loading ? '문제 가져오는 중…' : '문제 받기',
              onPressed: _loading ? null : _requestQuiz,
            ),
          ],
        ),
      ),
    );
  }
}

// 분야 태그 (누르는 기능 없이 보여주기만 함)
class _CategoryChip extends StatelessWidget {
  const _CategoryChip(this.name);

  final String name;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.chip,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        name,
        style: AppTextStyles.caption.copyWith(
          fontWeight: FontWeight.w600,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}
