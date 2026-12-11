import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../services/auth_service.dart';
import '../../services/user_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/sub_page_header.dart';
import '../auth/logout.dart';
import '../auth/password_recovery_screen.dart';
import 'notification_settings_screen.dart';
import 'profile_edit_screen.dart';

// 마이페이지 → 설정 (피그마 "마이페이지 - 설정" 1186:2403)
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  // pubspec.yaml version 과 맞춰요
  static const appVersion = '1.0.0';

  static const _withdrawColor = Color(0xFFA3ABB5); // "회원 탈퇴" 글자

  void _push(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  // 공지사항·문의하기·약관은 아직 화면(피그마)과 주소가 없어요
  void _notReady(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('준비 중이에요')));
  }

  @override
  Widget build(BuildContext context) {
    // 피그마 기준 제목 줄은 위에서 65, 회원 탈퇴 글자 아래는 22
    final top = math.max(65.0, MediaQuery.paddingOf(context).top + 12);
    final bottom = math.max(22.0, MediaQuery.paddingOf(context).bottom + 8);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(20, top, 20, 24),
              children: [
                const SubPageHeader(title: '설정'),
                const SizedBox(height: 21), // 제목 아래(95) ~ 목록 위(116)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: [
                    const _Label('계정'),
                    _Group(
                      rows: [
                        _Row(
                          title: '프로필 수정',
                          onTap: () =>
                              _push(context, const ProfileEditScreen()),
                        ),
                        _Row(
                          title: '비밀번호 변경',
                          // 지금 로그인한 이메일로 비밀번호 재설정 메일을 보내는 화면
                          onTap: () => _push(
                            context,
                            PasswordResetRequestScreen(
                              initialEmail:
                                  UserService.profile.value?.email ?? '',
                              initialUsername: AuthService.signupUsername ?? '',
                            ),
                          ),
                        ),
                        ValueListenableBuilder(
                          valueListenable: UserService.profile,
                          builder: (context, profile, _) => _Row(
                            title: '연결된 이메일',
                            value: profile?.email ?? '',
                          ),
                        ),
                      ],
                    ),
                    const _Label('앱'),
                    _Group(
                      rows: [
                        _Row(
                          title: '알림 설정',
                          onTap: () => _push(
                            context,
                            const NotificationSettingsScreen(),
                          ),
                        ),
                        // TODO: 스토어 출시 후 최신 버전 확인 붙이기 (지금은 문구 고정)
                        const _Row(title: '앱 버전', value: '$appVersion 최신 버전'),
                      ],
                    ),
                    const _Label('고객 지원'),
                    _Group(
                      rows: [
                        _Row(title: '공지사항', onTap: () => _notReady(context)),
                        _Row(title: '문의하기', onTap: () => _notReady(context)),
                        _Row(
                          title: '이용약관 · 개인정보 처리방침',
                          onTap: () => _notReady(context),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, bottom),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16, // 버튼 아래(788) ~ 회원 탈퇴 위(804)
              children: [
                // 로그아웃 (흰 버튼 350x52)
                SizedBox(
                  height: 52,
                  child: OutlinedButton(
                    onPressed: () => confirmLogout(context),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AppColors.surface,
                      foregroundColor: AppColors.textPrimary,
                      side: const BorderSide(color: AppColors.inputBorder),
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    child: Text(
                      '로그아웃',
                      style: AppTextStyles.noto(
                        16,
                        FontWeight.w700,
                        lineHeight: 22,
                      ),
                    ),
                  ),
                ),
                Center(
                  child: GestureDetector(
                    onTap: () => confirmDeleteAccount(context),
                    child: Text(
                      '회원 탈퇴',
                      style:
                          AppTextStyles.noto(
                            13,
                            FontWeight.w500,
                            color: _withdrawColor,
                            lineHeight: 18,
                          ).copyWith(
                            decoration: TextDecoration.underline,
                            decorationColor: _withdrawColor,
                          ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// 묶음 이름 ("계정", "앱", "고객 지원")
class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
      child: Text(
        text,
        style: AppTextStyles.noto(
          13,
          FontWeight.w700,
          color: AppColors.textSecondary,
          lineHeight: 18,
        ),
      ),
    );
  }
}

// 흰 카드 (테두리, 둥글기 22, 위아래 4) + 줄 사이 구분선 (양옆 16 안쪽)
class _Group extends StatelessWidget {
  const _Group({required this.rows});

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 4),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0)
              Container(
                height: 1,
                margin: const EdgeInsets.symmetric(horizontal: 16),
                color: AppColors.border,
              ),
            rows[i],
          ],
        ],
      ),
    );
  }
}

// 한 줄 (글자 15 굵게 + 오른쪽 화살표 또는 회색 값)
class _Row extends StatelessWidget {
  const _Row({required this.title, this.value, this.onTap});

  final String title;
  final String? value; // 있으면 화살표 대신 오른쪽 글자
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final value = this.value;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        child: Row(
          spacing: 8,
          children: [
            Expanded(
              child: Text(
                title,
                style: AppTextStyles.noto(15, FontWeight.w700, lineHeight: 21),
              ),
            ),
            if (value != null)
              Text(
                value,
                style: AppTextStyles.noto(
                  13,
                  FontWeight.w500,
                  color: AppColors.textSecondary,
                  lineHeight: 18,
                ),
              )
            else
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
}
