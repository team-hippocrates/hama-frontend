import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'auth/login_screen.dart';
import 'main_screen.dart';

// 스플래시 (피그마 "스플래시")
// 노란 배경에 하마·전구·"똑똑하마"를 잠깐 보여주고, 로그인 여부에 따라 홈/로그인으로 넘어가요
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  // 스플래시를 보여주는 시간
  static const duration = Duration(milliseconds: 1500);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _start();
  }

  // 그림을 다 불러온 뒤부터 1.5초를 세요 (처음 켤 때 하마 그림이 늦게 뜨지 않게)
  Future<void> _start() async {
    try {
      await Future.wait([
        precacheImage(const AssetImage('assets/images/hama_wave.png'), context),
        precacheImage(const AssetImage('assets/images/bulb.png'), context),
      ]).timeout(const Duration(seconds: 3));
    } catch (_) {
      // 그림을 못 불러와도 앱은 넘어가요
    }
    await Future.delayed(SplashScreen.duration);
    _goNext();
  }

  void _goNext() {
    if (!mounted) return;
    final next = AuthService.isLoggedIn
        ? const MainScreen()
        : const LoginScreen();
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, _, _) => next,
        transitionDuration: const Duration(milliseconds: 300),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // 피그마 390x844 화면에서 전구 위(266)부터 글자 아래(586.5)까지를 한 덩어리로 가운데에 둬요
    return Scaffold(
      backgroundColor: AppColors.yellow,
      body: Center(
        child: SizedBox(
          width: 390,
          height: 320.5,
          child: Stack(
            children: [
              // 하마 (209x212, 왼쪽 81 · 위 282)
              Positioned(
                left: 81,
                top: 16,
                child: Image.asset(
                  'assets/images/hama_wave.png',
                  width: 209,
                  height: 212,
                  fit: BoxFit.contain,
                ),
              ),
              // 전구 (57x59, 왼쪽 262 · 위 266)
              Positioned(
                left: 262,
                top: 0,
                child: Image.asset(
                  'assets/images/bulb.png',
                  width: 57,
                  height: 59,
                  fit: BoxFit.contain,
                ),
              ),
              // "똑똑하마" (Jua 56, 가운데 x 195.5 · y 558.5)
              Positioned(
                left: 195.5 - 257 / 2,
                top: 558.5 - 266 - 28,
                width: 257,
                height: 56,
                child: Text(
                  '똑똑하마',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.jua(
                    56,
                    color: AppColors.blue,
                    lineHeight: 56,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
