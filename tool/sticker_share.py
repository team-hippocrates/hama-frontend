"""보내기용 스티커 만들기 (200x200 정사각형, 바탕색 꽉 채움)

카카오톡은 앱에서 보낸 그림을 "사진"으로 보여 줘서 투명 배경이
저장한 파일은 흰색, PC에서 복사·붙여넣기 하면 검은색으로 보여요.
그래서 바탕까지 한 장으로 꽉 채워 어디서 보내도 똑같이 보이게 해요.
- 크기: 200x200 (카톡 채팅방에서 일반 이모티콘 정도)
- 바탕색: 피그마 스티커 카드(Sticker grid 956:2378)와 같은 노랑·하늘
- 앱 보관함 화면 속 스티커는 그대로예요

실행: python tool/sticker_share.py  (pillow 필요)
결과: assets/images/sticker_share_*.png
"""

import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
IMG = os.path.join(ROOT, "assets", "images")

SIZE = 200  # 카톡 채팅방에서 일반 이모티콘 정도 크기 (사용자 결정, 360은 너무 큼)
HAMA = 170  # 하마가 차지하는 긴 변 (둘레 여백 15)

YELLOW = (0xFF, 0xFD, 0xA4)  # AppColors.yellow
SKY = (0xE6, 0xF0, 0xF8)  # AppColors.blueLight
BACKGROUND = {
    "cookie": YELLOW,
    "heart": YELLOW,
    "confused": SKY,
    "sleepy": SKY,
}


def make(name):
    hama = Image.open(os.path.join(IMG, f"sticker_{name}.png")).convert("RGBA")
    hama = hama.crop(hama.getbbox())
    scale = min(HAMA / hama.width, HAMA / hama.height)
    hama = hama.resize((round(hama.width * scale), round(hama.height * scale)), Image.LANCZOS)
    out = Image.new("RGBA", (SIZE, SIZE), BACKGROUND[name] + (255,))
    out.alpha_composite(hama, ((SIZE - hama.width) // 2, (SIZE - hama.height) // 2))
    return out.convert("RGB")  # 투명 부분이 없어야 복사해도 검게 안 변해요


def main():
    for name in BACKGROUND:
        dst = os.path.join(IMG, f"sticker_share_{name}.png")
        make(name).save(dst, optimize=True)
        print(os.path.basename(dst))


if __name__ == "__main__":
    main()
