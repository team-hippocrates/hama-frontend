import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/confetti_burst.dart';

// 문제를 제출한 뒤 보여주는 결과 화면 (피그마 "정답이에요!" / "땡! 아쉬워요")
// 화면 위치 숫자는 피그마 390x844 프레임 기준이에요 (위쪽 상태바 영역 포함)
class QuizResultView extends StatelessWidget {
  const QuizResultView({
    super.key,
    required this.isCorrect,
    required this.question,
    required this.myAnswer,
    required this.correctAnswer,
    required this.explanation,
    required this.earnedCoins,
    required this.notice,
    required this.onExit,
    required this.onNext,
    required this.onRetry,
  });

  final bool isCorrect;
  final String question;
  final String myAnswer; // "B. 1446년", "O · 맞아요"
  final String? correctAnswer; // 오답일 땐 서버가 안 알려줘서 "? ? ?" 로 가려요
  final String? explanation;
  final int earnedCoins;
  final String notice; // 버튼 위 파란 안내줄
  final VoidCallback onExit; // 나가기
  final VoidCallback onNext; // 다음 문제 풀기 (정답)
  final VoidCallback onRetry; // 다시 풀어보기 (오답)

  static const _cardBorder = Color(0xFFEFECE3);
  static const _wrongBg = Color(0xFFFBECE8);
  static const _wrongText = Color(0xFF8A5048);

  @override
  Widget build(BuildContext context) {
    final bottomSafe = MediaQuery.paddingOf(context).bottom;
    final bottom = math.max(isCorrect ? 40.0 : 36.0, bottomSafe + 8);

    // 피그마(844 높이)보다 화면이 낮으면 위쪽 여백부터 줄이고,
    // 그래도 조금 넘치면 하마 그림·아래 여백까지 줄여 한 화면에 다 보이게 해요
    // (해설이 아주 길어 다 줄여도 넘칠 때만 화면 전체가 스크롤)
    return _FitOnScreen(
      maxShrink: isCorrect ? _correctMaxShrink : _wrongMaxShrink,
      baseShrink: (height) =>
          math.min(math.max(0.0, 844 - height), isCorrect ? 87.0 : 97.0),
      builder: (shrink, controller) => _page(bottom, shrink, controller),
    );
  }

  // 줄일 수 있는 높이: 위 여백 → 하마 그림 → 하마 아래 여백 순서
  static const _correctMaxShrink = 87.0 + 46 + 21;
  static const _wrongMaxShrink = 97.0 + 40 + 10;

  // 줄일 높이를 위 여백 / 하마 그림 / 하마 아래 여백으로 나눠요
  ({double top, double image, double gap}) _split(double shrink) {
    final topMax = isCorrect ? 87.0 : 97.0;
    final imageMax = isCorrect ? 46.0 : 40.0;
    final top = math.min(shrink, topMax);
    final image = math.min(shrink - top, imageMax);
    return (top: top, image: image, gap: shrink - top - image);
  }

