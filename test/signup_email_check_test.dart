import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_hama/screens/auth/signup/signup_screen.dart';
import 'package:smart_hama/services/email_check_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  // 가짜 DNS: smart-hama.com 은 없는 도메인, 나머지는 메일 서버가 있어요
  // 가짜 DB: taken@gmail.com 은 이미 가입돼 있어요
  late List<String> asked;
  setUp(() {
    asked = [];
    EmailCheckService.client = MockClient((req) async {
      final domain = req.url.queryParameters['name']!;
      asked.add(domain);
      final body = domain == 'smart-hama.com'
          ? {'Status': 3}
          : {
              'Status': 0,
              'Answer': [
                {'type': 15, 'data': '10 mx.$domain.'},
              ],
            };
      return http.Response(jsonEncode(body), 200);
    });
    EmailCheckService.registeredChecker = (email) async =>
        email == 'taken@gmail.com' || email == 'demo@smart-hama.com';
  });

  test('형식이 틀리면 서버에 묻지 않고 올바르지 않은 이메일', () async {
    for (final email in ['hama', 'hama@', 'hama@gmail', 'ha ma@gmail.com']) {
      expect(await EmailCheckService.check(email), EmailCheck.invalid);
    }
    expect(asked, isEmpty);
  });

  test('메일 서버가 없는 도메인은 올바르지 않은 이메일', () async {
    expect(
      await EmailCheckService.check('test@smart-hama.com'),
      EmailCheck.badDomain,
    );
  });

  test('이미 가입된 이메일 / 새 이메일', () async {
    expect(
      await EmailCheckService.check(' Taken@Gmail.com '),
      EmailCheck.registered,
    );
    expect(await EmailCheckService.check('new@naver.com'), EmailCheck.ok);
  });

  test('DNS·DB 를 못 물어보면 막지 않아요 (마지막 가입 단계에서 다시 걸러져요)', () async {
    EmailCheckService.client = MockClient((_) async => throw Exception('끊김'));
    EmailCheckService.registeredChecker = (_) async => null;
    expect(
      await EmailCheckService.check('new@naver.com'),
      EmailCheck.unverified,
    );
  });

  testWidgets('가입 화면 확인 버튼: 틀린 형식·없는 도메인·이미 있는 계정·통과', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: SignupScreen()));

    Future<void> check(String email) async {
      await tester.enterText(find.byType(TextField), email);
      await tester.tap(find.text('확인'));
      await tester.pumpAndSettle();
    }

    await check('hama@gmail');
    expect(find.text('올바르지 않은 이메일이에요'), findsOneWidget);

    await check('test@smart-hama.com');
    expect(find.text('@ 뒤 이메일 주소를 확인해 주세요'), findsOneWidget);

    await check('taken@gmail.com');
    expect(find.text('이미 계정이 있는 이메일이에요'), findsOneWidget);

    await check('new@gmail.com');
    expect(find.text('사용할 수 있는 이메일이에요'), findsOneWidget);
    expect(find.text('완료'), findsOneWidget);
  });

  test('서버 거절 구분: 없는 도메인 / 잠깐 실패 / 그 외', () {
    expect(
      classifySignupRejection(
        const AuthException(
          'Email address domain is invalid',
          code: 'email_address_invalid',
        ),
      ),
      SignupEmailRejection.domain,
    );
    expect(
      classifySignupRejection(
        const AuthException(
          'Database error saving new user',
          statusCode: '500',
        ),
      ),
      SignupEmailRejection.domain,
    );
    expect(
      classifySignupRejection(
        const AuthException(
          'Failed to reach hook within maximum time',
          code: 'hook_timeout',
        ),
      ),
      SignupEmailRejection.temporary,
    );
    expect(
      classifySignupRejection(
        const AuthException('도메인을 일시적으로 확인하지 못했어요', statusCode: '503'),
      ),
      SignupEmailRejection.temporary,
    );
    expect(
      classifySignupRejection(
        const AuthException('Password should be longer', code: 'weak_password'),
      ),
      isNull,
    );
  });

  testWidgets('이미 있는 계정인지 확인 못 하면 "사용할 수 있는" 대신 형식만 맞다고 해요', (tester) async {
    EmailCheckService.registeredChecker = (_) async => null;
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: SignupScreen()));
    await tester.enterText(find.byType(TextField), 'someone@gmail.com');
    await tester.tap(find.text('확인'));
    await tester.pumpAndSettle();
    expect(find.text('사용할 수 있는 이메일이에요'), findsNothing);
    expect(find.text('올바른 이메일 형식이에요'), findsOneWidget);
  });

  test('없는 도메인이어도 이미 있는 계정이면 "이미 계정이 있다"가 먼저예요', () async {
    expect(
      await EmailCheckService.check('demo@smart-hama.com'),
      EmailCheck.registered,
    );
  });

  test('메일 서버가 인증 메일을 못 보내면 따로 알아봐요', () {
    const e = AuthException(
      '{"code":"unexpected_failure","message":"Error sending confirmation email"}',
      statusCode: '500',
    );
    expect(isMailSendFailure(e), isTrue);
    expect(classifySignupRejection(e), isNull);
    expect(
      isMailSendFailure(const AuthException('Password should be longer')),
      isFalse,
    );
  });
}
