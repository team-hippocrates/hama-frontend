import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_hama/main.dart';
import 'package:smart_hama/screens/auth/password_recovery_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  testWidgets('recovery request validates email and confirms generically', (
    tester,
  ) async {
    String? requestedEmail;
    await tester.pumpWidget(
      MaterialApp(
        home: PasswordResetRequestScreen(
          sendEmail: (email) async => requestedEmail = email,
        ),
      ),
    );
    await tester.tap(find.text('재설정 링크 보내기'));
    await tester.pump();
    expect(find.text('올바른 이메일을 입력해 주세요.'), findsOneWidget);
    expect(requestedEmail, isNull);

    await tester.enterText(find.byType(TextField), '  test@example.org  ');
    await tester.tap(find.text('재설정 링크 보내기'));
    await tester.pumpAndSettle();
    expect(requestedEmail, 'test@example.org');
    expect(find.textContaining('등록된 이메일이라면'), findsOneWidget);
  });

  testWidgets('new password validates confirmation before saving', (
    tester,
  ) async {
    String? password;
    var completed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: PasswordResetScreen(
          updatePassword: (value) async => password = value,
          onCompleted: () async => completed = true,
          onCancel: () async {},
        ),
      ),
    );

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'test-password');
    await tester.enterText(fields.at(1), 'different');
    await tester.tap(find.text('비밀번호 저장'));
    await tester.pump();
    expect(find.text('비밀번호가 서로 달라요.'), findsOneWidget);
    expect(password, isNull);

    await tester.enterText(fields.at(1), 'test-password');
    await tester.tap(find.text('비밀번호 저장'));
    await tester.pumpAndSettle();
    expect(password, 'test-password');
    expect(completed, isTrue);
  });

  testWidgets('Supabase recovery event opens password entry', (tester) async {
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
}
