"""하마 장신구 레이어 만들기 (모자·안경·목 장식을 옷 입은 하마 위에 겹쳐 보여 주려고)

피그마 하마 그림은 "아이템 하나를 입은 하마" 통그림이라 겹칠 수 없어서,
장신구 하마 그림(hama_custom_*.png)에서 장신구만 오려 투명 PNG 로 저장하고
두 눈동자 위치(기준점)를 같이 적어 둬요. 앱은 옷 입은 하마(hama_outfit_*.png)의
눈 위치에 맞춰 크기·위치·기울기를 맞춰 얹어요.

실행: python tool/hama_layers.py  (pillow, numpy, scipy 필요)
결과: assets/images/hama_layer_*.png, lib/widgets/hama_layers.g.dart
진주 목걸이는 흰 티셔츠 위 흰 알이라 오려지지 않아서, 피그마 진주 그림(assets/icons/item_pearl.svg)을
원래 진주 하마 그림의 금장식 자리(눈 기준 아래 2.69배)에 맞춰 그려요
확인용: build/hama_layers_check.png
"""

import math
import os
import re
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
IMG = os.path.join(ROOT, "assets", "images")

# 왼눈 → 오른눈 평균 벡터 (한쪽 눈만 찾았을 때 다른 쪽을 채워요)
EYE_VEC = (90.5, -21.0)


def load(name):
    return np.array(Image.open(os.path.join(IMG, name)).convert("RGBA")).astype(int)


def blue(a):
    """하마 피부 (밝은 하늘색). 밀짚모자 띠 같은 진한 파랑은 빼요"""
    r, g, b, al = a[..., 0], a[..., 1], a[..., 2], a[..., 3]
    return (al > 60) & (b > r + 35) & (b > g) & (r > 60) & (g > 110)


def find_eyes(a):
    """눈동자(흰자에 둘러싸인 검은 점) 두 개의 중심 (왼쪽, 오른쪽)"""
    H, W = a.shape[:2]
    r, g, b, al = [a[..., i] for i in range(4)]
    dark = (al > 200) & (r < 70) & (g < 60) & (b < 75)
    white = (al > 200) & (r > 215) & (g > 215) & (b > 215)
    dark[int(H * 0.45):] = False
    lab, n = ndimage.label(dark)
    near_white = ndimage.binary_dilation(white, iterations=6)
    cands = []
    for i in range(1, n + 1):
        m = lab == i
        size = m.sum()
        if size < 60:
            continue
        ys, xs = np.where(m)
        h = ys.max() - ys.min() + 1
        w = xs.max() - xs.min() + 1
        if 0.5 < h / w < 2.2 and (near_white & m).sum() / size > 0.3:
            cands.append((size, xs.mean(), ys.mean()))
    cands = sorted(cands, reverse=True)[:2]
    cands = sorted(cands, key=lambda c: c[1])
    pts = [(c[1], c[2]) for c in cands]
    if len(pts) == 2 and pts[1][0] - pts[0][0] > 60:
        return pts
    if len(pts) >= 1:
        x, y = pts[-1] if len(pts) == 1 else pts[0]
        # 하나만 찾았으면 화면 오른쪽 눈(x 가 큰 쪽)인지 보고 반대쪽을 채워요
        if len(pts) == 1 and x > a.shape[1] * 0.5:
            return [(x - EYE_VEC[0], y - EYE_VEC[1]), (x, y)]
        return [(x, y), (x + EYE_VEC[0], y + EYE_VEC[1])]
    return None


def anchor(eyes):
    (x1, y1), (x2, y2) = eyes
    return dict(
        x=(x1 + x2) / 2,
        y=(y1 + y2) / 2,
        d=math.hypot(x2 - x1, y2 - y1),
        angle=math.atan2(y2 - y1, x2 - x1),
    )


def keep_largest(mask, count=1):
    lab, n = ndimage.label(mask)
    if n == 0:
        return mask
    sizes = ndimage.sum(mask, lab, range(1, n + 1))
    order = np.argsort(sizes)[::-1][:count]
    out = np.zeros_like(mask)
    for i in order:
        out |= lab == (i + 1)
    return out


