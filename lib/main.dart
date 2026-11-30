import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'theme/app_theme.dart';
import 'screens/main_screen.dart';
import 'screens/auth/login_screen.dart'; // ← import 추가
import 'package:flutter/foundation.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '똑똑하마',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const LoginScreen(),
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
