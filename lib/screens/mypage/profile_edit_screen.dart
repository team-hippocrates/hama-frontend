import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../main_screen.dart';
import '../../services/auth_service.dart';
import '../../services/user_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/sub_page_header.dart';
import '../auth/logout.dart';
import '../auth/password_recovery_screen.dart';

// 프로필 수정 (피그마 "마이페이지 - 프로필 수정")
// 닉네임·이름만 바꿀 수 있고, 아이디·생년월일은 잠겨 있어요
class ProfileEditScreen extends StatefulWidget {
  const ProfileEditScreen({super.key});

  static const nicknameMin = 2;
  static const nicknameMax = 10;

  // 닉네임 규칙: 앞뒤 공백 빼고 2~10자
  static bool isValidNickname(String text) {
    final length = text.trim().characters.length;
    return length >= nicknameMin && length <= nicknameMax;
  }

  @override
  State<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends State<ProfileEditScreen> {
  late final String _initialNickname;
  late final String _initialName;
  late final TextEditingController _nickname;
  late final TextEditingController _name;
  final _nicknameFocus = FocusNode();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _initialNickname = UserService.profile.value?.displayName ?? '';
    _initialName = AuthService.signupName ?? '';
    _nickname = TextEditingController(text: _initialNickname)
      ..addListener(_refresh);
    _name = TextEditingController(text: _initialName)..addListener(_refresh);
    _nicknameFocus.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    _nickname.dispose();
    _name.dispose();
    _nicknameFocus.dispose();
    super.dispose();
  }

  bool get _changed =>
      _nickname.text.trim() != _initialNickname ||
      _name.text.trim() != _initialName;

  bool get _canSave =>
      !_saving &&
      _changed &&
      ProfileEditScreen.isValidNickname(_nickname.text) &&
      _name.text.trim().isNotEmpty;

