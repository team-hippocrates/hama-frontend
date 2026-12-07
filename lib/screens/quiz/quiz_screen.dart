import '../../services/api_client.dart';
import 'package:flutter/material.dart';
import '../../models/quiz_options.dart';
import '../../services/quiz_service.dart';
import '../../models/quiz.dart';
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

  late Future<List<({int id, String name})>> _categories =
      QuizService.fetchCategories();
  int? _categoryId;

  bool _loading = false;

  Future<void> _requestQuiz() async {
    final categoryId = _categoryId;
    if (_loading || categoryId == null) return;
    final type = _type;
    final difficulty = _difficulty;
    setState(() => _loading = true);
    try {
      final navigator = Navigator.of(context);
      final messenger = ScaffoldMessenger.of(context);
      final quiz = await _fetchQuiz(type, difficulty, categoryId, messenger);
      if (!mounted || quiz == null) return;
      await playQuizzes(
        navigator,
        quiz,
        type: type,
        difficulty: difficulty,
        categoryId: categoryId,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<Quiz?> _fetchQuiz(
    QuizType type,
    QuizDifficulty difficulty,
    int categoryId,
    ScaffoldMessengerState messenger,
  ) async {
    try {
      return await QuizService.fetchNext(
        type,
        difficulty: difficulty,
        categoryId: categoryId,
      );
    } on ApiException catch (error) {
      final detail = error.detail;
      if (error.statusCode != 409 ||
          detail is! Map ||
          detail['active_quiz_id'] == null) {
        rethrow;
      }
      final active = await QuizService.fetchActive();
      if (mounted && active != null) {
        messenger.showSnackBar(
          const SnackBar(content: Text('풀던 문제를 먼저 이어서 풀어요.')),
        );
      }
      return active;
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
            const Text('분야', style: AppTextStyles.sectionLabel),
            const SizedBox(height: 11),
            FutureBuilder(
              future: _categories,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return TextButton(
                    onPressed: () => setState(() {
                      _categories = QuizService.fetchCategories();
                    }),
                    child: const Text('분야 다시 불러오기'),
                  );
                }
                if (!snapshot.hasData) return const LinearProgressIndicator();
                return Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final category in snapshot.data!)
                      ChoiceChip(
                        label: Text(category.name),
                        selected: _categoryId == category.id,
                        onSelected: _loading
                            ? null
                            : (_) => setState(() => _categoryId = category.id),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              text: _loading ? '문제 가져오는 중…' : '문제 받기',
              onPressed: _loading || _categoryId == null ? null : _requestQuiz,
            ),
          ],
        ),
      ),
    );
  }
}
