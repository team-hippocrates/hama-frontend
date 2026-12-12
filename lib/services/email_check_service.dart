import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

// 회원가입 첫 화면 "확인" 버튼에서 이메일을 미리 살펴봐요
enum EmailCheck {
  ok, // 가입할 수 있어요
  invalid, // 형식이 틀렸거나, 메일을 받을 수 없는 도메인이에요 (smart-hama.com 처럼 없는 주소)
  registered, // 이미 계정이 있어요
}

class EmailCheckService {
  EmailCheckService._();

  static final _format = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]{2,}$');

  // 테스트에서 바꿔 끼워요
  static http.Client client = http.Client();
  static Future<bool?> Function(String email) registeredChecker =
      _registeredInDb;

  static bool hasValidFormat(String email) => _format.hasMatch(email.trim());

  static Future<EmailCheck> check(String email) async {
    final value = email.trim().toLowerCase();
    if (!hasValidFormat(value)) return EmailCheck.invalid;
    final domain = value.split('@').last;
    final results = await Future.wait([
      domainAcceptsMail(domain),
      registeredChecker(value),
    ]);
    if (results[0] == false) return EmailCheck.invalid;
    if (results[1] == true) return EmailCheck.registered;
    return EmailCheck.ok;
  }

  // 그 도메인에 메일 서버(MX)가 있는지 (Cloudflare DNS 에 도메인 이름만 물어봐요)
  // 모르면(인터넷 문제 등) null → 막지 않아요
  static Future<bool?> domainAcceptsMail(String domain) async {
    try {
      final res = await client
          .get(
            Uri.https('cloudflare-dns.com', '/dns-query', {
              'name': domain,
              'type': 'MX',
            }),
            headers: {'accept': 'application/dns-json'},
          )
          .timeout(const Duration(seconds: 5));
      if (res.statusCode != 200) return null;
      final json = jsonDecode(res.body) as Map<String, dynamic>;
      final status = json['Status'] as int?;
      if (status == 3) return false; // 없는 도메인 (NXDOMAIN)
      if (status != 0) return null;
      final answers = (json['Answer'] as List?) ?? const [];
      // MX 기록(type 15)이 있어야 메일을 받을 수 있어요
      return answers.any((a) => a is Map && a['type'] == 15);
    } catch (e) {
      debugPrint('이메일 도메인 확인 실패: $e');
      return null;
    }
  }

  // 이미 가입된 이메일인지 (Supabase DB 함수 public.email_exists)
  // 함수가 아직 없거나 실패하면 null → 마지막 가입 단계에서 한 번 더 걸러져요
  static Future<bool?> _registeredInDb(String email) async {
    try {
      final result = await Supabase.instance.client
          .rpc('email_exists', params: {'p_email': email})
          .timeout(const Duration(seconds: 5));
      return result is bool ? result : null;
    } catch (e) {
      debugPrint('이메일 중복 확인 실패: $e');
      return null;
    }
  }
}
