"""보내기용 스티커 만들기 (흰 테두리 + 옅은 그림자)

카카오톡 채팅방은 사진을 흰 칸 위에 보여 줘서 투명 배경이 흰색으로 보여요.
하마 둘레에 흰 테두리를 둘러 오려 붙인 스티커처럼 보이게 해요 (앱 화면 속 스티커는 그대로).

실행: python tool/sticker_share.py  (pillow, numpy, scipy 필요)
결과: assets/images/sticker_share_*.png
"""

import glob
import os

import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
IMG = os.path.join(ROOT, "assets", "images")

SCALE = 2  # 보낼 때 선명하게 2배로
BORDER = 0.045  # 테두리 두께 (긴 변 대비)
PAD = 0.08  # 테두리·그림자가 잘리지 않게 바깥 여백


def make(src):
    im = Image.open(src).convert("RGBA")
    im = im.resize((im.width * SCALE, im.height * SCALE), Image.LANCZOS)
    long_side = max(im.size)
    pad = round(long_side * PAD)
    canvas = Image.new("RGBA", (im.width + pad * 2, im.height + pad * 2), (0, 0, 0, 0))
    canvas.alpha_composite(im, (pad, pad))

    alpha = np.array(canvas)[..., 3] > 40
    border = round(long_side * BORDER)
    # 둥근 모양으로 넓혀요 (안쪽 구멍도 채워서 테두리가 매끈하게)
    yy, xx = np.mgrid[-border:border + 1, -border:border + 1]
    disk = xx * xx + yy * yy <= border * border
    outline = ndimage.binary_dilation(ndimage.binary_fill_holes(alpha), structure=disk)
    outline_img = Image.fromarray((outline * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(1.2))

    # 옅은 그림자 (아래로 살짝)
    shadow = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    shadow_alpha = outline_img.point(lambda v: v * 0.22).filter(ImageFilter.GaussianBlur(border * 0.6))
    shadow.putalpha(shadow_alpha)
    shadow = shadow.transform(
        shadow.size, Image.AFFINE, (1, 0, 0, 0, 1, -round(border * 0.35)), resample=Image.BILINEAR
    )

    white = Image.new("RGBA", canvas.size, (255, 255, 255, 0))
    white.putalpha(outline_img)

    out = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    out.alpha_composite(shadow)
    out.alpha_composite(white)
    out.alpha_composite(canvas)
    return out.crop(out.getbbox())


def main():
    for src in sorted(glob.glob(os.path.join(IMG, "sticker_*.png"))):
        name = os.path.basename(src)
        if name.startswith("sticker_share_"):
            continue
        dst = os.path.join(IMG, name.replace("sticker_", "sticker_share_", 1))
        make(src).save(dst, optimize=True)
        print(os.path.basename(dst))


if __name__ == "__main__":
    main()
