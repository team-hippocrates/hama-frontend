import 'package:flutter_test/flutter_test.dart';
import 'package:smart_hama/models/user_profile.dart';
import 'package:smart_hama/screens/mypage/profile_edit_screen.dart';

void main() {
  test('닉네임은 앞뒤 공백 빼고 2~10자', () {
    expect(ProfileEditScreen.isValidNickname('하'), isFalse);
    expect(ProfileEditScreen.isValidNickname(' 하마 '), isTrue);
    expect(ProfileEditScreen.isValidNickname('히포크라테스'), isTrue);
    expect(ProfileEditScreen.isValidNickname('가나다라마바사아자차'), isTrue);
    expect(ProfileEditScreen.isValidNickname('가나다라마바사아자차카'), isFalse);
  });

  test('저장한 닉네임이 서버 닉네임보다 먼저 보여요', () {
    const server = UserProfile(id: '1', email: 'a@b.com', nickname: '서버닉');
    expect(server.withPreferredNickname('새닉네임').displayName, '새닉네임');
    expect(server.withPreferredNickname(null).displayName, '서버닉');
    expect(server.withPreferredNickname('  ').displayName, '서버닉');
  });
}
