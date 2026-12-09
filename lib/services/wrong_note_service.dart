import 'package:flutter/foundation.dart';
import '../models/wrong_note.dart';
import 'api_client.dart';

// 오답 노트 (GET /api/v1/quizzes/incorrect)
// 서버가 퀴즈 채점 때 틀린 답을 기록해 줘요 (같은 문제는 가장 최근 오답 하나)
// 화면에서는 ValueListenableBuilder 로 notes 를 지켜보면 돼요
class WrongNoteService {
  WrongNoteService._();

  static final notes = ValueNotifier<List<WrongNote>?>(null); // 불러오기 전엔 null

  static const _pageSize = 100; // 서버가 한 번에 주는 최대 개수

  static Future<void> load() async {
    final all = <WrongNote>[];
    while (true) {
      final json = await ApiClient.get(
        '/api/v1/quizzes/incorrect',
        query: {'limit': '$_pageSize', 'offset': '${all.length}'},
      );
      final items = json['items'] as List? ?? const [];
      all.addAll([
        for (final item in items)
          WrongNote.fromJson(item as Map<String, dynamic>),
      ]);
      final total = json['total'] as int? ?? all.length;
      if (items.isEmpty || all.length >= total) break;
    }
    notes.value = all;
  }

  // 로그아웃할 때 이전 사용자 정보를 지워요
  static void clear() => notes.value = null;
}
