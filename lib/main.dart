import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/password_recovery_screen.dart';
import 'screens/main_screen.dart';
import 'services/auth_service.dart';
import 'theme/app_theme.dart';

const _supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const _supabaseKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (_supabaseUrl.isEmpty || _supabaseKey.isEmpty) {
    throw Exception(
      'Supabase 키가 없어요. --dart-define-from-file=env.json 을 붙여서 실행해 주세요.',
    );
  }

  await Supabase.initialize(url: _supabaseUrl, publishableKey: _supabaseKey);
  runApp(
    MyApp(
      authChanges: AuthService.authChanges,
      initiallyLoggedIn: AuthService.isLoggedIn,
    ),
  );
}

class MyApp extends StatefulWidget {
  const MyApp({super.key, this.authChanges, this.initiallyLoggedIn = false});

  final Stream<AuthState>? authChanges;
  final bool initiallyLoggedIn;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final _navigator = GlobalKey<NavigatorState>();
  final _messages = GlobalKey<ScaffoldMessengerState>();
  StreamSubscription<AuthState>? _authSubscription;
  bool _recoveryOpen = false;

  @override
  void initState() {
    super.initState();
    _authSubscription = widget.authChanges?.listen(
      _onAuthChange,
      onError: (Object _) => _afterFrame(() {
        _messages.currentState?.showSnackBar(
          const SnackBar(content: Text('인증 링크를 열 수 없어요. 앱에서 다시 요청해 주세요.')),
        );
      }),
    );
  }

  @override
  void dispose() {
    unawaited(_authSubscription?.cancel());
    super.dispose();
  }

  void _afterFrame(VoidCallback action) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) action();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _onAuthChange(AuthState state) {
    final userId = state.session?.user.id;
    if (_recoveryOpen ||
        state.event != AuthChangeEvent.passwordRecovery ||
        userId == null) {
      return;
    }
    _recoveryOpen = true;
    _afterFrame(() async {
      final navigator = _navigator.currentState;
      if (navigator == null) {
        _recoveryOpen = false;
        return;
      }
      await navigator.pushAndRemoveUntil<void>(
        MaterialPageRoute(
          builder: (_) => PasswordResetScreen(
            updatePassword: (password) =>
                AuthService.updateRecoveredPassword(userId, password),
            onCompleted: () => _finishRecovery(updated: true),
            onCancel: () => _finishRecovery(updated: false),
          ),
        ),
        (_) => false,
      );
      _recoveryOpen = false;
    });
  }

  Future<void> _finishRecovery({required bool updated}) async {
    String? message = updated ? '비밀번호를 변경했어요. 새 비밀번호로 로그인해 주세요.' : null;
    try {
      if (updated) {
        await AuthService.signOutAfterPasswordReset();
      } else {
        await AuthService.signOut();
      }
    } catch (_) {
      if (AuthService.isLoggedIn) {
        _messages.currentState?.showSnackBar(
          const SnackBar(content: Text('세션을 정리하지 못했어요. 다시 시도해 주세요.')),
        );
        return;
      }
      if (updated) message = '비밀번호를 변경했어요. 다른 기기의 로그아웃 상태를 확인해 주세요.';
    }
    if (!mounted) return;
    _navigator.currentState?.pushAndRemoveUntil<void>(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
    if (message != null) {
      _messages.currentState?.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigator,
      scaffoldMessengerKey: _messages,
      title: '똑똑하마',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: widget.initiallyLoggedIn ? const MainScreen() : const LoginScreen(),
      builder: (context, child) {
        if (!kIsWeb) return child!; // 앱에서는 그대로

        return ColoredBox(
          color: const Color(0xFFE6F0F8), // 폰 바깥 배경색
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Container(
                width: 393,
                height: 852,
                margin: const EdgeInsets.all(16),
                clipBehavior: Clip.hardEdge,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(32),
                ),
                child: MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    size: const Size(393, 852),
                    padding: EdgeInsets.zero,
                  ),
                  child: child!,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