  Widget _page(double bottom, double shrink, ScrollController controller) {
    final parts = _split(shrink);
    return DecoratedBox(
      decoration: isCorrect
          ? const BoxDecoration(color: AppColors.yellow)
          : const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFFE3EEF8),
                  Color(0xFFF3F6F4),
                  Color(0xFFFAF9F4),
                ],
                stops: [0, 0.45, 1],
              ),
            ),
      child: Stack(
        children: [
          // 배경 장식 (하마와 같이 위로 올라가요)
          // 폭죽: 피그마 그림(왼쪽 16, 위 60, 357x412)이 톡 튀어나오고
          // 하마(위 111, 높이 130) 가운데에서 색종이가 터져요
          if (isCorrect)
            Positioned.fill(
              child: LayoutBuilder(
                builder: (context, constraints) => ConfettiBurst(
                  origin: Offset(
                    constraints.maxWidth / 2,
                    176 - parts.top - parts.image / 2,
                  ),
                  decorationRect: Rect.fromLTWH(16, 60 - parts.top, 357, 412),
                  decoration: Image.asset(
                    'assets/images/deco_confetti.png',
                    width: 357,
                    height: 412,
                  ),
                ),
              ),
            )
          else ...[
            Positioned(
              left: 0,
              right: 0,
              top: 66 - parts.top - parts.image / 2,
              child: Center(
                child: SvgPicture.asset(
                  'assets/icons/hippo_glow.svg',
                  width: 176,
                  height: 176,
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 40 - parts.top,
              child: Center(
                child: Image.asset(
                  'assets/images/deco_drops.png',
                  width: 390,
                  height: 260,
                ),
              ),
            ),
          ],
          // 한 화면에 들어가면 스크롤 없음, 해설이 길어 넘칠 때만 화면 전체가 스크롤
          LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              controller: controller,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(20, 0, 20, bottom),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ...(isCorrect
                            ? _correctHero(parts)
                            : _wrongHero(parts)),
                        isCorrect ? _correctAnswerCard() : _wrongAnswerCard(),
                        const SizedBox(height: 14),
                        isCorrect ? _correctExplanation() : _wrongExplanation(),
                        const Spacer(),
                        const SizedBox(height: 20),
                        _notice(),
                        SizedBox(height: isCorrect ? 14 : 12),
                        _buttons(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── 위쪽 하마 + 제목 ──
  List<Widget> _correctHero(({double top, double image, double gap}) s) => [
    SizedBox(height: 111 - s.top),
    Center(
      child: Image.asset(
        'assets/images/hama_correct.png',
        width: 116 * (130 - s.image) / 130,
        height: 130 - s.image,
      ),
    ),
    const SizedBox(height: 10),
    Text(
      '정답이에요!',
      textAlign: TextAlign.center,
      style: AppTextStyles.jua(32, lineHeight: 30.8),
    ),
    const SizedBox(height: 7),
    Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 6,
      children: [
        Container(
          width: 18,
          height: 18,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.coin,
            shape: BoxShape.circle,
          ),
          child: Text(
            'C',
            style: AppTextStyles.noto(
              11,
              FontWeight.w700,
              color: AppColors.coinText,
            ),
          ),
        ),
        Text(
          '+$earnedCoins 코인 획득',
          style: const TextStyle(
            fontFamily: 'Pretendard',
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.blueDeep,
          ),
        ),
      ],
    ),
    SizedBox(height: 35 - s.gap),
  ];

  List<Widget> _wrongHero(({double top, double image, double gap}) s) => [
    SizedBox(height: 121 - s.top),
    Transform.translate(
      offset: const Offset(-3.5, 0),
      child: Center(
        child: Image.asset(
          'assets/images/hama_wrong.png',
          width: 181 * (116 - s.image) / 116,
          height: 116 - s.image,
        ),
      ),
    ),
    const SizedBox(height: 7),
    Text(
      '땡! 아쉬워요',
      textAlign: TextAlign.center,
      style: AppTextStyles.jua(32, lineHeight: 34),
    ),
    const SizedBox(height: 10),
    Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            SvgPicture.asset('assets/icons/ic_bulb.svg', width: 14, height: 14),
            Text(
              '해설만 먼저 보여드릴게요',
              style: AppTextStyles.noto(
                13,
                FontWeight.w500,
                color: AppColors.blueDeep,
                lineHeight: 18,
              ),
            ),
          ],
        ),
      ),
    ),
    SizedBox(height: 20 - s.gap),
  ];

  // ── 문제 + 내 답 / 정답 카드 ──
  BoxDecoration _card({bool shadow = false}) => BoxDecoration(
    color: AppColors.surface,
    border: Border.all(color: _cardBorder),
    borderRadius: BorderRadius.circular(24),
    boxShadow: shadow
        ? const [
            BoxShadow(
              color: Color(0x0D1F334D),
              blurRadius: 18,
              offset: Offset(0, 6),
            ),
          ]
        : null,
  );

  Widget _correctAnswerCard() {
    Widget box(String label, String value) => Expanded(
      child: Container(
        height: 63,
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
        decoration: BoxDecoration(
          color: AppColors.blueLight,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontFamily: 'Pretendard',
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.blueDeep,
              ),
            ),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.noto(16, FontWeight.w700),
            ),
          ],
        ),
      ),
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 19, 18, 20),
      decoration: _card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          _questionText(),
          Row(
            spacing: 6,
            children: [
              box('내 답', myAnswer),
              box('정답', correctAnswer ?? myAnswer),
            ],
          ),
        ],
      ),
    );
  }

  Widget _wrongAnswerCard() {
    Widget box({
      required Color color,
      required String icon,
      required String label,
      required Color labelColor,
      required Widget value,
    }) => Expanded(
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 11, 12, 12),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [
            Row(
              spacing: 4,
              children: [
                SvgPicture.asset(icon, width: 14, height: 14),
                Text(
                  label,
                  style: AppTextStyles.noto(
                    12,
                    FontWeight.w500,
                    color: labelColor,
                    lineHeight: 16,
                  ),
                ),
              ],
            ),
            value,
          ],
        ),
      ),
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(19, 18, 19, 19),
      decoration: _card(shadow: true),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          _questionText(),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                box(
                  color: _wrongBg,
                  icon: 'assets/icons/ic_wrong.svg',
                  label: '내 답',
                  labelColor: AppColors.danger,
                  value: Text(
                    myAnswer,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        AppTextStyles.noto(
                          16,
                          FontWeight.w700,
                          color: _wrongText,
                          lineHeight: 22,
                        ).copyWith(
                          decoration: TextDecoration.lineThrough,
                          decorationColor: _wrongText,
                        ),
                  ),
                ),
                box(
                  color: AppColors.blueLight,
                  icon: 'assets/icons/ic_lock.svg',
                  label: '정답',
                  labelColor: AppColors.blueDeep,
                  value: Text(
                    '? ? ?',
                    style: AppTextStyles.jua(
                      16,
                      color: AppColors.blueDeep,
                      lineHeight: 22,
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

  Widget _questionText() => Text(
    'Q. $question',
    style: AppTextStyles.noto(
      13,
      FontWeight.w700,
      color: AppColors.textSecondary,
      lineHeight: 18,
    ),
  );

  // ── 해설 카드 ──
  Widget _correctExplanation() => Container(
    padding: const EdgeInsets.fromLTRB(16, 19, 16, 15),
    decoration: _card(),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 15,
      children: [
        const Text(
          '해설',
          style: TextStyle(
            fontFamily: 'Pretendard',
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        _explanationText(
          explanation ?? '',
          AppTextStyles.noto(
            15,
            FontWeight.w500,
            color: AppColors.textCalendar,
            lineHeight: 24.75,
          ),
        ),
      ],
    ),
  );

  Widget _wrongExplanation() => Container(
    padding: const EdgeInsets.fromLTRB(19, 18, 19, 19),
    decoration: _card(shadow: true),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: AppColors.yellow,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            '💡 해설',
            style: AppTextStyles.noto(13, FontWeight.w700, lineHeight: 18),
          ),
        ),
        _explanationText(
          explanation ?? '',
          AppTextStyles.noto(
            14,
            FontWeight.w500,
            color: AppColors.textCalendar,
            lineHeight: 23,
          ),
        ),
      ],
    ),
  );

  Widget _explanationText(String text, TextStyle style) =>
      Text(text, style: style);

  // ── 버튼 위 파란 안내줄 ──
  Widget _notice() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    constraints: const BoxConstraints(minHeight: 39),
    decoration: BoxDecoration(
      color: AppColors.blueLight,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      spacing: 8,
      children: [
        SvgPicture.asset(
          isCorrect
              ? 'assets/icons/ic_clock_correct.svg'
              : 'assets/icons/ic_clock.svg',
          width: 16,
          height: 16,
        ),
        Expanded(
          child: Text(
            notice,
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
  );

  // ── 맨 아래 버튼 ──
  Widget _buttons() {
    if (isCorrect) {
      const style = TextStyle(
        fontFamily: 'Pretendard',
        fontSize: 16,
        fontWeight: FontWeight.w600,
      );
      return Row(
        spacing: 10,
        children: [
          Expanded(child: _whiteButton('다음 문제 풀기', style, onNext)),
          Expanded(child: _blueButton(const Text('나가기', style: style), onExit)),
        ],
      );
    }
    final style = AppTextStyles.noto(16, FontWeight.w700, lineHeight: 22);
    return Row(
      spacing: 10,
      children: [
        SizedBox(width: 124, child: _whiteButton('나가기', style, onExit)),
        Expanded(
          child: _blueButton(
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                SvgPicture.asset(
                  'assets/icons/ic_retry.svg',
                  width: 18,
                  height: 18,
                ),
                Text(
                  '다시 풀어보기',
                  style: style.copyWith(color: AppColors.textOnButton),
                ),
              ],
            ),
            onRetry,
          ),
        ),
      ],
    );
  }

  Widget _whiteButton(
    String text,
    TextStyle style,
    VoidCallback onTap,
  ) => SizedBox(
    height: 56,
    child: OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        side: const BorderSide(color: AppColors.inputBorder),
        padding: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      child: Text(text, style: style.copyWith(color: AppColors.textPrimary)),
    ),
  );

  Widget _blueButton(Widget child, VoidCallback onTap) => SizedBox(
    height: 56,
    child: FilledButton(
      onPressed: onTap,
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.blue,
        foregroundColor: AppColors.textOnButton,
        padding: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: AppColors.textOnButton),
        child: child,
      ),
    ),
  );
}

