import 'package:flutter/foundation.dart';
import '../models/user_profile.dart';
import 'api_client.dart';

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
        final json = await ApiClient.get('/api/v1/users/me');
        profile.value = UserProfile.fromJson(json);
      }),
      run(() async {
        final json = await ApiClient.get('/api/v1/coins/balance');
        coin.value = json['balance'] as int? ?? 0;
      }),
    ]);

    if (error != null) throw error!;
  }

  // 로그아웃할 때 이전 사용자 정보를 지워요
  static void clear() {
    profile.value = null;
    coin.value = null;
  }
}
