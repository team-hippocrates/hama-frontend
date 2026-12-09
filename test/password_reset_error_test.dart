import 'package:flutter_test/flutter_test.dart';
import 'package:smart_hama/screens/auth/password_recovery_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;

void main() {
  test('재설정 메일 오류 안내', () {
    expect(
      passwordResetErrorMessage(
        const AuthException('rate', statusCode: '429'),
      ),
      contains('너무 자주'),
    );
    expect(
      passwordResetErrorMessage(
        const AuthException('x', code: 'over_email_send_rate_limit'),
      ),
      contains('너무 자주'),
    );
    expect(
      passwordResetErrorMessage(Exception('net')),
      contains('잠시 후 다시'),
    );
  });
}
