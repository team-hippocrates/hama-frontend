import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  AuthService._();

  static GoTrueClient get _auth => Supabase.instance.client.auth;
  // 로그인한 사용자의 이메일
  static String? get currentEmail => _auth.currentUser?.email;

  // 로그인한 사용자 id
  static String? get currentUserId => _auth.currentUser?.id;

  // 회원가입 때 저장한 닉네임 (Supabase user_metadata)
  static String? get signupNickname =>
      _auth.currentUser?.userMetadata?['nickname'] as String?;

  // 회원가입 때 저장한 아이디·이름·생년월일 (Supabase user_metadata)
  static Map<String, dynamic> get _meta =>
      _auth.currentUser?.userMetadata ?? const {};
  static String? get signupUsername => _meta['username'] as String?;
  static String? get signupName => _meta['name'] as String?;
  static DateTime? get signupBirthDate =>
      DateTime.tryParse(_meta['birth_date'] as String? ?? '');

  // 닉네임·이름 바꾸기 (Supabase user_metadata 에 저장)
  // TODO(백엔드): 프로필 수정 API가 생기면 서버에 저장하도록 바꾸기
  static Future<void> updateProfile({
    required String nickname,
    required String name,
  }) async {
    await _auth.updateUser(
      UserAttributes(data: {'nickname': nickname, 'name': name}),
    );
  }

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

  // 이메일 회원가입
  // 아이디·이름·닉네임·생년월일은 Supabase 사용자 정보(user_metadata)에 같이 저장해요
  // 반환값: 바로 로그인됐으면 true, 메일 인증이 필요하면 false
  static Future<bool> signUp({
    required String email,
    required String password,
    required String username,
    required String name,
    required String nickname,
    required DateTime birthDate,
  }) async {
    final res = await _auth.signUp(
      email: email,
      password: password,
      data: {
        'username': username,
        'name': name,
        'nickname': nickname,
        'birth_date': birthDate.toIso8601String().substring(
          0,
          10,
        ), // 2000-01-01
      },
    );
    // 메일 인증을 켜 둔 경우, 이미 가입된 이메일이면 에러 대신 identities 가 비어서 와요
    if (res.user != null && (res.user!.identities?.isEmpty ?? false)) {
      throw const AuthException(
        'User already registered',
        code: 'user_already_exists',
      );
    }
    return res.session != null;
  }

  // 로그아웃
  static Future<void> signOut() => _auth.signOut();
}