// 화면에 다 들어가는지 그려 본 뒤, 조금 넘치면 그만큼 더 줄여서 다시 그려요
class _FitOnScreen extends StatefulWidget {
  const _FitOnScreen({
    required this.maxShrink,
    required this.baseShrink,
    required this.builder,
  });

  final double maxShrink;
  final double Function(double height) baseShrink;
  final Widget Function(double shrink, ScrollController controller) builder;

  @override
  State<_FitOnScreen> createState() => _FitOnScreenState();
}

class _FitOnScreenState extends State<_FitOnScreen> {
  final _controller = ScrollController();
  double? _height;
  double _extra = 0; // 넘쳐서 더 줄인 높이

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _measure() {
    if (!mounted || !_controller.hasClients) return;
    final over = _controller.position.maxScrollExtent;
    final base = widget.baseShrink(_height ?? 0);
    final next = math.min(widget.maxShrink - base, _extra + over);
    if (over > 0.5 && next > _extra + 0.5) setState(() => _extra = next);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // 화면 높이가 바뀌면 처음부터 다시 맞춰요
        if (_height != constraints.maxHeight) {
          _height = constraints.maxHeight;
          _extra = 0;
        }
        WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
        final shrink = math.min(
          widget.maxShrink,
          widget.baseShrink(constraints.maxHeight) + _extra,
        );
        return widget.builder(shrink, _controller);
      },
    );
  }
}