  void _showSnack(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _save() async {
    if (!_canSave) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      final nickname = _nickname.text.trim();
      await AuthService.updateProfile(
        nickname: nickname,
        name: _name.text.trim(),
      );
      // 홈·마이페이지 닉네임도 바로 바뀌어요
      final profile = UserService.profile.value;
      if (profile != null) {
        UserService.profile.value = profile.withPreferredNickname(nickname);
      }
      if (!mounted) return;
      // 화면을 닫은 뒤에도 마이페이지에서 보이게 먼저 잡아 둬요
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('프로필을 저장했어요')));
    } catch (_) {
      if (mounted) _showSnack('저장하지 못했어요. 잠시 후 다시 시도해 주세요.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String get _username =>
      AuthService.signupUsername ??
      (AuthService.currentEmail ?? '').split('@').first;

  String get _birthText {
    final d = AuthService.signupBirthDate;
    if (d == null) return '-';
    return '${d.year}.${d.month.toString().padLeft(2, '0')}.'
        '${d.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    // 피그마 기준 제목 줄은 위에서 65
    final top = math.max(65.0, MediaQuery.paddingOf(context).top + 12);
    final bottom = math.max(32.0, MediaQuery.paddingOf(context).bottom + 12);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(20, top, 20, 0),
                children: [
                  const SubPageHeader(title: '프로필 수정'),
                  const SizedBox(height: 17), // 제목 아래(95) ~ 사진 위(112)
                  _avatar(),
                  const SizedBox(height: 8),
                  Center(
                    child: GestureDetector(
                      onTap: () => MainScreen.openHamaCustomize(context),
                      child: Text(
                        '꾸민 하마로 프로필 바꾸기',
                        style: AppTextStyles.noto(
                          13,
                          FontWeight.w700,
                          color: AppColors.blueDeep,
                          lineHeight: 18,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24), // 문구 아래(244) ~ 폼 위(268)
                  _form(),
                  const SizedBox(height: 24),
                ],
              ),
            ),
            // 로그아웃 | 회원 탈퇴 + 저장하기 (아래 고정)
            Padding(
              padding: EdgeInsets.fromLTRB(20, 12, 20, bottom),
              child: Column(
                spacing: 22, // 링크 아래(734) ~ 버튼 위(756)
                children: [_accountLinks(), _saveButton()],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 노란 동그라미(104) 안 하마 + 오른쪽 아래 연필 버튼(34)
  Widget _avatar() {
    return Center(
      child: SizedBox(
        width: 109, // 연필 버튼이 동그라미 밖으로 5 나가요 (143+104=247, 버튼 218+34=252)
        height: 106, // 버튼 아래(184+34=218) - 사진 위(112)
        child: Stack(
          children: [
            Container(
              width: 104,
              height: 104,
              clipBehavior: Clip.antiAlias,
              decoration: const BoxDecoration(
                color: AppColors.yellow,
                shape: BoxShape.circle,
              ),
              child: Stack(
                children: [
                  Positioned(
                    left: 14.26,
                    top: 16,
                    width: 75.487,
                    height: 92,
                    // 마이페이지 하마와 같은 그림 (피그마 75.5x92, 비율 같음)
                    child: Image.asset(
                      'assets/images/hama_mypage.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 75, // 218 - 143
              top: 72, // 184 - 112
              child: GestureDetector(
                onTap: () => MainScreen.openHamaCustomize(context),
                child: Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.blue,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.background, width: 3),
                  ),
                  child: SvgPicture.asset(
                    'assets/icons/ic_pencil.svg',
                    width: 16,
                    height: 16,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _form() {
    final nicknameLength = _nickname.text.characters.length;
    final nicknameValid = ProfileEditScreen.isValidNickname(_nickname.text);
    // 닉네임 칸: 입력 중이면 파란 테두리, 규칙에 안 맞으면 빨간 테두리
    final nicknameBorder = !nicknameValid
        ? AppColors.danger
        : _nicknameFocus.hasFocus
        ? AppColors.blue
        : AppColors.inputBorder;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        _Field(
          label: '닉네임',
          helper: '닉네임은 2-10자로 입력해주세요.',
          helperColor: nicknameValid
              ? AppColors.textSecondary
              : AppColors.danger,
          child: _InputBox(
            borderColor: nicknameBorder,
            borderWidth: nicknameBorder == AppColors.inputBorder ? 1 : 1.5,
            child: Row(
              spacing: 8,
              children: [
                Expanded(
                  child: _input(
                    _nickname,
                    focusNode: _nicknameFocus,
                    maxLength: ProfileEditScreen.nicknameMax,
                  ),
                ),
                Text(
                  '$nicknameLength/${ProfileEditScreen.nicknameMax}',
                  style: AppTextStyles.noto(
                    13,
                    FontWeight.w500,
                    color: _hint,
                    lineHeight: 18,
                  ),
                ),
              ],
            ),
          ),
        ),
        _Field(
          label: '이름',
          child: _InputBox(child: _input(_name)),
        ),
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: _Field(label: '아이디', child: _LockedBox(_username)),
            ),
            Expanded(
              child: _Field(label: '생년월일', child: _LockedBox(_birthText)),
            ),
          ],
        ),
        Text(
          '아이디와 생년월일은 변경할 수 없어요',
          style: AppTextStyles.noto(
            12,
            FontWeight.w500,
            color: AppColors.textSecondary,
            lineHeight: 16,
          ),
        ),
        _passwordRow(),
      ],
    );
  }

  static const _hint = Color(0xFFA3ABB5); // "6/10", 잠긴 칸 아이콘

  Widget _input(
    TextEditingController controller, {
    FocusNode? focusNode,
    int? maxLength,
  }) {
    return TextField(
      controller: controller,
      focusNode: focusNode,
      maxLength: maxLength,
      textInputAction: TextInputAction.next,
      style: AppTextStyles.noto(16, FontWeight.w400, lineHeight: 22),
      decoration: const InputDecoration(
        isDense: true,
        counterText: '',
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        filled: false,
        contentPadding: EdgeInsets.zero,
      ),
    );
  }

  // 비밀번호 변경 (흰 줄, 열쇠 + 글자 + >)
  Widget _passwordRow() {
    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PasswordResetRequestScreen(
            initialEmail: AuthService.currentEmail ?? '',
          ),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 15, 14, 15),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: AppColors.inputBorder),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          spacing: 10,
          children: [
            SvgPicture.asset('assets/icons/ic_key.svg', width: 18, height: 18),
            Expanded(
              child: Text(
                '비밀번호 변경',
                style: AppTextStyles.noto(15, FontWeight.w700, lineHeight: 21),
              ),
            ),
            SvgPicture.asset(
              'assets/icons/ic_chevron_row.svg',
              width: 16,
              height: 16,
            ),
          ],
        ),
      ),
    );
  }

  // 로그아웃 | 회원 탈퇴
  Widget _accountLinks() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 10,
      children: [
        GestureDetector(
          onTap: () => logoutAndGoToLogin(context),
          child: Text(
            '로그아웃',
            style: AppTextStyles.noto(
              13,
              FontWeight.w500,
              color: AppColors.textSecondary,
              lineHeight: 18,
            ),
          ),
        ),
        Text(
          '|',
          style: AppTextStyles.noto(
            12,
            FontWeight.w400,
            color: const Color(0xFFD0CCC0),
            lineHeight: 18,
          ),
        ),
        GestureDetector(
          // TODO(백엔드): 회원 탈퇴 API가 생기면 연결
          onTap: () => _showSnack('회원 탈퇴는 준비 중이에요'),
          child: Text(
            '회원 탈퇴',
            style: AppTextStyles.noto(
              13,
              FontWeight.w500,
              color: _hint,
              lineHeight: 18,
            ),
          ),
        ),
      ],
    );
  }

  // 저장하기 (56 높이, 못 누를 땐 연한 하늘색)
  Widget _saveButton() {
    final enabled = _canSave;
    return GestureDetector(
      onTap: enabled ? _save : null,
      child: Container(
        height: 56,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: enabled ? AppColors.blue : AppColors.blueDisabled,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(
          _saving ? '저장 중...' : '저장하기',
          style: AppTextStyles.noto(
            17,
            FontWeight.w700,
            color: enabled ? AppColors.textOnButton : AppColors.textSecondary,
            lineHeight: 24,
          ),
        ),
      ),
    );
  }
}

// 라벨 + 칸 (+ 아래 안내 문구) — 사이 8
class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.child,
    this.helper,
    this.helperColor = AppColors.textSecondary,
  });

  final String label;
  final Widget child;
  final String? helper;
  final Color helperColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Text(
          label,
          style: AppTextStyles.noto(14, FontWeight.w700, lineHeight: 19),
        ),
        child,
        if (helper != null)
          Text(
            helper!,
            style: AppTextStyles.noto(
              12,
              FontWeight.w500,
              color: helperColor,
              lineHeight: 16,
            ),
          ),
      ],
    );
  }
}

// 흰 입력 칸 (52 높이, 둥글기 16)
class _InputBox extends StatelessWidget {
  const _InputBox({
    required this.child,
    this.borderColor = AppColors.inputBorder,
    this.borderWidth = 1,
  });

  final Widget child;
  final Color borderColor;
  final double borderWidth;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: borderColor, width: borderWidth),
        borderRadius: BorderRadius.circular(16),
      ),
      child: child,
    );
  }
}

// 회색 잠긴 칸 (아이디·생년월일) + 자물쇠
class _LockedBox extends StatelessWidget {
  const _LockedBox(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.chip,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        spacing: 8,
        children: [
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.noto(
                16,
                FontWeight.w400,
                color: const Color(0xFF8A929C),
                lineHeight: 22,
              ),
            ),
          ),
          SvgPicture.asset(
            'assets/icons/ic_lock_gray.svg',
            width: 16,
            height: 16,
          ),
        ],
      ),
    );
  }
}
