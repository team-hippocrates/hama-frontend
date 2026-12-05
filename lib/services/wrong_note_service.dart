import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/wrong_note.dart';
import 'auth_service.dart';

// 틀린 문제를 기기에 적어 두는 곳 (계정마다 따로)
// 화면에서는 ValueListenableBuilder 로 notes 를 지켜보면 돼요
// TODO(백엔드): 오답 목록 API가 생기면 서버에서 받아오도록 바꾸기
class WrongNoteService {
  WrongNoteService._();

  static final notes = ValueNotifier<List<WrongNote>?>(null); // 불러오기 전엔 null

  static String? get _key {
    final userId = AuthService.currentUserId;
    return userId == null ? null : 'wrong_notes_$userId';
  }

  static Future<void> load() async {
    final key = _key;
    if (key == null) return;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null) {
      notes.value = const [];
      return;
    }
    try {
      notes.value = [
        for (final e in jsonDecode(raw) as List)
          WrongNote.fromJson(e as Map<String, dynamic>),
      ];
    } catch (_) {
      await prefs.remove(key); // 기록이 망가졌으면 지워요
      notes.value = const [];
    }
  }

  // 틀린 문제 적기 (같은 문제면 내 답·시간만 바꿔요)
  static Future<void> record(WrongNote note) async {
    final key = _key;
    if (key == null) return;
    if (notes.value == null) await load();
    notes.value = upsert(notes.value ?? const [], note);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      key,
      jsonEncode([for (final n in notes.value!) n.toJson()]),
    );
  }

  @visibleForTesting
  static List<WrongNote> upsert(List<WrongNote> list, WrongNote note) {
    final i = list.indexWhere((n) => n.quizId == note.quizId);
    if (i < 0) return [...list, note];
    return [...list]..[i] = list[i].mergedWith(note);
  }

  // 로그아웃할 때 이전 사용자 정보를 지워요 (기기 기록은 남아요)
  static void clear() => notes.value = null;
}
