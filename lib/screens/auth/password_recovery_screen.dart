import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;

import '../../services/auth_service.dart';
import '../../services/email_check_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/primary_button.dart';
import 'logout.dart';
import 'signup/widgets/signup_step_layout.dart';

// 비밀번호 찾기·변경 (피그마 "비밀번호 찾기" 4단계)
// 정보 입력(1185:2367) → 인증번호(1185:2398) → 새 비밀번호(515:943) → 변경 완료(1185:2434)
// 인증번호는 Supabase "Reset Password" 메일의 {{ .Token }} 6자리예요

// 피그마 비밀번호 찾기 화면 공통 색
const _disabledButton = Color(0xFFC9DCEC);
const _disabledButtonText = Color(0xFF7F93A6);
const _codeBorder = Color(0xFFC9DCEC);

// 설명 문구 (Noto Sans KR Medium 15 / 22)
final _subtitleStyle = AppTextStyles.noto(
  15,
  FontWeight.w500,
  color: AppColors.textSecondary,
  lineHeight: 22,
);

// Supabase 오류를 알아볼 수 있는 안내로 바꿔요
String passwordResetErrorMessage(Object e) {
  if (e is AuthException) {
    final code = e.code ?? '';
    if (isMailSendFailure(e)) return mailSendFailedMessage;
    if (e.statusCode == '429' || code.contains('rate_limit')) {
      return '메일을 너무 자주 요청했어요. 잠시(최대 1시간) 후 다시 시도해 주세요.';
    }
    if (code == 'email_address_invalid' || code == 'validation_failed') {
      return '이 이메일로는 메일을 보낼 수 없어요. 이메일을 확인해 주세요.';
    }
  }
  return '요청을 처리하지 못했어요. 잠시 후 다시 시도해 주세요.';
}

// 인증번호 확인 오류 안내
String recoveryCodeErrorMessage(Object e) {
  if (e is RecoveryUsernameMismatch) {
    return '아이디와 이메일이 같은 계정이 아니에요. 다시 확인해 주세요.';
  }
  if (e is AuthException) {
    final code = e.code ?? '';
    if (code == 'otp_expired' || e.message.contains('expired')) {
      return '인증번호가 맞지 않거나 시간이 지났어요. 다시 확인해 주세요.';
    }
    if (e.statusCode == '429' || code.contains('rate_limit')) {
      return '너무 자주 시도했어요. 잠시 후 다시 시도해 주세요.';
    }
  }
  return '인증번호를 확인하지 못했어요. 잠시 후 다시 시도해 주세요.';
}

void _showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

// 라벨 (Noto Sans KR Bold 14 / 19)
Widget _label(String text) =>
    Text(text, style: AppTextStyles.noto(14, FontWeight.w700, lineHeight: 19));

typedef SendCode = Future<void> Function(String email);
typedef VerifyCode =
    Future<void> Function(String email, String code, {String? username});

// ── 1. 정보 입력 (피그마 "비밀번호 찾기 - 정보 입력") ──
// 로그인 화면 "비밀번호 찾기", 마이페이지 "비밀번호 변경"에서 열어요
class PasswordResetRequestScreen extends StatefulWidget {
  const PasswordResetRequestScreen({
    super.key,
    this.initialEmail = '',
    this.initialUsername = '',
    this.sendEmail = AuthService.sendPasswordResetEmail,
    this.verifyCode = AuthService.verifyRecoveryCode,
    this.updatePassword = AuthService.updatePassword,
    this.onFinished,
  });

  final String initialEmail;
  final String initialUsername;
  final SendCode sendEmail;
  final VerifyCode verifyCode;
  final Future<void> Function(String password) updatePassword;
  // 변경 완료 "로그인하러 가기" (없으면 로그아웃하고 로그인 화면으로)
  final Future<void> Function(BuildContext context)? onFinished;

  @override
  State<PasswordResetRequestScreen> createState() =>
      _PasswordResetRequestScreenState();
}

