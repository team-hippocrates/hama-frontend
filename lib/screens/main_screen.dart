import 'package:flutter/material.dart';
import '../services/active_quiz_store.dart';
import '../services/attendance_service.dart';
import '../services/quiz_service.dart';
import '../services/review_service.dart';
import '../services/user_service.dart';
import '../widgets/hama_bottom_nav.dart';
import 'home/home_screen.dart';
import 'quiz/quiz_play_screen.dart';
import 'quiz/quiz_screen.dart';
import 'shop/shop_screen.dart';
import 'mypage/mypage_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  // 아래 탭 옮기기 (0 홈, 1 퀴즈, 2 샵, 3 마이페이지) — 탭 안 화면에서 불러요
  static void selectTab(BuildContext context, int index) {
    context.findAncestorStateOfType<_MainScreenState>()?._onTabTap(index);
  }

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
    // 앱을 켜거나 로그인하자마자 풀던 문제가 있으면 바로 띄워요
    WidgetsBinding.instance.addPostFrameCallback((_) => _resumeActiveQuiz());
  }

  Future<void> _resumeActiveQuiz() async {
    final active = await ActiveQuizStore.load();
    if (active == null || !mounted) return;
    try {
      final navigator = Navigator.of(context);
      // 진행 중인 문제가 있으면 서버가 그 문제를 그대로 돌려줘요
      final quiz = await QuizService.fetchNext(active.type);
      if (!mounted) return;
      await playQuizzes(
        navigator,
        quiz,
        type: active.type,
        difficulty: active.difficulty,
      );
      if (mounted) _refreshUser(); // 퀴즈로 코인을 얻었을 수 있어서
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  // 유저 정보·코인·출석 다시 받아오기 (실패하면 아래에 안내 메시지)
  Future<void> _refreshUser() async {
    try {
      await Future.wait([
        UserService.refresh(),
        AttendanceService.refresh(),
        ReviewService.refresh(),
      ]);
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
