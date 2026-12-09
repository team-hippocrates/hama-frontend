// 문제 유형
enum QuizType {
  multipleChoice('4', '객관식', '보기 4개 중 하나를 골라요', 'multiple_choice'),
  ox('OX', 'OX 퀴즈', '맞으면 O, 틀리면 X', 'ox');

  const QuizType(this.badge, this.title, this.description, this.apiValue);

  final String badge; // 왼쪽 네모 안 글자
  final String title; // 제목
  final String description; // 설명
  final String apiValue; // API의 type 값 (GET /api/v1/quizzes/types 와 같아요)
}

// 난이도
enum QuizDifficulty {
  easy('하', 'easy'),
  normal('중', 'medium'),
  hard('상', 'hard');

  const QuizDifficulty(this.label, this.apiValue);

  final String label;
  final String apiValue; // API의 difficulty 값

  static QuizDifficulty? fromApi(String? value) {
    for (final d in values) {
      if (d.apiValue == value) return d;
    }
    return null;
  }
}
