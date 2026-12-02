// 로그인한 사용자 정보 (GET /api/v1/users/me)
class UserProfile {
  const UserProfile({required this.id, required this.email, this.nickname});

  final String id;
  final String email;
  final String? nickname; // profiles 테이블에 닉네임이 없으면 null

  // 닉네임이 없으면 이메일 앞부분을 대신 보여줘요
  String get displayName {
    final name = nickname?.trim() ?? '';
    return name.isNotEmpty ? name : email.split('@').first;
  }

  // 닉네임이 비어 있으면 [fallback] 으로 채운 새 프로필
  UserProfile withNicknameFallback(String? fallback) {
    if ((nickname?.trim() ?? '').isNotEmpty) return this;
    return UserProfile(id: id, email: email, nickname: fallback);
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final profile = json['profile'];
    return UserProfile(
      id: json['id'] as String? ?? '',
      email: json['email'] as String? ?? '',
      nickname: profile is Map ? profile['nickname'] as String? : null,
    );
  }
}
