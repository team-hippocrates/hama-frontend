import 'package:flutter/foundation.dart';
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

  static const _nativeRecoveryRedirect = 'smart-hama://auth/password-recovery';

  static Stream<AuthState> get authChanges => _auth.onAuthStateChange;

  static Future<void> sendPasswordResetEmail(String email) {
    final redirect = kIsWeb
        ? Uri.base.resolve('/').toString()
        : _nativeRecoveryRedirect;
    return _auth.resetPasswordForEmail(email, redirectTo: redirect);
  }

  static Future<void> updateRecoveredPassword(
    String userId,
    String password,
  ) async {
    if (_auth.currentUser?.id != userId) {
      throw const AuthException('Recovery session is no longer available.');
    }
    await _auth.updateUser(UserAttributes(password: password));
  }

  static Future<void> signOutAfterPasswordReset() =>
      _auth.signOut(scope: SignOutScope.global);

  // 로그아웃
  static Future<void> signOut() => _auth.signOut();
}
