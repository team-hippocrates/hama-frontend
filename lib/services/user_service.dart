import 'package:flutter/foundation.dart';
import '../models/user_profile.dart';
import 'api_client.dart';
import 'auth_service.dart';

// 홈·마이페이지가 같이 쓰는 유저 정보와 보유 코인
// 화면에서는 ValueListenableBuilder 로 profile·coin 값을 지켜보면 돼요
class UserService {
  UserService._();

  static final profile = ValueNotifier<UserProfile?>(null); // 불러오기 전엔 null
  static final coin = ValueNotifier<int?>(null); // 불러오기 전엔 null

  // 유저 정보와 코인을 서버에서 동시에 다시 받아와요
  // 하나가 실패해도 나머지는 화면에 반영하고, 실패한 에러는 마지막에 알려줘요
  static Future<void> refresh() async {
    Object? error;

    Future<void> run(Future<void> Function() task) async {
      try {
        await task();
      } catch (e) {
        error ??= e;
      }
    }

    await Future.wait([
      run(() async {
        // 회원가입·프로필 수정 때 로그인 정보(user_metadata)에도 닉네임을 적어 둬서 그걸 먼저 써요
        // (예전 계정은 서버 profiles 닉네임이 가입 때 값과 달라요) — 없으면 서버 값
        final fallback = AuthService.signupNickname;
        try {
          final json = await ApiClient.get('/api/v1/users/me');
          profile.value = UserProfile.fromJson(
            json,
          ).withPreferredNickname(fallback);
        } catch (e) {
          // profiles 줄이 아예 없어서 실패해도 로그인 정보로 보여줘요
          final id = AuthService.currentUserId;
          if (id == null) rethrow;
          debugPrint('유저 정보 API 실패, 로그인 정보로 대신 보여줘요: $e');
          profile.value = UserProfile(
            id: id,
            email: AuthService.currentEmail ?? '',
            nickname: fallback,
          );
        }
      }),
      run(() async {
        final json = await ApiClient.get('/api/v1/coins/balance');
        coin.value = json['balance'] as int? ?? 0;
      }),
    ]);

    if (error != null) throw error!;
  }

  // 닉네임·이름 저장 (PATCH /api/v1/users/me/profile + 로그인 정보)
  // 서버에 프로필 줄이 없으면(404) 로그인 정보에만 저장해요
  static Future<void> updateProfile({
    required String nickname,
    required String name,
  }) async {
    try {
      final json = await ApiClient.patch(
        '/api/v1/users/me/profile',
        body: {'nickname': nickname, 'name': name},
      );
      await AuthService.updateProfile(nickname: nickname, name: name);
      profile.value = UserProfile.fromJson(
        json,
      ).withPreferredNickname(nickname);
    } on ApiException catch (e) {
      if (e.statusCode != 404) rethrow;
      await AuthService.updateProfile(nickname: nickname, name: name);
      final old = profile.value;
      if (old != null) profile.value = old.withPreferredNickname(nickname);
    }
  }

  // 회원 탈퇴 (DELETE /api/v1/users/me) — 성공하면 로그아웃해야 해요
  static Future<void> deleteAccount() => ApiClient.delete('/api/v1/users/me');

  // 로그아웃할 때 이전 사용자 정보를 지워요
  static void clear() {
    profile.value = null;
    coin.value = null;
  }
}
