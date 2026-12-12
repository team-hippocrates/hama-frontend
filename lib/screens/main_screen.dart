import 'package:flutter/material.dart';
import '../models/quiz_options.dart';
import '../services/api_client.dart';
import '../services/attendance_service.dart';
import '../services/quiz_service.dart';
import '../services/review_service.dart';
import '../services/statistics_service.dart';
import '../services/wrong_note_service.dart';
import '../services/user_service.dart';
import '../widgets/hama_bottom_nav.dart';
import 'auth/logout.dart';
import 'home/home_screen.dart';
import 'quiz/quiz_play_screen.dart';
import 'quiz/quiz_screen.dart';
import 'shop/shop_screen.dart';
import 'mypage/mypage_screen.dart';
import '../services/equipped_hama_service.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  // 아래 탭 옮기기 (0 홈, 1 퀴즈, 2 샵, 3 마이페이지) — 탭 안 화면에서 불러요
  static void selectTab(BuildContext context, int index) {
    context.findAncestorStateOfType<_MainScreenState>()?._onTabTap(index);
  }

  // 위에 띄운 화면(프로필 수정 등)에서 샵 "하마 꾸미기"로 바로 가요
  static void openHamaCustomize(BuildContext context) {
    ShopScreen.tab.value = 1;
    Navigator.of(context).popUntil((route) => route.isFirst);
    _tabRequest.value = 2;
  }

  static final _tabRequest = ValueNotifier<int?>(null);

  // 홈 "이어서 풀기": 풀던 문제가 있으면 그 문제로, 없으면 퀴즈 탭으로 가요
  static Future<void> continueQuiz(BuildContext context) async {
    final state = context.findAncestorStateOfType<_MainScreenState>();
    if (state == null) return;
    final resumed = await state._resumeActiveQuiz();
    if (!resumed && state.mounted) state._onTabTap(1);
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
    MainScreen._tabRequest.addListener(_onTabRequest);
    _refreshUser();
    // 앱을 켜거나 로그인하자마자 풀던 문제가 있으면 바로 띄워요
    WidgetsBinding.instance.addPostFrameCallback((_) => _resumeActiveQuiz());
  }

  void _onTabRequest() {
    final index = MainScreen._tabRequest.value;
    if (index == null) return;
    MainScreen._tabRequest.value = null;
    _onTabTap(index);
  }

  @override
  void dispose() {
    MainScreen._tabRequest.removeListener(_onTabRequest);
    super.dispose();
  }

  bool _resuming = false; // 두 번 눌러도 한 번만 열리게

  // 풀던 문제가 있으면 그 문제 화면을 띄워요 (없으면 false)
  Future<bool> _resumeActiveQuiz() async {
    if (_resuming) return true;
    _resuming = true;
    try {
      final navigator = Navigator.of(context);
      // 서버에 진행 중인 문제가 있으면 그 문제로 (없으면 null)
      final quiz = await QuizService.fetchActive();
      if (quiz == null || !mounted) return false;
      await playQuizzes(
        navigator,
        quiz,
        type: QuizType.values.firstWhere(
          (t) => t.apiValue == quiz.type,
          orElse: () => QuizType.ox,
        ),
        difficulty: quiz.difficulty ?? QuizDifficulty.normal,
        // 분야를 골라 받은 문제면 다음 문제도 같은 분야·난이도로 (예전 문제는 조건 없이)
        categoryId: quiz.difficulty == null ? null : quiz.categoryId,
        from: '홈 이어서 풀기',
        messenger: ScaffoldMessenger.of(context),
      );
      if (mounted) _refreshUser(); // 퀴즈로 코인을 얻었을 수 있어서
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      _resuming = false;
    }
    return true;
  }

  // 유저 정보·코인·출석 다시 받아오기 (실패하면 아래에 안내 메시지)
  Future<void> _refreshUser() async {
    try {
      await Future.wait([
        UserService.refresh(),
        AttendanceService.refresh(),
        ReviewService.refresh(),
        EquippedHamaService.refresh(),
        WrongNoteService.load(),
        StatisticsService.refresh(),
      ]);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
      // 로그인이 풀렸으면(다른 곳에서 비밀번호를 바꿨을 때 등) 로그인 화면으로
      if (e is ApiException && e.statusCode == 401) {
        await logoutAndGoToLogin(context);
      }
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
