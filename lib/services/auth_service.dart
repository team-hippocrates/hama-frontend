import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  AuthService._();

  static GoTrueClient get _auth => Supabase.instance.client.auth;
    // 로그인한 사용자의 이메일
  static String? get currentEmail => _auth.currentUser?.email;

  // 로그인되어 있는지 (앱을 껐다 켜도 유지돼요)
  static bool get isLoggedIn => _auth.currentSession != null;

  // 이메일 로그인
  static Future<void> signIn({
    required String email,
    required String password,
  }) async {
    await _auth.signInWithPassword(email: email, password: password);
  }

  // 로그아웃
  static Future<void> signOut() => _auth.signOut();
}
