import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_hama/main.dart';
import 'package:smart_hama/screens/auth/password_recovery_screen.dart';
import 'package:smart_hama/services/auth_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  setUp(() => AuthService.recoveryInApp = false);

  Future<void> setPhone(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('정보 입력 → 인증번호 → 새 비밀번호 → 변경 완료', (tester) async {
    await setPhone(tester);
    final sent = <String>[];
    String? verified;
    String? savedPassword;
    var finished = false;

    await tester.pumpWidget(
      MaterialApp(
        home: PasswordResetRequestScreen(
          sendEmail: (email) async => sent.add(email),
          verifyCode: (email, code, {username}) async =>
              verified = '$email/$code/$username',
          updatePassword: (p) async => savedPassword = p,
          onFinished: (_) async => finished = true,
        ),
      ),
    );

    // 둘 다 적어야 "인증번호 받기"를 누를 수 있어요
    expect(find.text('비밀번호를\n찾아볼게요'), findsOneWidget);
    await tester.tap(find.text('인증번호 받기'));
    await tester.pump();
    expect(sent, isEmpty);

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'hama_smart');
    await tester.enterText(fields.at(1), 'not-an-email');
    await tester.pump();
    await tester.tap(find.text('인증번호 받기'));
    await tester.pump();
    expect(find.text('올바른 이메일을 입력해 주세요.'), findsOneWidget);
    expect(sent, isEmpty);

    await tester.enterText(fields.at(1), ' hama@email.com ');
    await tester.pump();
    await tester.tap(find.text('인증번호 받기'));
    await tester.pumpAndSettle();
    expect(sent, ['hama@email.com']);

    // 인증번호 화면
    expect(find.text('hama@email.com 으로 보냈어요.'), findsOneWidget);
    expect(find.text('남은 시간 05:00'), findsOneWidget);
    await tester.pump(const Duration(seconds: 8));
    expect(find.text('남은 시간 04:52'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '48');
    await tester.pump();
    await tester.tap(find.text('확인'));
    await tester.pump();
    expect(verified, isNull); // 6자리가 아니면 못 눌러요

    await tester.enterText(find.byType(TextField), '482193');
    await tester.pump();
    expect(find.text('4'), findsOneWidget);
    await tester.tap(find.text('확인'));
    await tester.pumpAndSettle();
    expect(verified, 'hama@email.com/482193/hama_smart');

    // 새 비밀번호 화면
    expect(find.text('비밀번호를\n잊으셨나요?'), findsOneWidget);
    final pw = find.byType(TextField);
    await tester.enterText(pw.at(0), 'new-password');
    await tester.enterText(pw.at(1), 'different');
    await tester.tap(find.text('다음으로'));
    await tester.pump();
    expect(find.text('비밀번호가 서로 달라요.'), findsOneWidget);
    expect(savedPassword, isNull);

    await tester.enterText(pw.at(1), 'new-password');
    await tester.tap(find.text('다음으로'));
    await tester.pumpAndSettle();
    expect(savedPassword, 'new-password');

    // 변경 완료 화면
    expect(find.text('비밀번호를 바꿨어요!'), findsOneWidget);
    expect(find.text('새 비밀번호로 다시 로그인해 주세요.'), findsOneWidget);
    await tester.tap(find.text('로그인하러 가기'));
    await tester.pump();
    expect(finished, isTrue);
  });

  testWidgets('아이디가 다르면 안내하고 그대로 있어요', (tester) async {
    await setPhone(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: PasswordCodeScreen(
          email: 'hama@email.com',
          username: 'wrong_id',
          wasLoggedIn: true,
          sendEmail: (_) async {},
          verifyCode: (email, code, {username}) async =>
              throw const RecoveryUsernameMismatch(),
          updatePassword: (_) async {},
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), '123456');
    await tester.pump();
    await tester.tap(find.text('확인'));
    await tester.pumpAndSettle();
    expect(find.textContaining('아이디와 이메일이 같은 계정이 아니에요'), findsOneWidget);
    expect(find.text('비밀번호를\n잊으셨나요?'), findsNothing);
  });

  testWidgets('시간이 지나면 다시 받으라고 안내해요', (tester) async {
    await setPhone(tester);
    var verifyCalls = 0;
    var resent = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: PasswordCodeScreen(
          email: 'hama@email.com',
          username: 'hama_smart',
          wasLoggedIn: true,
          validFor: const Duration(seconds: 2),
          sendEmail: (_) async => resent++,
          verifyCode: (email, code, {username}) async => verifyCalls++,
          updatePassword: (_) async {},
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('남은 시간 00:00'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '123456');
    await tester.pump();
    await tester.tap(find.text('확인'));
    await tester.pump();
    expect(find.textContaining('인증 시간이 지났어요'), findsOneWidget);
    expect(verifyCalls, 0);

    await tester.tap(find.text('인증번호 다시 받기'));
    await tester.pump();
    expect(resent, 1);
    expect(find.text('남은 시간 00:02'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('메일 링크로 들어오면 새 비밀번호 화면이 열려요', (tester) async {
    final changes = StreamController<AuthState>();
    addTearDown(changes.close);
    await tester.pumpWidget(MyApp(authChanges: changes.stream));
    final session = Session(
      accessToken: 'test-token',
      tokenType: 'bearer',
      user: const User(
        id: 'test-user',
        appMetadata: {},
        userMetadata: {},
        aud: 'authenticated',
        createdAt: '',
      ),
    );
    changes.add(AuthState(AuthChangeEvent.signedIn, session));
    await tester.pump();
    expect(find.byType(PasswordResetScreen), findsNothing);

    changes.add(AuthState(AuthChangeEvent.passwordRecovery, session));
    await tester.pumpAndSettle();
    expect(find.byType(PasswordResetScreen), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('앱 안 인증번호 흐름 중에는 링크 화면을 또 열지 않아요', (tester) async {
    final changes = StreamController<AuthState>();
    addTearDown(changes.close);
    await tester.pumpWidget(MyApp(authChanges: changes.stream));
    final session = Session(
      accessToken: 'test-token',
      tokenType: 'bearer',
      user: const User(
        id: 'test-user',
        appMetadata: {},
        userMetadata: {},
        aud: 'authenticated',
        createdAt: '',
      ),
    );
    AuthService.recoveryInApp = true;
    changes.add(AuthState(AuthChangeEvent.passwordRecovery, session));
    await tester.pumpAndSettle();
    expect(find.byType(PasswordResetScreen), findsNothing);

    // 흐름이 끝나면 다시 링크 화면이 열려요
    AuthService.recoveryInApp = false;
    changes.add(AuthState(AuthChangeEvent.passwordRecovery, session));
    await tester.pumpAndSettle();
    expect(find.byType(PasswordResetScreen), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });
}
