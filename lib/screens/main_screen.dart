import 'package:flutter/material.dart';
import '../services/user_service.dart';
import '../widgets/hama_bottom_nav.dart';
import 'home/home_screen.dart';
import 'quiz/quiz_screen.dart';
import 'shop/shop_screen.dart';
import 'mypage/mypage_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0; // 처음엔 홈(0번)

  final _screens = const [
    HomeScreen(),
    QuizScreen(),
    ShopScreen(),
    MyPageScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _refreshUser();
  }

  // 유저 정보·코인 다시 받아오기 (실패하면 아래에 안내 메시지)
  Future<void> _refreshUser() async {
    try {
      await UserService.refresh();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  void _onTabTap(int index) {
    setState(() => _currentIndex = index);
    // 홈·마이페이지로 올 때마다 코인을 새로 받아와요 (퀴즈로 코인을 얻었을 수 있어서)
    if (index == 0 || index == 3) _refreshUser();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _screens),
      bottomNavigationBar: HamaBottomNav(
        currentIndex: _currentIndex,
        onTap: _onTabTap,
      ),
    );
  }
}
