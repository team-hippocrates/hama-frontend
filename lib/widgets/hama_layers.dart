import 'dart:math' as math;
import 'package:flutter/material.dart';

part 'hama_layers.g.dart';

// 옷 입은 하마 위에 모자·안경·목 장식을 겹쳐 그려요
// 장신구 레이어는 장신구 하마 그림에서 오려 낸 투명 PNG (tool/hama_layers.py 로 만들어요)
// 두 그림의 눈 위치(기준점)를 맞춰 크기·위치·기울기를 맞춰요

// 두 눈동자 가운데 (x, y), 눈 사이 거리 d, 기울기 angle (라디안) — 그림 픽셀 기준
class HamaAnchor {
  const HamaAnchor(this.x, this.y, this.d, this.angle);
  final double x;
  final double y;
  final double d;
  final double angle;
}

class HamaLayer {
  const HamaLayer(this.asset, this.size, this.anchor);
  final String asset;
  final Size size;
  final HamaAnchor anchor; // 레이어 그림 안에서의 기준점
}

class HamaBase {
  const HamaBase(this.size, this.anchor);
  final Size size;
  final HamaAnchor anchor;
}

class LayeredHama extends StatelessWidget {
  const LayeredHama({
    super.key,
    required this.base,
    this.layers = const [],
    this.width,
    this.height,
  });

  // 옷 입은 하마 그림 (assets/images/hama_outfit_XX.png)
  final String base;
  // 얹을 장신구 (아래부터: 목 장식 → 안경 → 모자)
  final List<String> layers;
  final double? width;
  final double? height;

  // 이 그림 위에 겹칠 수 있는지 (기준점이 있는 옷 그림만)
  static bool canLayer(String base) => _bases.containsKey(base);
  static bool hasLayer(String key) => _layers.containsKey(key);

  @override
  Widget build(BuildContext context) {
    final b = _bases[base];
    if (b == null) {
      return Image.asset(
        base,
        width: width,
        height: height,
        fit: BoxFit.contain,
      );
    }
    final placed = [
      for (final key in layers)
        if (_layers[key] case final l?) _place(b, l),
    ];
    // 모자가 머리 위로 나와도 잘리지 않게 전체(하마 + 장신구)를 상자에 맞춰요
    var bounds = Offset.zero & b.size;
    for (final p in placed) {
      bounds = bounds.expandToInclude(p.rect);
    }
    return SizedBox(
      width: width,
      height: height,
      child: LayoutBuilder(
        builder: (context, c) {
          final boxW = c.maxWidth.isFinite ? c.maxWidth : bounds.width;
          final boxH = c.maxHeight.isFinite ? c.maxHeight : bounds.height;
          final k = math.min(boxW / bounds.width, boxH / bounds.height);
          // 가운데 정렬 (BoxFit.contain 과 같아요)
          final ox = (boxW - bounds.width * k) / 2 - bounds.left * k;
          final oy = (boxH - bounds.height * k) / 2 - bounds.top * k;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: ox,
                top: oy,
                width: b.size.width * k,
                height: b.size.height * k,
                child: Image.asset(base, fit: BoxFit.fill),
              ),
              for (final p in placed)
                Positioned(
                  left: ox + p.rect.left * k,
                  top: oy + p.rect.top * k,
                  width: p.rect.width * k,
                  height: p.rect.height * k,
                  child: Transform.rotate(
                    angle: p.rotation,
                    alignment: Alignment.topLeft,
                    origin: p.pivot * k,
                    child: Image.asset(p.asset, fit: BoxFit.fill),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  static _Placed _place(HamaBase b, HamaLayer l) {
    final s = b.anchor.d / l.anchor.d;
    final pivot = Offset(l.anchor.x * s, l.anchor.y * s);
    final topLeft = Offset(b.anchor.x, b.anchor.y) - pivot;
    return _Placed(
      asset: l.asset,
      rect: topLeft & Size(l.size.width * s, l.size.height * s),
      pivot: pivot,
      rotation: b.anchor.angle - l.anchor.angle,
    );
  }
}

class _Placed {
  const _Placed({
    required this.asset,
    required this.rect,
    required this.pivot,
    required this.rotation,
  });
  final String asset;
  final Rect rect; // 하마 그림 픽셀 기준
  final Offset pivot; // 레이어 안 기준점 (돌리는 중심)
  final double rotation;
}
