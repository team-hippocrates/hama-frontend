import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;

import '../../services/auth_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/primary_button.dart';

// Supabase 오류를 알아볼 수 있는 안내로 바꿔요
String passwordResetErrorMessage(Object e) {
  if (e is AuthException) {
    final code = e.code ?? '';
    if (e.statusCode == '429' || code.contains('rate_limit')) {
      return '메일을 너무 자주 요청했어요. 잠시(최대 1시간) 후 다시 시도해 주세요.';
    }
    if (code == 'email_address_invalid' || code == 'validation_failed') {
      return '이 이메일로는 메일을 보낼 수 없어요. 이메일을 확인해 주세요.';
    }
  }
  return '요청을 처리하지 못했어요. 잠시 후 다시 시도해 주세요.';
}

class PasswordResetRequestScreen extends StatefulWidget {
  const PasswordResetRequestScreen({
    super.key,
    this.initialEmail = '',
    this.sendEmail = AuthService.sendPasswordResetEmail,
  });

  final String initialEmail;
  final Future<void> Function(String) sendEmail;

  @override
  State<PasswordResetRequestScreen> createState() =>
      _PasswordResetRequestScreenState();
}

class _PasswordResetRequestScreenState
    extends State<PasswordResetRequestScreen> {
  late final _email = TextEditingController(text: widget.initialEmail);
  bool _sending = false;
  bool _sent = false;
  String? _message;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _sendEmail() async {
    if (_sending || _sent) return;
    final email = _email.text.trim();
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      setState(() => _message = '올바른 이메일을 입력해 주세요.');
      return;
    }

    setState(() {
      _sending = true;
      _message = null;
    });
    try {
      await widget.sendEmail(email);
      if (!mounted) return;
      setState(() {
        _sent = true;
        _message = '등록된 이메일이라면 재설정 링크가 전송됩니다. 이 기기와 브라우저에서 메일의 링크를 열어 주세요.';
      });
    } catch (e) {
      debugPrint('비밀번호 재설정 메일 실패: $e');
      if (mounted) setState(() => _message = passwordResetErrorMessage(e));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _RecoveryPage(
      title: '비밀번호 찾기',
      children: [
        const Text('가입한 이메일을 입력해 주세요.', style: AppTextStyles.body),
        const SizedBox(height: 16),
        AppTextField(
          hint: '이메일',
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _sendEmail(),
        ),
        if (_message != null) ...[
          const SizedBox(height: 12),
          Text(_message!, style: AppTextStyles.body),
        ],
        const SizedBox(height: 24),
        PrimaryButton(
          text: _sending ? '요청 중...' : '재설정 링크 보내기',
          onPressed: _sending || _sent ? null : _sendEmail,
        ),
      ],
    );
  }
}

class PasswordResetScreen extends StatefulWidget {
  const PasswordResetScreen({
    super.key,
    required this.updatePassword,
    required this.onCompleted,
    required this.onCancel,
  });

  final Future<void> Function(String password) updatePassword;
  final Future<void> Function() onCompleted;
  final Future<void> Function() onCancel;

  @override
  State<PasswordResetScreen> createState() => _PasswordResetScreenState();
}

class _PasswordResetScreenState extends State<PasswordResetScreen> {
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _saving = false;
  String? _message;

  @override
  void dispose() {
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final password = _password.text;
    final validation = password.characters.length < 8
        ? '비밀번호는 8자 이상으로 정해주세요.'
        : password != _confirmation.text
        ? '비밀번호가 서로 달라요.'
        : null;
    if (validation != null) {
      setState(() => _message = validation);
      return;
    }

    setState(() {
      _saving = true;
      _message = null;
    });
    try {
      await widget.updatePassword(password);
      if (mounted) await widget.onCompleted();
    } catch (_) {
      if (mounted) {
        setState(
          () => _message = '비밀번호를 저장하지 못했어요. 다른 비밀번호로 시도하거나 새 링크를 요청해 주세요.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _cancel() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await widget.onCancel();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _RecoveryPage(
      title: '새 비밀번호 설정',
      children: [
        AppTextField(
          hint: '새 비밀번호 (8자 이상)',
          controller: _password,
          obscureText: true,
        ),
        const SizedBox(height: 12),
        AppTextField(
          hint: '새 비밀번호 확인',
          controller: _confirmation,
          obscureText: true,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _save(),
        ),
        if (_message != null) ...[
          const SizedBox(height: 12),
          Text(_message!, style: AppTextStyles.body),
        ],
        const SizedBox(height: 24),
        PrimaryButton(
          text: _saving ? '저장 중...' : '비밀번호 저장',
          onPressed: _saving ? null : _save,
        ),
        TextButton(
          onPressed: _saving ? null : _cancel,
          child: const Text('취소하고 로그인으로 돌아가기'),
        ),
      ],
    );
  }
}

class _RecoveryPage extends StatelessWidget {
  const _RecoveryPage({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.yellow,
      appBar: AppBar(title: Text(title), backgroundColor: AppColors.yellow),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(24), children: children),
      ),
    );
  }
}
