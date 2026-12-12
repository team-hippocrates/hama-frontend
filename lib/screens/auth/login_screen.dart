import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../services/auth_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/primary_button.dart';
import '../main_screen.dart';
import 'password_recovery_screen.dart';
import 'signup/signup_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _passwordFocus = FocusNode();
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_isLoading) return; // 엔터를 여러 번 눌러도 한 번만
    FocusScope.of(context).unfocus(); // 키보드 내리기

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      _showMessage('이메일과 비밀번호를 입력해 주세요.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      await AuthService.signIn(email: email, password: password);
      if (!mounted) return;
      Navigator.of(
        context,
      ).pushReplacement(MaterialPageRoute(builder: (_) => const MainScreen()));
    } on AuthException catch (e) {
      debugPrint('로그인 실패: ${e.message} / 코드: ${e.code} / 상태: ${e.statusCode}');
      if (e.code == 'email_not_confirmed') {
        // 가입하고 메일 인증을 안 끝낸 계정 → 인증번호를 다시 보내고 입력 화면으로
        await _confirmEmail(email);
        return;
      }
      _showMessage('이메일 또는 비밀번호가 맞지 않아요.');
    } catch (_) {
      _showMessage('로그인 중 문제가 생겼어요. 인터넷 연결을 확인해 주세요.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _confirmEmail(String email) async {
    try {
      await AuthService.resendSignupCode(email);
    } on AuthException catch (e) {
      debugPrint('가입 인증번호 다시 보내기 실패: ${e.message}');
      // 너무 자주 보냈으면 이미 받은 인증번호로 넣을 수 있게 화면은 열어요
    }
    if (!mounted) return;
    _showMessage('이메일 인증을 아직 마치지 않았어요. 메일로 받은 인증번호를 넣어 주세요.');
    await openSignupCodeScreen(context, email);
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(), // 빈 곳 누르면 키보드 내리기
        child: SafeArea(
          bottom: false,
          child: Stack(
            children: [
              // 노란 아래 영역 + 입력 폼
              Positioned.fill(
                top: 243,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(28, 57, 28, 40),
                  decoration: const BoxDecoration(
                    color: AppColors.yellow,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(40),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('이메일', style: AppTextStyles.body),
                      const SizedBox(height: 8),
                      AppTextField(
                        hint: 'hama@email.com',
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        // 엔터 → 비밀번호 칸으로
                        textInputAction: TextInputAction.next,
                        onSubmitted: (_) => _passwordFocus.requestFocus(),
                      ),
                      const SizedBox(height: 18),
                      const Text('비밀번호', style: AppTextStyles.body),
                      const SizedBox(height: 8),
                      AppTextField(
                        hint: '비밀번호를 입력해 주세요',
                        controller: _passwordController,
                        focusNode: _passwordFocus,
                        obscureText: true,
                        // 엔터 → 로그인
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _login(),
                      ),
                      const Spacer(),
                      PrimaryButton(
                        text: _isLoading ? '로그인 중...' : '로그인',
                        onPressed: _isLoading ? null : _login,
                      ),
                      const SizedBox(height: 22),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          GestureDetector(
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const SignupScreen(),
                              ),
                            ),
                            child: const Text(
                              '회원가입',
                              style: AppTextStyles.link,
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 12,
                            margin: const EdgeInsets.symmetric(horizontal: 14),
                            color: AppColors.divider,
                          ),
                          GestureDetector(
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => PasswordResetRequestScreen(
                                  initialEmail: _emailController.text,
                                ),
                              ),
                            ),
                            child: const Text(
                              '비밀번호 찾기',
                              style: AppTextStyles.link,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              // 왼쪽 위 로고
              Positioned(
                top: 12,
                left: 20,
                child: Text(
                  '똑똑하마',
                  style: AppTextStyles.headline.copyWith(color: AppColors.blue),
                ),
              ),
              // 말풍선
              const Positioned(
                top: 104,
                left: 28,
                child: _SpeechBubble('로그인 부탁드립니다 !'),
              ),
              // 하마
              Positioned(
                top: 104,
                right: 36,
                child: Image.asset(
                  'assets/images/hama_bow.png',
                  width: 135,
                  height: 167,
                  fit: BoxFit.contain,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// 하마 옆 말풍선
class _SpeechBubble extends StatelessWidget {
  const _SpeechBubble(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(16),
          topRight: Radius.circular(16),
          bottomRight: Radius.circular(16),
          bottomLeft: Radius.circular(4),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x141E2A38),
            blurRadius: 8,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Text(
        text,
        style: AppTextStyles.body.copyWith(
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
