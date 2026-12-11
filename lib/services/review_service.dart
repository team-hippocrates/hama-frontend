import 'package:flutter/foundation.dart';
import '../models/quiz.dart';
import 'quiz_service.dart';
import 'review_reminder_service.dart';

// 홈 복습 카드가 쓰는 복습할 문제 목록
// 화면에서는 ValueListenableBuilder 로 due 값을 지켜보면 돼요
class ReviewService {
  ReviewService._();

  static final due = ValueNotifier<List<DueReview>?>(null); // 불러오기 전엔 null

  static Future<void> refresh() async {
    final list = await QuizService.fetchDueReviews();
    // 오래 밀린 것부터
    list.sort((a, b) => a.dueDate.compareTo(b.dueDate));
    due.value = list;
    // 밀린 복습이 있으면 기기 알림도 맞춰요 (앱에서만)
    ReviewReminderService.sync().ignore();
  }

  // 로그아웃할 때 이전 사용자 정보를 지워요
  static void clear() => due.value = null;
}