def cut(a, mask):
    """mask 부분만 남기고 가장자리는 1px 부드럽게"""
    soft = ndimage.binary_dilation(mask, iterations=1) & (a[..., 3] > 0)
    out = a.copy()
    out[..., 3] = np.where(mask, a[..., 3], np.where(soft, a[..., 3] // 2, 0))
    return out


def hat_layer(a, an):
    H, W = a.shape[:2]
    r, g, b, al = [a[..., i] for i in range(4)]
    pink = (r > 150) & (b > 150) & (g < r - 15)  # 귀 안쪽
    # 모자 띠(진한 파랑 r70 g120 b200)는 남기고 머리 피부(밝은 하늘색 r140 g185 b230)만 빼요
    skin = (b > r + 35) & (r > 105) & (g > 150)
    m = (al > 40) & ~skin & ~pink
    # 눈썹 위쪽만 (눈 사이 거리의 0.55배 위)
    limit = int(an["y"] - an["d"] * 0.55)
    m[max(limit, 0):] = False
    return cut(a, keep_largest(m))


def glasses_layer(a, an):
    r, g, b, al = [a[..., i] for i in range(4)]
    m = (al > 40) & ~blue(a)
    box = np.zeros_like(m)
    d = an["d"]
    y0, y1 = int(an["y"] - d * 0.62), int(an["y"] + d * 0.5)
    x0, x1 = int(an["x"] - d * 1.05), int(an["x"] + d * 1.05)
    box[max(y0, 0):y1, max(x0, 0):x1] = True
    m &= box
    return cut(a, keep_largest(m, 3))


def neck_layer(a, an):
    r, g, b, al = [a[..., i] for i in range(4)]
    d = an["d"]
    box = np.zeros(a.shape[:2], bool)
    y0, y1 = int(an["y"] + d * 1.25), int(an["y"] + d * 2.55)
    x0, x1 = int(an["x"] - d * 1.35), int(an["x"] + d * 1.35)
    box[y0:y1, max(x0, 0):x1] = True
    white = (r > 200) & (g > 200) & (b > 200)
    gray = (abs(r - g) < 14) & (abs(g - b) < 14)
    m = (al > 60) & ~blue(a) & ~white & ~gray & box
    return cut(a, keep_largest(m))


def pearl_from_svg():
    """피그마 진주 그림(동그라미 9개 + 금장식)을 그려 레이어로 만들어요
    원래 진주 하마 그림(hama_custom_pearl.png)에서 금장식은 두 눈 가운데보다
    눈 사이 거리의 2.69배 아래, 0.02배 왼쪽에 있고, 목걸이 너비는 2.6배예요"""
    txt = open(os.path.join(ROOT, "assets", "icons", "item_pearl.svg"), encoding="utf-8").read()
    circles = []
    pat = r'd="M([\d.]+) ([\d.]+)C([\d.]+) ([\d.]+) ([\d.]+) ([\d.]+) ([\d.]+) ([\d.]+)C[^"]*" fill="([^"]+)"'
    for m in re.finditer(pat, txt):
        cx, x3, cy = float(m.group(1)), float(m.group(7)), float(m.group(8))
        circles.append((cx, cy, x3 - cx, m.group(9)))
    d = 200.0  # 레이어 기준 눈 사이 거리 (크게 그려 두고 앱에서 줄여요)
    s = d * 2.6 / 70
    pad = 4
    W, Hh = int(70 * s) + pad * 2, int(30 * s) + pad * 2
    k = 4  # 4배로 그리고 줄여서 가장자리를 부드럽게
    im = Image.new("RGBA", (W * k, Hh * k), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)
    for cx, cy, r, fill in circles:
        box = [(cx - r) * s * k + pad * k, (cy - r) * s * k + pad * k,
               (cx + r) * s * k + pad * k, (cy + r) * s * k + pad * k]
        if fill == "white":
            draw.ellipse(box, fill=(255, 255, 255, 255), outline=(0xC9, 0xC3, 0xB2, 255), width=round(1.2 * s * k))
        else:
            draw.ellipse(box, fill=(0xF2, 0xD2, 0x3C, 255))
    im = im.resize((W, Hh), Image.LANCZOS)
    # 금장식 중심 (35, 27) 기준으로 눈 기준점 위치를 거꾸로 계산
    gx, gy = 35 * s + pad, 27 * s + pad
    ax, ay = gx + 0.02 * d, gy - 2.69 * d
    return im, dict(x=ax, y=ay, d=d, angle=-0.225)  # 목걸이는 기울이지 않아요 (옷 그림 평균 기울기)


# 장신구 → (원본 그림, 종류)
LAYERS = {
    "magic_hat": ("hama_custom_magic_hat.png", "hat"),
    "straw_hat": ("hama_custom_straw_hat.png", "hat"),
    "crown": ("hama_custom_crown.png", "hat"),
    "round_glasses": ("hama_custom_round_glasses.png", "glasses"),
    "sunglasses": ("hama_custom_sunglasses.png", "glasses"),
    "heart_glasses": ("hama_custom_heart_glasses.png", "glasses"),
    "bowtie": ("hama_custom_bowtie.png", "neck"),
    "scarf": ("hama_custom_scarf.png", "neck"),
}

# 눈이 안경에 가려진 그림: 둥근 안경 그림과 하마 위치가 같아요 (x 만 조금 달라요)
SAME_AS = {
    "hama_custom_sunglasses.png": ("hama_custom_round_glasses.png", 6),
    "hama_custom_heart_glasses.png": ("hama_custom_round_glasses.png", 3),
}


def anchors_of(name, a):
    if name in SAME_AS:
        ref, dx = SAME_AS[name]
        e = find_eyes(load(ref))
        e = [(x + dx, y) for x, y in e]
    else:
        e = find_eyes(a)
    if e is None:
        sys.exit(f"눈을 못 찾았어요: {name}")
    return anchor(e)


def main():
    layers = {}
    for key, (src, kind) in list(LAYERS.items()) + [("pearl", (None, "pearl"))]:
        if kind == "pearl":
            img, an = pearl_from_svg()
            img.save(os.path.join(IMG, "hama_layer_pearl.png"), optimize=True)
            layers[key] = dict(
                asset="assets/images/hama_layer_pearl.png",
                w=img.width, h=img.height, ax=an["x"], ay=an["y"], d=an["d"], angle=an["angle"],
            )
            continue
        a = load(src)
        an = anchors_of(src, a)
        if kind == "hat":
            la = hat_layer(a, an)
        elif kind == "glasses":
            la = glasses_layer(a, an)
        else:
            la = neck_layer(a, an)
        img = Image.fromarray(la.astype("uint8"))
        bb = img.getbbox()
        img = img.crop(bb)
        img.save(os.path.join(IMG, f"hama_layer_{key}.png"), optimize=True)
        layers[key] = dict(
            asset=f"assets/images/hama_layer_{key}.png",
            w=img.width,
            h=img.height,
            ax=an["x"] - bb[0],
            ay=an["y"] - bb[1],
            d=an["d"],
            angle=an["angle"],
        )

    bases = {}
    for i in range(1, 16):
        name = f"hama_outfit_{i:02d}.png"
        a = load(name)
        an = anchors_of(name, a)
        bases[f"assets/images/{name}"] = dict(
            w=a.shape[1], h=a.shape[0], x=an["x"], y=an["y"], d=an["d"], angle=an["angle"]
        )

    # Dart 상수 파일
    lines = [
        "// 자동 생성: python tool/hama_layers.py (직접 고치지 마세요)",
        "// 장신구 레이어와 옷 입은 하마의 눈 기준점 (두 눈동자 가운데 x·y, 눈 사이 거리 d, 기울기 angle)",
        "part of 'hama_layers.dart';",
        "",
        "const _layers = <String, HamaLayer>{",
    ]
    for key, v in layers.items():
        lines.append(
            f"  '{key}': HamaLayer('{v['asset']}', Size({v['w']}, {v['h']}), "
            f"HamaAnchor({v['ax']:.1f}, {v['ay']:.1f}, {v['d']:.1f}, {v['angle']:.4f})),"
        )
    lines += ["};", "", "const _bases = <String, HamaBase>{"]
    for asset, v in bases.items():
        lines.append(
            f"  '{asset}': HamaBase(Size({v['w']}, {v['h']}), "
            f"HamaAnchor({v['x']:.1f}, {v['y']:.1f}, {v['d']:.1f}, {v['angle']:.4f})),"
        )
    lines += ["};", ""]
    with open(os.path.join(ROOT, "lib", "widgets", "hama_layers.g.dart"), "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines))

    # 확인용 그림: 옷 15개 × (모자·안경·목 장식 조합)
    combos = [
        ("crown", "round_glasses", "bowtie"),
        ("magic_hat", "sunglasses", "scarf"),
        ("straw_hat", "heart_glasses", "pearl"),
    ]
    cell_w, cell_h = 200, 300
    sheet = Image.new("RGBA", (cell_w * 15, cell_h * len(combos)), (240, 240, 240, 255))
    for col, (asset, base) in enumerate(bases.items()):
        for row, combo in enumerate(combos):
            canvas = compose(asset, base, [layers[k] for k in reversed(combo)])
            canvas.thumbnail((cell_w, cell_h))
            sheet.alpha_composite(canvas, (col * cell_w, row * cell_h))
    os.makedirs(os.path.join(ROOT, "build"), exist_ok=True)
    sheet.save(os.path.join(ROOT, "build", "hama_layers_check.png"))
    print("ok", len(layers), "layers,", len(bases), "bases")


def compose(asset, base, layers):
    """앱과 같은 계산으로 겹친 그림 (확인용). 목 장식 → 안경 → 모자 순서로 위에 얹어요"""
    top_pad = 160
    canvas = Image.new("RGBA", (base["w"], base["h"] + top_pad), (0, 0, 0, 0))
    canvas.alpha_composite(Image.open(os.path.join(ROOT, asset)).convert("RGBA"), (0, top_pad))
    for v in layers:
        img = Image.open(os.path.join(ROOT, v["asset"])).convert("RGBA")
        s = base["d"] / v["d"]
        rot = math.degrees(base["angle"] - v["angle"])
        img = img.resize((round(img.width * s), round(img.height * s)), Image.LANCZOS)
        ax, ay = v["ax"] * s, v["ay"] * s
        # 기준점을 중심으로 돌려요
        big = Image.new("RGBA", (img.width * 3, img.height * 3), (0, 0, 0, 0))
        big.paste(img, (img.width, img.height))
        big = big.rotate(-rot, center=(img.width + ax, img.height + ay), resample=Image.BICUBIC)
        paste(canvas, big, round(base["x"] - img.width - ax), round(base["y"] + top_pad - img.height - ay))
    return canvas


def paste(canvas, img, x, y):
    layer = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    layer.paste(img, (x, y), img)
    canvas.alpha_composite(layer)


if __name__ == "__main__":
    main()
