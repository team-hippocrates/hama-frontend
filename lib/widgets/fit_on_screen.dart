import 'dart:math' as math;
import 'package:flutter/material.dart';

// 결과 화면·문제 화면이 같이 써요
// 화면에 다 들어가는지 그려 본 뒤, 조금 넘치면 그만큼 더 줄여서 다시 그려요
class FitOnScreen extends StatefulWidget {
  const FitOnScreen({
    super.key,
    required this.maxShrink,
    required this.baseShrink,
    required this.builder,
  });

  final double maxShrink;
  final double Function(double height) baseShrink;
  final Widget Function(double shrink, ScrollController controller) builder;

  @override
  State<FitOnScreen> createState() => _FitOnScreenState();
}

class _FitOnScreenState extends State<FitOnScreen> {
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
    // 아주 조금(소수점) 넘쳐도 스크롤이 생기니 1 더 줄여요
    final next = math.min(widget.maxShrink - base, _extra + over + 1);
    if (over > 0 && next > _extra + 0.01) setState(() => _extra = next);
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
