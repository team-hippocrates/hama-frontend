import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_hama/models/user_profile.dart';
import 'package:smart_hama/screens/mypage/settings_screen.dart';
import 'package:smart_hama/services/user_service.dart';

void main() {
  testWidgets('설정 화면: 묶음·줄·이메일·버전·로그아웃·회원 탈퇴', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    UserService.profile.value = const UserProfile(
      id: 'u1',
      email: 'hama@email.com',
    );
    addTearDown(() => UserService.profile.value = null);

    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));

    for (final text in [
      '설정',
      '계정',
      '프로필 수정',
      '비밀번호 변경',
      '연결된 이메일',
      'hama@email.com',
      '앱',
      '알림 설정',
      '앱 버전',
      '${SettingsScreen.appVersion} 최신 버전',
      '고객 지원',
      '공지사항',
      '문의하기',
      '이용약관 · 개인정보 처리방침',
      '로그아웃',
      '회원 탈퇴',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }

    // 아직 화면이 없는 줄은 "준비 중이에요"
    await tester.tap(find.text('공지사항'));
    await tester.pump();
    expect(find.text('준비 중이에요'), findsOneWidget);

    // 로그아웃은 확인 팝업부터
    await tester.tap(find.text('로그아웃'));
    await tester.pumpAndSettle();
    expect(find.text('로그아웃할까요?'), findsOneWidget);
  });
}
