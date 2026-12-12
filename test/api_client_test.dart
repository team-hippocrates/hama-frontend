import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_hama/services/api_client.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

void main() {
  late List<String?> sentTokens;
  late int refreshCount;

  setUp(() {
    sentTokens = [];
    refreshCount = 0;
  });

  // 서버는 'fresh' 토큰만 받아 줘요
  void useServer() {
    ApiClient.client = MockClient((req) async {
      final auth = req.headers['Authorization'];
      sentTokens.add(auth);
      if (auth == 'Bearer fresh') return _json({'ok': true});
      return _json({'detail': 'expired'}, 401);
    });
  }

  test('401 이 오면 토큰을 새로 받고 한 번만 다시 보내요', () async {
    useServer();
    ApiClient.tokenProvider = () async => 'old';
    ApiClient.tokenRefresher = () async {
      refreshCount++;
      return 'fresh';
    };

    final body = await ApiClient.get('/me');

    expect(body, {'ok': true});
    expect(sentTokens, ['Bearer old', 'Bearer fresh']);
    expect(refreshCount, 1);
  });

  test('갱신해도 안 되면 다시 보내지 않고 로그인 안내를 보여요', () async {
    useServer();
    ApiClient.tokenProvider = () async => 'old';
    ApiClient.tokenRefresher = () async {
      refreshCount++;
      return null;
    };

    await expectLater(
      ApiClient.get('/me'),
      throwsA(
        isA<ApiException>().having((e) => e.statusCode, 'statusCode', 401),
      ),
    );
    expect(sentTokens, ['Bearer old']);
  });

  test('로그인 안 한 요청은 갱신하지 않아요', () async {
    useServer();
    ApiClient.tokenProvider = () async => null;
    ApiClient.tokenRefresher = () async {
      refreshCount++;
      return 'fresh';
    };

    await expectLater(ApiClient.get('/me'), throwsA(isA<ApiException>()));
    expect(sentTokens, [null]);
    expect(refreshCount, 0);
  });

  test('동시에 401 이 여러 개 와도 갱신은 한 번만 해요', () async {
    useServer();
    final gate = Completer<String?>();
    ApiClient.tokenProvider = () async => 'old';
    ApiClient.tokenRefresher = () {
      refreshCount++;
      return gate.future;
    };

    final requests = [
      ApiClient.get('/a'),
      ApiClient.get('/b'),
      ApiClient.get('/c'),
    ];
    await pumpEventQueue();
    gate.complete('fresh');
    final results = await Future.wait(requests);

    expect(results, everyElement({'ok': true}));
    expect(refreshCount, 1);
  });

  test('조회가 서버 오류(500)면 한 번 더 시도해요', () async {
    ApiClient.retryDelay = Duration.zero;
    ApiClient.tokenProvider = () async => 'fresh';
    var calls = 0;
    ApiClient.client = MockClient((req) async {
      calls++;
      if (calls == 1) return _json({'detail': '복습 대상 조회 중 오류가 발생했습니다.'}, 500);
      return _json({'total': 0, 'reviews': []});
    });

    expect(await ApiClient.get('/reviews/due'), {'total': 0, 'reviews': []});
    expect(calls, 2);
  });

  test('다시 해도 실패하면 오류를 알려요 (두 번만 시도)', () async {
    ApiClient.retryDelay = Duration.zero;
    ApiClient.tokenProvider = () async => 'fresh';
    var calls = 0;
    ApiClient.client = MockClient((req) async {
      calls++;
      return _json({'detail': '복습 대상 조회 중 오류가 발생했습니다.'}, 500);
    });

    await expectLater(
      ApiClient.get('/reviews/due'),
      throwsA(isA<ApiException>()),
    );
    expect(calls, 2);
  });

  test('토큰 갱신이 멈추면 기다리지 않고 로그인 안내로 끝나요', () async {
    useServer();
    ApiClient.refreshTimeout = const Duration(milliseconds: 50);
    ApiClient.tokenProvider = () async => 'old';
    ApiClient.tokenRefresher = () => Completer<String?>().future; // 영영 안 끝나요

    await expectLater(
      ApiClient.get('/me'),
      throwsA(
        isA<ApiException>().having((e) => e.statusCode, 'statusCode', 401),
      ),
    );
    ApiClient.refreshTimeout = const Duration(seconds: 10);
  });
}
