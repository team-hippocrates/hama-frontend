import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

// 정답 화면 폭죽 애니메이션
// - 피그마 폭죽 그림(deco_confetti)은 마지막 모습 그대로 남고, 처음에 톡 튀어나와요
// - 하마 쪽에서 색종이가 터져서 떨어지다가 사라져요
// "동작 줄이기" 설정이면 움직이지 않고 그림만 보여줘요
class ConfettiBurst extends StatefulWidget {
  const ConfettiBurst({
    super.key,
    required this.origin,
    required this.decoration,
    required this.decorationRect,
  });

  final Offset origin; // 색종이가 터지는 곳 (이 위젯 안 좌표)
  final Widget decoration; // 피그마 폭죽 그림
  final Rect decorationRect; // 폭죽 그림 위치·크기

  @override
  State<ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<ConfettiBurst>
    with SingleTickerProviderStateMixin {
  static const _duration = Duration(milliseconds: 1800);

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _duration,
  );
  late final List<_Piece> _pieces = _makePieces();

  // 피그마 정답 화면 색 (진한 파랑·파랑·연한 파랑·흰색·코인 노랑)
  static const _colors = [
    AppColors.blueDeep,
    AppColors.blue,
    Color(0xFFC7DFF5),
    Colors.white,
    AppColors.coin,
  ];

  List<_Piece> _makePieces() {
    final random = math.Random();
    return List.generate(42, (i) {
      // 위쪽으로 부채꼴 (-165° ~ -15°)
      final angle = -math.pi * (0.08 + random.nextDouble() * 0.84);
      final speed = 260 + random.nextDouble() * 260;
      return _Piece(
        velocity: Offset(math.cos(angle), math.sin(angle)) * speed,
        size: Size(5 + random.nextDouble() * 6, 3 + random.nextDouble() * 3),
        color: _colors[i % _colors.length],
        spin: (random.nextDouble() - 0.5) * 14,
        delay: random.nextDouble() * 0.12,
      );
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else if (!_controller.isAnimating && _controller.value == 0) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rect = widget.decorationRect;
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final t = _controller.value;
          // 처음 0.45초 동안 폭죽 그림이 커지며 나타나요
          final pop = Curves.easeOutBack.transform((t / 0.25).clamp(0.0, 1.0));
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fromRect(
                rect: rect,
                child: Opacity(
                  opacity: (t / 0.15).clamp(0.0, 1.0),
                  child: Transform.scale(scale: 0.6 + 0.4 * pop, child: child),
                ),
              ),
              if (t < 1)
                Positioned.fill(
                  child: CustomPaint(
                    painter: _ConfettiPainter(
                      pieces: _pieces,
                      origin: widget.origin,
                      progress: t,
                      seconds: _duration.inMilliseconds / 1000,
                    ),
                  ),
                ),
            ],
          );
        },
        child: widget.decoration,
      ),
    );
  }
}

class _Piece {
  const _Piece({
    required this.velocity,
    required this.size,
    required this.color,
    required this.spin,
    required this.delay,
  });

  final Offset velocity; // 처음 속도 (px/초)
  final Size size;
  final Color color;
  final double spin; // 회전 속도 (라디안/초)
  final double delay; // 0~1 중 늦게 출발하는 정도
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter({
    required this.pieces,
    required this.origin,
    required this.progress,
    required this.seconds,
  });

  final List<_Piece> pieces;
  final Offset origin;
  final double progress;
  final double seconds;

  static const _gravity = 720.0; // px/초²
  static const _drag = 1.6; // 공기 저항

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (final piece in pieces) {
      final local = ((progress - piece.delay) / (1 - piece.delay));
      if (local <= 0) continue;
      final time = local * seconds;
      // 공기 저항으로 점점 느려지고, 중력으로 떨어져요
      final slow = (1 - math.exp(-_drag * time)) / _drag;
      final position =
          origin +
          piece.velocity * slow +
          Offset(0, 0.5 * _gravity * time * time * 0.35);
      final fade = local < 0.7 ? 1.0 : (1 - (local - 0.7) / 0.3);
      paint.color = piece.color.withValues(alpha: fade.clamp(0.0, 1.0));

      canvas
        ..save()
        ..translate(position.dx, position.dy)
        ..rotate(piece.spin * time)
        ..drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: piece.size.width,
              // 뒤집히는 느낌
              height: piece.size.height * math.cos(piece.spin * time * 0.7),
            ),
            const Radius.circular(1.5),
          ),
          paint,
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
