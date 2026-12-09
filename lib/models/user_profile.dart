// 로그인한 사용자 정보 (GET /api/v1/users/me)
class UserProfile {
  const UserProfile({
    required this.id,
    required this.email,
    this.nickname,
    this.name,
    this.birthDate,
  });

  final String id;
  final String email;
  final String? nickname; // profiles 테이블에 닉네임이 없으면 null
  final String? name; // 이름
  final DateTime? birthDate; // 생년월일

  // 닉네임이 없으면 이메일 앞부분을 대신 보여줘요
  String get displayName {
    final name = nickname?.trim() ?? '';
    return name.isNotEmpty ? name : email.split('@').first;
  }

  // [preferred] 가 있으면 그 닉네임으로 바꾼 새 프로필 (없으면 그대로)
  UserProfile withPreferredNickname(String? preferred) {
    if ((preferred?.trim() ?? '').isEmpty) return this;
    return UserProfile(
      id: id,
      email: email,
      nickname: preferred,
      name: name,
      birthDate: birthDate,
    );
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final profile = json['profile'];
    return UserProfile(
      id: json['id'] as String? ?? '',
      email: json['email'] as String? ?? '',
      nickname: profile is Map ? profile['nickname'] as String? : null,
      name: profile is Map ? profile['name'] as String? : null,
      birthDate: profile is Map
          ? DateTime.tryParse('${profile['birth_date']}')
          : null,
    );
  }
}
