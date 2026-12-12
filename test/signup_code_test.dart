import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_hama/screens/auth/password_recovery_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  Future<void> open(
    WidgetTester tester, {
    required Future<void> Function(String email, String code) verify,
    required List<String> resent,
    required List<String> done,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: PasswordCodeScreen.signup(
          email: 'new@gmail.com',
          sendEmail: (email) async => resent.add(email),
          verifyCode: (email, code, {username}) => verify(email, code),
          onVerified: (_) async => done.add('home'),
        ),
      ),
    );
  }

  Future<void> typeCode(WidgetTester tester, String code) async {
    await tester.enterText(find.byType(TextField), code);
    await tester.pump();
    await tester.tap(find.text('확인'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('가입 인증번호가 맞으면 홈으로, 새 비밀번호 화면은 안 열려요', (tester) async {
    final resent = <String>[], done = <String>[];
    String? checked;
    await open(
      tester,
      verify: (email, code) async => checked = '$email/$code',
      resent: resent,
      done: done,
    );
    expect(find.text('new@gmail.com 으로 보냈어요.'), findsOneWidget);
    expect(find.text('남은 시간 05:00'), findsOneWidget);

    await typeCode(tester, '123456');
    expect(checked, 'new@gmail.com/123456');
    expect(done, ['home']);
    expect(find.text('새 비밀번호'), findsNothing);
  });

  testWidgets('틀리면 안내하고 그대로, 다시 받기 누르면 다시 보내요', (tester) async {
    final resent = <String>[], done = <String>[];
    await open(
      tester,
      verify: (_, _) async => throw const AuthException(
        'Token has expired or is invalid',
        code: 'otp_expired',
      ),
      resent: resent,
      done: done,
    );
    await typeCode(tester, '000000');
    expect(done, isEmpty);
    expect(find.text('인증번호가 맞지 않거나 시간이 지났어요. 다시 확인해 주세요.'), findsOneWidget);

    await tester.tap(find.text('인증번호 다시 받기'));
    await tester.pump();
    expect(resent, ['new@gmail.com']);
  });

  testWidgets('5분이 지나면 다시 받으라고 해요', (tester) async {
    final resent = <String>[], done = <String>[];
    await open(tester, verify: (_, _) async {}, resent: resent, done: done);
    await tester.pump(const Duration(minutes: 5, seconds: 1));
    expect(find.text('남은 시간 00:00'), findsOneWidget);
    await typeCode(tester, '123456');
    expect(done, isEmpty);
    expect(find.text('인증 시간이 지났어요. 인증번호를 다시 받아 주세요.'), findsOneWidget);
    unawaited(Future<void>.value());
  });
}
