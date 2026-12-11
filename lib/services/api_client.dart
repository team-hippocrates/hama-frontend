import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

// 백엔드 서버 주소 (env.json 에 API_BASE_URL 을 넣으면 그걸 써요)
const _baseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://hama-backend-oaua.onrender.com',
);

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode, this.detail});

  final String message;
  final int? statusCode;
  final Object? detail; // 서버가 보낸 detail 원본 (객체로 올 때도 있어요)

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient._();

  // Render 무료 서버는 처음 깨어날 때 오래 걸려서 넉넉하게
  static const _timeout = Duration(seconds: 60);

  // 서버 요청에 쓰는 http 클라이언트 (테스트에서 바꿔 끼울 수 있어요)
  static http.Client client = http.Client();

  // 지금 로그인 토큰 / 토큰 새로 받기 (테스트에서 바꿔 끼울 수 있어요)
  static Future<String?> Function() tokenProvider = _supabaseToken;
  static Future<String?> Function() tokenRefresher = _supabaseRefresh;

  // 새로 고침 직후엔 저장된 토큰이 이미 만료돼 있을 수 있어요 → 먼저 갱신하고 보내요
  static Future<String?> _supabaseToken() async {
    final session = Supabase.instance.client.auth.currentSession;
    if (session == null) return null;
    if (session.isExpired) return _refreshToken();
    return session.accessToken;
  }

  static Future<String?> _supabaseRefresh() async {
    try {
      final res = await Supabase.instance.client.auth.refreshSession();
      return res.session?.accessToken;
    } catch (_) {
      return null;
    }
  }

  // 여러 요청이 동시에 갱신을 부탁해도 갱신은 한 번만 해요
  static Future<String?>? _refreshing;
  static Future<String?> _refreshToken() =>
      _refreshing ??= tokenRefresher().whenComplete(() => _refreshing = null);

  static Map<String, String> _headers(String? token) => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    if (token != null) 'Authorization': 'Bearer $token',
  };

  static Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('$_baseUrl$path').replace(queryParameters: query);

  static Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? query,
  }) async {
    final res = await _send((h) => client.get(_uri(path, query), headers: h));
    return _decode(res);
  }

  static Future<Map<String, dynamic>> post(String path, {Object? body}) async {
    final res = await _send(
      (h) => client.post(_uri(path), headers: h, body: jsonEncode(body)),
    );
    return _decode(res);
  }

  static Future<Map<String, dynamic>> patch(String path, {Object? body}) async {
    final res = await _send(
      (h) => client.patch(_uri(path), headers: h, body: jsonEncode(body)),
    );
    return _decode(res);
  }

  static Future<Map<String, dynamic>> put(String path, {Object? body}) async {
    final res = await _send(
      (h) => client.put(_uri(path), headers: h, body: jsonEncode(body)),
    );
    return _decode(res);
  }

  // 응답 본문이 없는 삭제 (204) 도 성공으로 봐요
  static Future<void> delete(String path) async {
    final res = await _send((h) => client.delete(_uri(path), headers: h));
    if (res.statusCode == 204 || res.bodyBytes.isEmpty) {
      if (res.statusCode >= 200 && res.statusCode < 300) return;
    }
    _decode(res);
  }

  // 401 이 오면 토큰을 한 번 새로 받고 같은 요청을 한 번만 다시 보내요
  static Future<http.Response> _send(
    Future<http.Response> Function(Map<String, String> headers) request,
  ) async {
    try {
      final token = await tokenProvider();
      final res = await request(_headers(token)).timeout(_timeout);
      if (res.statusCode != 401 || token == null) return res;

      final fresh = await _refreshToken();
      if (fresh == null || fresh == token) return res;
      return await request(_headers(fresh)).timeout(_timeout);
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException('서버에 연결하지 못했어요. 잠시 후 다시 시도해 주세요.');
    }
  }

  static Map<String, dynamic> _decode(http.Response res) {
    final text = utf8.decode(res.bodyBytes);
    final body = text.isEmpty ? null : jsonDecode(text);

    if (res.statusCode >= 200 && res.statusCode < 300) {
      if (body is Map<String, dynamic>) return body;
      throw ApiException('서버 응답 형식이 올바르지 않아요.');
    }

    if (res.statusCode == 401 || res.statusCode == 403) {
      throw ApiException('로그인이 필요해요. 다시 로그인해 주세요.', statusCode: res.statusCode);
    }
    final detail = body is Map ? body['detail'] : null;
    final message = switch (detail) {
      String text => text,
      {'message': String text} => text,
      _ => '요청에 실패했어요. (${res.statusCode})',
    };
    throw ApiException(message, statusCode: res.statusCode, detail: detail);
  }
}