class _PasswordResetRequestScreenState
    extends State<PasswordResetRequestScreen> {
  late final _username = TextEditingController(text: widget.initialUsername);
  late final _email = TextEditingController(text: widget.initialEmail);
  late final bool _wasLoggedIn = _safeIsLoggedIn();
  bool _sending = false;

  static bool _safeIsLoggedIn() {
    try {
      return AuthService.isLoggedIn;
    } catch (_) {
      return false; // 테스트처럼 Supabase 가 없을 때
    }
  }

  @override
  void initState() {
    super.initState();
    _username.addListener(_refresh);
    _email.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    _username.dispose();
    _email.dispose();
    super.dispose();
  }

  bool get _filled =>
      _username.text.trim().isNotEmpty && _email.text.trim().isNotEmpty;

  Future<void> _send() async {
    if (_sending) return;
    final email = _email.text.trim();
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      _showMessage(context, '올바른 이메일을 입력해 주세요.');
      return;
    }
    setState(() => _sending = true);
    try {
      await widget.sendEmail(email);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PasswordCodeScreen(
            email: email,
            username: _username.text.trim(),
            wasLoggedIn: _wasLoggedIn,
            sendEmail: widget.sendEmail,
            verifyCode: widget.verifyCode,
            updatePassword: widget.updatePassword,
            onFinished: widget.onFinished,
          ),
        ),
      );
    } catch (e) {
      debugPrint('비밀번호 재설정 메일 실패: $e');
      if (mounted) _showMessage(context, passwordResetErrorMessage(e));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SignupStepLayout(
      title: '비밀번호를\n찾아볼게요',
      subtitle: '가입할 때 쓴 아이디와 이메일을 입력해 주세요.',
      titleLetterSpacing: 0,
      titleLineHeight: 35,
      subtitleStyle: _subtitleStyle,
      contentGap: 39,
      nextText: _sending ? '보내는 중…' : '인증번호 받기',
      onBack: () => Navigator.of(context).maybePop(),
      onNext: _filled && !_sending ? _send : null,
      disabledBackgroundColor: _disabledButton,
      disabledForegroundColor: _disabledButtonText,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('아이디'),
          const SizedBox(height: 9),
          AppTextField(
            hint: '아이디',
            controller: _username,
            height: 54,
            horizontalPadding: 19,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 8),
          _label('이메일'),
          const SizedBox(height: 9),
          AppTextField(
            hint: '이메일',
            controller: _email,
            height: 54,
            horizontalPadding: 19,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _filled ? _send() : null,
          ),
          const SizedBox(height: 20),
          // 파란 안내 상자
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              color: AppColors.blueLight,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              spacing: 8,
              children: [
                SvgPicture.asset(
                  'assets/icons/ic_info_blue.svg',
                  width: 16,
                  height: 16,
                ),
                Flexible(
                  child: Text(
                    '입력한 이메일로 6자리 인증번호를 보내드려요',
                    style: AppTextStyles.noto(
                      13,
                      FontWeight.w500,
                      color: AppColors.blueDeep,
                      lineHeight: 18,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          GestureDetector(
            // TODO: 아이디 찾기 화면이 생기면 연결 (피그마에 아직 없어요)
            onTap: () => _showMessage(
              context,
              '아이디 찾기는 준비 중이에요. 마이페이지 프로필에서 아이디를 확인할 수 있어요.',
            ),
            child: Text(
              '아이디가 기억나지 않나요?',
              style: AppTextStyles.noto(
                13,
                FontWeight.w500,
                color: AppColors.textSecondary,
                lineHeight: 18,
              ).copyWith(decoration: TextDecoration.underline),
            ),
          ),
        ],
      ),
    );
  }
}

// ── 2. 인증번호 (피그마 "비밀번호 찾기 - 인증번호") ──
class PasswordCodeScreen extends StatefulWidget {
  const PasswordCodeScreen({
    super.key,
    required this.email,
    required this.username,
    required this.wasLoggedIn,
    required this.sendEmail,
    required this.verifyCode,
    required this.updatePassword,
    this.onFinished,
    this.validFor = const Duration(minutes: 5),
    this.onVerified,
  });

  // 회원가입 메일 인증에서 써요: 인증번호가 맞으면 새 비밀번호 화면 대신 이걸 불러요
  const PasswordCodeScreen.signup({
    super.key,
    required this.email,
    required this.sendEmail,
    required this.verifyCode,
    required Future<void> Function(BuildContext context) this.onVerified,
    this.validFor = const Duration(minutes: 5),
  }) : username = '',
       wasLoggedIn = false,
       updatePassword = _noPassword,
       onFinished = null;

  static Future<void> _noPassword(String _) async {}

  final Future<void> Function(BuildContext context)? onVerified;
  final String email;
  final String username;
  final bool wasLoggedIn; // 로그인한 채로 시작했는지 (마이페이지 비밀번호 변경)
  final SendCode sendEmail;
  final VerifyCode verifyCode;
  final Future<void> Function(String password) updatePassword;
  final Future<void> Function(BuildContext context)? onFinished;
  final Duration validFor; // 남은 시간 (피그마 05:00)

  @override
  State<PasswordCodeScreen> createState() => _PasswordCodeScreenState();
}

class _PasswordCodeScreenState extends State<PasswordCodeScreen> {
  final _code = TextEditingController();
  final _focus = FocusNode();
  Timer? _timer;
  late Duration _left = widget.validFor;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _code.addListener(() => setState(() {}));
    _focus.addListener(() => setState(() {}));
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _left = widget.validFor;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() {
        _left -= const Duration(seconds: 1);
        if (_left <= Duration.zero) {
          _left = Duration.zero;
          t.cancel();
        }
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    _focus.dispose();
    super.dispose();
  }

  String get _timeText {
    final m = _left.inMinutes.toString().padLeft(2, '0');
    final s = (_left.inSeconds % 60).toString().padLeft(2, '0');
    return '남은 시간 $m:$s';
  }

  Future<void> _resend() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.sendEmail(widget.email);
      if (!mounted) return;
      _code.clear();
      _startTimer();
      _showMessage(context, '인증번호를 다시 보냈어요.');
    } catch (e) {
      if (mounted) _showMessage(context, passwordResetErrorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verify() async {
    if (_busy || _code.text.length != 6) return;
    if (_left == Duration.zero) {
      _showMessage(context, '인증 시간이 지났어요. 인증번호를 다시 받아 주세요.');
      return;
    }
    setState(() => _busy = true);
    try {
      await widget.verifyCode(
        widget.email,
        _code.text,
        username: widget.username,
      );
      if (!mounted) return;
      _timer?.cancel();
      if (widget.onVerified case final onVerified?) {
        await onVerified(context);
        return;
      }
      // 인증번호는 한 번만 쓸 수 있어서 이 화면 대신 새 비밀번호 화면으로 바꿔요
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => PasswordResetScreen(
            updatePassword: widget.updatePassword,
            onCompleted: () async {},
            onCancel: () async {},
            wasLoggedIn: widget.wasLoggedIn,
            onFinished: widget.onFinished,
          ),
        ),
      );
    } catch (e) {
      debugPrint('인증번호 확인 실패: $e');
      if (e is RecoveryUsernameMismatch && !widget.wasLoggedIn) {
        await _signOutQuietly();
      }
      AuthService.recoveryInApp = false;
      if (mounted) _showMessage(context, recoveryCodeErrorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _digit(int i) {
    final text = _code.text;
    final filled = i < text.length;
    final current = _focus.hasFocus && i == text.length;
    return Container(
      width: 50,
      height: 60,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: current
              ? AppColors.blue
              : filled
              ? _codeBorder
              : AppColors.inputBorder,
          width: current ? 2 : 1,
        ),
      ),
      child: filled
          ? Text(text[i], style: AppTextStyles.jua(28, lineHeight: 34))
          : current
          ? Container(width: 2, height: 28, color: AppColors.blue)
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final linkStyle = AppTextStyles.noto(
      13,
      FontWeight.w700,
      color: AppColors.blueDeep,
      lineHeight: 18,
    ).copyWith(decoration: TextDecoration.underline);

    return SignupStepLayout(
      title: '이메일로 받은\n인증번호를 입력해 주세요',
      subtitle: '${widget.email} 으로 보냈어요.',
      titleLetterSpacing: 0,
      titleLineHeight: 35,
      subtitleStyle: _subtitleStyle,
      contentGap: 49,
      nextText: '확인',
      onBack: () => Navigator.of(context).maybePop(),
      onNext: _code.text.length == 6 && !_busy ? _verify : null,
      disabledBackgroundColor: _disabledButton,
      disabledForegroundColor: _disabledButtonText,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 칸 6개 + 그 위에 보이지 않는 입력칸 (누르면 숫자 키보드)
          GestureDetector(
            onTap: () => _focus.requestFocus(),
            child: Stack(
              children: [
                Row(
                  spacing: 8,
                  children: [for (var i = 0; i < 6; i++) _digit(i)],
                ),
                Positioned.fill(
                  child: Opacity(
                    opacity: 0,
                    child: TextField(
                      controller: _code,
                      focusNode: _focus,
                      autofocus: true,
                      keyboardType: TextInputType.number,
                      showCursor: false,
                      enableInteractiveSelection: false,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(6),
                      ],
                      onSubmitted: (_) => _verify(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 20,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  spacing: 4,
                  children: [
                    SvgPicture.asset(
                      'assets/icons/ic_timer_red.svg',
                      width: 14,
                      height: 14,
                    ),
                    Text(
                      _timeText,
                      style: AppTextStyles.noto(
                        13,
                        FontWeight.w700,
                        color: AppColors.danger,
                        lineHeight: 18,
                      ),
                    ),
                  ],
                ),
                GestureDetector(
                  onTap: _resend,
                  child: Text('인증번호 다시 받기', style: linkStyle),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '메일이 안 왔다면 스팸함도 확인해 주세요.',
            style: AppTextStyles.noto(
              13,
              FontWeight.w500,
              color: AppColors.textSecondary,
              lineHeight: 18,
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _signOutQuietly() async {
  try {
    await AuthService.signOut();
  } catch (_) {}
}

// ── 3. 새 비밀번호 (피그마 "비밀번호 재설정" 515:943) ──
// 메일 링크로 열릴 때(main.dart)와 인증번호 확인 뒤에 같이 써요
class PasswordResetScreen extends StatefulWidget {
  const PasswordResetScreen({
    super.key,
    required this.updatePassword,
    required this.onCompleted,
    required this.onCancel,
    this.wasLoggedIn = true,
    this.onFinished,
    this.showDoneScreen = true,
  });

  final Future<void> Function(String password) updatePassword;
  final Future<void> Function() onCompleted; // 저장한 뒤 (완료 화면을 띄우기 전)
  final Future<void> Function() onCancel; // 뒤로 가기
  final bool wasLoggedIn;
  final Future<void> Function(BuildContext context)? onFinished;
  final bool showDoneScreen; // 저장 뒤 "비밀번호를 바꿨어요!" 화면

  @override
  State<PasswordResetScreen> createState() => _PasswordResetScreenState();
}

class _PasswordResetScreenState extends State<PasswordResetScreen> {
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _visible1 = false;
  bool _visible2 = false;
  bool _saving = false;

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
      _showMessage(context, validation);
      return;
    }

    setState(() => _saving = true);
    try {
      await widget.updatePassword(password);
      await widget.onCompleted();
      if (!mounted) return;
      if (widget.showDoneScreen) {
        await Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => PasswordChangedScreen(onGoLogin: widget.onFinished),
          ),
        );
      }
    } catch (e) {
      debugPrint('비밀번호 저장 실패: $e');
      if (mounted) {
        final weak = e is AuthException && e.code == 'weak_password';
        final same = e is AuthException && e.code == 'same_password';
        _showMessage(
          context,
          weak
              ? '비밀번호가 너무 쉬워요. 다른 비밀번호를 정해주세요.'
              : same
              ? '지금 쓰는 비밀번호와 달라야 해요.'
              : '비밀번호를 저장하지 못했어요. 잠시 후 다시 시도해 주세요.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _back() async {
    if (_saving) return;
    AuthService.recoveryInApp = false;
    // 로그아웃 상태에서 시작했으면 인증번호로 들어온 로그인을 풀어요
    if (!widget.wasLoggedIn) await _signOutQuietly();
    await widget.onCancel();
    if (mounted) Navigator.of(context).maybePop();
  }

  Widget _field({
    required String label,
    required TextEditingController controller,
    required bool visible,
    required VoidCallback onToggle,
    bool first = false,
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
          onSubmitted: first ? null : (_) => _save(),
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

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: SignupStepLayout(
        title: '비밀번호를\n잊으셨나요?',
        subtitle: '새 비밀번호를 정해주세요.',
        titleLetterSpacing: 0,
        titleLineHeight: 35,
        nextText: _saving ? '저장 중…' : '다음으로',
        onBack: _back,
        onNext: _saving ? null : _save,
        child: Column(
          spacing: 18,
          children: [
            _field(
              label: '새 비밀번호',
              controller: _password,
              visible: _visible1,
              onToggle: () => setState(() => _visible1 = !_visible1),
              first: true,
            ),
            _field(
              label: '새 비밀번호 확인',
              controller: _confirmation,
              visible: _visible2,
              onToggle: () => setState(() => _visible2 = !_visible2),
            ),
          ],
        ),
      ),
    );
  }
}

// ── 4. 변경 완료 (피그마 "비밀번호 찾기 - 변경 완료") ──
class PasswordChangedScreen extends StatelessWidget {
  const PasswordChangedScreen({super.key, this.onGoLogin});

  // 없으면 로그아웃하고 로그인 화면으로 (새 비밀번호로 다시 로그인)
  final Future<void> Function(BuildContext context)? onGoLogin;

  Future<void> _go(BuildContext context) async {
    AuthService.recoveryInApp = false;
    final go = onGoLogin;
    if (go != null) return go(context);
    await goToLoginAfterPasswordChange(context);
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _go(context);
      },
      child: Scaffold(
        backgroundColor: AppColors.yellow,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final center = constraints.maxWidth / 2;
            return Stack(
              children: [
                // 흰 동그라미 (220, 위 170)
                Positioned(
                  left: center - 110,
                  top: 170,
                  child: SvgPicture.asset(
                    'assets/icons/ic_circle_white80.svg',
                    width: 220,
                    height: 220,
                  ),
                ),
                // 하트 든 하마 (141x180, 위 190)
                Positioned(
                  left: center - 70.5 - 0.5,
                  top: 190,
                  child: Image.asset(
                    'assets/images/hama_password_changed.png',
                    width: 141,
                    height: 180,
                    fit: BoxFit.cover,
                  ),
                ),
                // 파란 체크 (44, 왼쪽 262 = 가운데 + 67)
                Positioned(
                  left: center + 67,
                  top: 190,
                  child: SvgPicture.asset(
                    'assets/icons/ic_check_badge.svg',
                    width: 44,
                    height: 44,
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  top: 420,
                  child: Text(
                    '비밀번호를 바꿨어요!',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.jua(28, lineHeight: 36),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  top: 466,
                  child: Text(
                    '새 비밀번호로 다시 로그인해 주세요.',
                    textAlign: TextAlign.center,
                    style: _subtitleStyle,
                  ),
                ),
                Positioned(
                  left: 24,
                  right: 24,
                  bottom: bottom > 0 ? bottom + 12 : 36,
                  child: PrimaryButton(
                    text: '로그인하러 가기',
                    onPressed: () => _go(context),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
