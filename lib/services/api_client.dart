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

  static Map<String, String> get _headers {
    final token = Supabase.instance.client.auth.currentSession?.accessToken;
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  static Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('$_baseUrl$path').replace(queryParameters: query);

  static Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? query,
  }) async {
    final res = await _send(
      () => http.get(_uri(path, query), headers: _headers),
    );
    return _decode(res);
  }

  static Future<Map<String, dynamic>> post(String path, {Object? body}) async {
    final res = await _send(
      () => http.post(_uri(path), headers: _headers, body: jsonEncode(body)),
    );
    return _decode(res);
  }

  static Future<Map<String, dynamic>> patch(String path, {Object? body}) async {
    final res = await _send(
      () => http.patch(_uri(path), headers: _headers, body: jsonEncode(body)),
    );
    return _decode(res);
  }

  static Future<Map<String, dynamic>> put(String path, {Object? body}) async {
    final res = await _send(
      () => http.put(_uri(path), headers: _headers, body: jsonEncode(body)),
    );
    return _decode(res);
  }

  // 응답 본문이 없는 삭제 (204) 도 성공으로 봐요
  static Future<void> delete(String path) async {
    final res = await _send(() => http.delete(_uri(path), headers: _headers));
    if (res.statusCode == 204 || res.bodyBytes.isEmpty) {
      if (res.statusCode >= 200 && res.statusCode < 300) return;
    }
    _decode(res);
  }

  static Future<http.Response> _send(
    Future<http.Response> Function() request,
  ) async {
    try {
      return await request().timeout(_timeout);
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
