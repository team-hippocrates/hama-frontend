import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../services/auth_service.dart';
import '../../../services/email_check_service.dart';
import '../../../theme/app_text_styles.dart';
import '../../../theme/app_colors.dart';
import '../../../widgets/app_text_field.dart';
import '../../main_screen.dart';
import '../password_recovery_screen.dart';
import 'widgets/signup_step_layout.dart';

// 회원가입 단계 (피그마 순서 그대로)
enum _Step { email, password, name, nickname, birth }

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  _Step _step = _Step.email;
  bool _isLoading = false;

  final _email = TextEditingController();
  final _password = TextEditingController();
  final _passwordConfirm = TextEditingController();
  final _name = TextEditingController();
  final _nickname = TextEditingController();
  final _birth = TextEditingController();

  // "확인" 버튼을 눌러 통과했는지 (글자를 고치면 다시 false)
  bool _emailChecked = false;
  bool _emailChecking = false; // 서버에 물어보는 중
  String? _emailError;
  String _emailOkText = '사용할 수 있는 이메일이에요';

  bool _showPassword = false;
  bool _showPasswordConfirm = false;

  @override
  void dispose() {
    for (final c in [
      _email,
      _password,
      _passwordConfirm,
      _name,
      _nickname,
      _birth,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  // ── 단계 이동 ──
  void _back() {
    FocusScope.of(context).unfocus();
    if (_step == _Step.email) {
      Navigator.of(context).pop();
    } else {
      setState(() => _step = _Step.values[_step.index - 1]);
    }
  }

  void _goNext() {
    FocusScope.of(context).unfocus();
    setState(() => _step = _Step.values[_step.index + 1]);
  }

  // ── "확인" 버튼 ──
  // 형식 → 메일을 받을 수 있는 도메인인지 → 이미 계정이 있는지 차례로 봐요
  Future<void> _checkEmail() async {
    if (_emailChecking) return;
    final email = _email.text.trim();
    if (!EmailCheckService.hasValidFormat(email)) {
      setState(() {
        _emailChecked = false;
        _emailError = '올바르지 않은 이메일이에요';
      });
      return;
    }
    setState(() => _emailChecking = true);
    final result = await EmailCheckService.check(email);
    if (!mounted) return;
    // 확인하는 동안 글자를 고쳤으면 이 결과는 버려요
    if (_email.text.trim() != email) {
      setState(() => _emailChecking = false);
      return;
    }
    setState(() {
      _emailChecking = false;
      _emailChecked =
          result == EmailCheck.ok || result == EmailCheck.unverified;
      // 이미 있는 계정인지 확인하지 못했으면 "사용할 수 있다"고 하지 않아요
      _emailOkText = result == EmailCheck.ok
          ? '사용할 수 있는 이메일이에요'
          : '올바른 이메일 형식이에요';
      _emailError = switch (result) {
        EmailCheck.invalid => '올바르지 않은 이메일이에요',
        EmailCheck.badDomain => signupBadDomainMessage,
        EmailCheck.registered => '이미 계정이 있는 이메일이에요',
        EmailCheck.ok || EmailCheck.unverified => null,
      };
    });
  }

  // ── "다음으로" 버튼 ──
  void _onNext() {
    switch (_step) {
      case _Step.email:
        if (!_emailChecked) return _showMessage('이메일을 입력하고 확인을 눌러주세요.');
        _goNext();
      case _Step.password:
        if (_password.text.length < 8) {
          return _showMessage('비밀번호는 8자 이상으로 정해주세요.');
        }
        if (_password.text != _passwordConfirm.text) {
          return _showMessage('비밀번호가 서로 달라요.');
        }
        _goNext();
      case _Step.name:
        if (_name.text.trim().isEmpty) return _showMessage('이름을 입력해주세요.');
        _goNext();
      case _Step.nickname:
        final length = _nickname.text.trim().characters.length;
        if (length < 2 || length > 10) {
          return _showMessage('닉네임은 2-10자로 입력해주세요.');
        }
        _goNext();
      case _Step.birth:
        _submit();
    }
  }

  // "2000.01.01" → DateTime (올바르지 않으면 null)
  DateTime? _parseBirth() {
    final parts = _birth.text.split('.');
    if (parts.length != 3 || parts[0].length != 4) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    final date = DateTime(y, m, d);
    // 2월 30일처럼 없는 날짜면 다음 달로 넘어가 버려서 다시 비교해요
    if (date.year != y || date.month != m || date.day != d) return null;
    if (y < 1900 || date.isAfter(DateTime.now())) return null;
    return date;
  }

  Future<void> _submit() async {
    final birth = _parseBirth();
    if (birth == null) return _showMessage('생년월일을 2000.01.01 처럼 입력해주세요.');

    setState(() => _isLoading = true);
    try {
      final loggedIn = await AuthService.signUp(
        email: _email.text.trim(),
        password: _password.text,
        // 이메일의 @ 앞부분이 똑똑하마 아이디가 돼요
        username: _email.text.trim().split('@').first,
        name: _name.text.trim(),
        nickname: _nickname.text.trim(),
        birthDate: birth,
      );
      if (!mounted) return;
      if (loggedIn) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const MainScreen()),
          (_) => false,
        );
      } else {
        // 메일 인증이 켜져 있으면 메일로 온 6자리 인증번호를 넣어야 가입이 끝나요
        await openSignupCodeScreen(context, _email.text.trim());
      }
    } on AuthException catch (e) {
      debugPrint('회원가입 실패: ${e.message} / 코드: ${e.code} / 상태: ${e.statusCode}');
      if (e.code == 'user_already_exists' || e.code == 'email_exists') {
        _showMessage('이미 계정이 있는 이메일이에요.');
        setState(() {
          _step = _Step.email;
          _emailChecked = false;
          _emailError = '이미 계정이 있는 이메일이에요';
        });
      } else if (isMailSendFailure(e)) {
        // 가입은 취소돼요 (계정이 남지 않음) → 입력은 그대로 두고 다시 시도
        _showMessage(mailSendFailedMessage);
      } else if (classifySignupRejection(e) == SignupEmailRejection.temporary) {
        // 서버가 도메인을 잠깐 확인하지 못했어요 → 입력은 그대로 두고 다시 시도
        _showMessage(signupRetryMessage);
      } else if (classifySignupRejection(e) == SignupEmailRejection.domain) {
        // 서버 도메인 검증에서 거절 (없는 도메인) → 이메일 단계로
        _showMessage(signupBadDomainMessage);
        setState(() {
          _step = _Step.email;
          _emailChecked = false;
          _emailError = signupBadDomainMessage;
        });
      } else if (e.code == 'over_email_send_rate_limit' ||
          e.code == 'over_request_rate_limit') {
        // Supabase 기본 메일 서버는 1시간에 보낼 수 있는 인증 메일 수가 정해져 있어요
        _showMessage('가입 요청이 너무 많아요. 잠시 후 다시 시도해주세요.');
      } else if (e.code == 'weak_password') {
        _showMessage('비밀번호가 너무 쉬워요. 다른 비밀번호를 정해주세요.');
        setState(() => _step = _Step.password);
      } else {
        _showMessage('회원가입 중 문제가 생겼어요. 잠시 후 다시 시도해주세요.');
      }
    } catch (_) {
      _showMessage('회원가입 중 문제가 생겼어요. 인터넷 연결을 확인해주세요.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _step == _Step.email,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back(); // 안드로이드 뒤로 가기 → 이전 단계
      },
      child: switch (_step) {
        _Step.email => _layout(
          title: '반가워요!\n이메일을 작성해주세요',
          subtitle: '똑똑하마에서 사용할 아이디예요.',
          firstScreens: true,
          child: _checkField(
            label: '이메일',
            hint: 'hama@email.com',
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            checked: _emailChecked,
            error: _emailError,
            okText: _emailOkText,
            onCheck: _checkEmail,
            onChanged: () => setState(() {
              _emailChecked = false;
              _emailError = null;
            }),
          ),
        ),
        _Step.password => _layout(
          title: '사용할 비밀번호를\n정해주세요',
          subtitle: '8자 이상으로 정해주세요.',
          titleLineHeight: 35,
          titleLetterSpacing: 0,
          child: Column(
            children: [
              _passwordField(
                label: '비밀번호',
                first: true,
                controller: _password,
                visible: _showPassword,
                onToggle: () => setState(() => _showPassword = !_showPassword),
              ),
              const SizedBox(height: 18),
              _passwordField(
                label: '비밀번호 확인',
                controller: _passwordConfirm,
                visible: _showPasswordConfirm,
                onToggle: () => setState(
                  () => _showPasswordConfirm = !_showPasswordConfirm,
                ),
              ),
            ],
          ),
        ),
        _Step.name => _layout(
          title: '이름을 알려주세요',
          subtitle: '정확하게 작성해주세요',
          child: _field(label: '이름', hint: '홍길동', controller: _name),
        ),
        _Step.nickname => _layout(
          title: '똑똑하마에서 사용할\n닉네임을 정해주세요.',
          subtitle: '닉네임은 마이페이지에서 변경이 가능해요.',
          child: _field(
            label: '닉네임',
            hint: '2-10자로 입력해주세요.',
            controller: _nickname,
            maxLength: 10,
          ),
        ),
        _Step.birth => _layout(
          title: '${_nickname.text.trim()}님의\n생년월일을 알려주세요.',
          subtitle: '생년월일은 변경할 수 없어요.',
          nextText: _isLoading ? '가입 중...' : '다음으로',
          child: _field(
            label: '생년월일',
            hint: '2000.00.00',
            controller: _birth,
            keyboardType: TextInputType.number,
            inputFormatters: [_BirthDateFormatter()],
          ),
        ),
      },
    );
  }

  // ── 화면 조각들 ──
  Widget _layout({
    required String title,
    required String subtitle,
    required Widget child,
    bool firstScreens = false, // 이메일 화면은 줄높이·글꼴이 살짝 달라요
    double? titleLineHeight,
    double? titleLetterSpacing,
    String nextText = '다음으로',
  }) {
    return SignupStepLayout(
      key: ValueKey(_step),
      title: title,
      subtitle: subtitle,
      titleLineHeight: titleLineHeight ?? (firstScreens ? 37.5 : 35.1),
      titleLetterSpacing: titleLetterSpacing ?? (firstScreens ? 0 : -0.6),
      subtitleStyle: firstScreens
          ? AppTextStyles.noto(
              15,
              FontWeight.w500,
              color: AppColors.textSecondary,
            )
          : null,
      onBack: _back,
      onNext: _isLoading ? null : _onNext,
      nextText: nextText,
      child: child,
    );
  }

  // 라벨 + 입력칸 + 노란 확인 버튼 + 안내 문구 (이메일)
  Widget _checkField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required bool checked,
    required String? error,
    required String okText,
    required Future<void> Function() onCheck,
    required VoidCallback onChanged,
    TextInputType? keyboardType,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SignupFieldLabel(label),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: AppTextField(
                hint: hint,
                controller: controller,
                keyboardType: keyboardType,
                height: 52,
                autofocus: true,
                textInputAction: TextInputAction.next,
                // 엔터 → 확인까지 하고 통과하면 바로 다음 단계로
                onSubmitted: (_) async {
                  await onCheck();
                  if (_emailChecked) _onNext();
                },
                onChanged: (_) {
                  if (checked || error != null) onChanged();
                },
              ),
            ),
            const SizedBox(width: 8),
            SignupCheckButton(
              text: checked ? '완료' : (_emailChecking ? '확인 중' : '확인'),
              onPressed: onCheck,
            ),
          ],
        ),
        if (checked || error != null) ...[
          const SizedBox(height: 8),
          SignupHelperText(text: error ?? okText, isError: error != null),
        ],
      ],
    );
  }

  // 라벨 + 입력칸 (이름·닉네임·생년월일)
  Widget _field({
    required String label,
    required String hint,
    required TextEditingController controller,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    int? maxLength,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SignupFieldLabel(label),
        const SizedBox(height: 9),
        AppTextField(
          hint: hint,
          controller: controller,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          maxLength: maxLength,
          height: 54,
          horizontalPadding: 18,
          autofocus: true,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _onNext(), // 엔터 → 다음 단계
        ),
      ],
    );
  }

  // 라벨 + 비밀번호 입력칸 + 눈 아이콘
  Widget _passwordField({
    required String label,
    required TextEditingController controller,
    required bool visible,
    required VoidCallback onToggle,
    bool first = false, // 첫 칸: 엔터 → 아래 칸으로 / 둘째 칸: 엔터 → 다음 단계
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SignupFieldLabel(label),
        const SizedBox(height: 9),
        AppTextField(
          hint: '8자 이상 입력해주세요.',
          controller: controller,
          obscureText: !visible,
          autofocus: first,
          textInputAction: first ? TextInputAction.next : TextInputAction.done,
          onSubmitted: first ? null : (_) => _onNext(),
          height: 54,
          horizontalPadding: 18,
          suffix: GestureDetector(
            onTap: onToggle,
            child: SvgPicture.asset(
              'assets/icons/ic_eye.svg',
              width: 20,
              height: 13.64,
              colorFilter: visible
                  ? const ColorFilter.mode(AppColors.blueDeep, BlendMode.srcIn)
                  : null,
            ),
          ),
        ),
      ],
    );
  }
}

// 숫자만 입력하면 "2000.01.01" 모양으로 점을 찍어줘요
class _BirthDateFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final limited = digits.length > 8 ? digits.substring(0, 8) : digits;
    final buffer = StringBuffer();
    for (var i = 0; i < limited.length; i++) {
      if (i == 4 || i == 6) buffer.write('.');
      buffer.write(limited[i]);
    }
    final text = buffer.toString();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

// 가입 메일 인증번호 화면 (피그마 "비밀번호 찾기 - 인증번호"와 같은 모양)
// 맞으면 그 계정으로 로그인된 채 홈으로 가요
// 가입 마지막 단계, 그리고 인증을 안 끝낸 계정으로 로그인할 때 열어요
Future<void> openSignupCodeScreen(BuildContext context, String email) {
  return Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => PasswordCodeScreen.signup(
        email: email,
        sendEmail: AuthService.resendSignupCode,
        verifyCode: (email, code, {username}) =>
            AuthService.verifySignupCode(email, code),
        onVerified: (context) async {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('이메일 인증을 마쳤어요. 환영해요!')));
          await Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => const MainScreen()),
            (_) => false,
          );
        },
      ),
    ),
  );
}
