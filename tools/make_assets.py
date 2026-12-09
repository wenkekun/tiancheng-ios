# -*- coding: utf-8 -*-
"""生成 App 图标与 AccentColor 资源（在 Windows 上跑，需 Pillow）。

用法：
    E:\\deepseek工作区\\数智重机助手\\.venv\\Scripts\\python.exe tools\\make_assets.py
"""
import json
import os

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ASSETS = os.path.join(ROOT, "Resources", "Assets.xcassets")
ICONSET = os.path.join(ASSETS, "AppIcon.appiconset")

BLUE_TOP = (63, 125, 255)
BLUE_BOTTOM = (30, 79, 214)

# iOS 需要的全部尺寸（iPhone + App Store 图标）： (pt, scale)
SIZES = [
    (20, 2), (20, 3),
    (29, 2), (29, 3),
    (40, 2), (40, 3),
    (60, 2), (60, 3),
    (1024, 1),
]


def font(size):
    for name in ("msyhbd.ttc", "msyh.ttc", "simhei.ttf"):
        p = os.path.join(os.environ.get("WINDIR", r"C:\Windows"), "Fonts", name)
        if os.path.exists(p):
            return ImageFont.truetype(p, size)
    return ImageFont.load_default()


def make_master(px=1024):
    img = Image.new("RGB", (px, px), BLUE_TOP)
    d = ImageDraw.Draw(img)
    for y in range(px):
        t = y / max(1, px - 1)
        c = tuple(int(BLUE_TOP[i] + (BLUE_BOTTOM[i] - BLUE_TOP[i]) * t) for i in range(3))
        d.line([(0, y), (px, y)], fill=c)
    f = font(int(px * 0.52))
    d.text((px / 2, px * 0.5 + px * 0.02), "填", font=f, fill="white", anchor="mm")
    return img


def main():
    os.makedirs(ICONSET, exist_ok=True)
    # 先清掉旧文件，避免残留尺寸
    for old in os.listdir(ICONSET):
        os.remove(os.path.join(ICONSET, old))
    master = make_master(1024)
    images = []
    for pt, scale in SIZES:
        size = int(round(pt * scale))
        ptxt = ("%d" % pt) if float(pt).is_integer() else ("%s" % pt)
        name = "icon-%spt@%dx.png" % (ptxt, scale)
        master.resize((size, size), Image.LANCZOS).save(os.path.join(ICONSET, name))
        if size == 1024:
            idiom, sizestr, scale = "ios-marketing", "1024x1024", 1
        else:
            idiom, sizestr = "iphone", "%sx%s" % (ptxt, ptxt)
        images.append({"filename": name, "idiom": idiom, "scale": "%dx" % scale, "size": sizestr})
    contents = {"images": images, "info": {"author": "xcode", "version": 1}}
    with open(os.path.join(ICONSET, "Contents.json"), "w", encoding="utf-8") as f:
        json.dump(contents, f, ensure_ascii=False, indent=2)

    accent_dir = os.path.join(ASSETS, "AccentColor.colorset")
    os.makedirs(accent_dir, exist_ok=True)
    accent = {
        "colors": [{
            "color": {
                "color-space": "srgb",
                "components": {"alpha": "1.000", "blue": "0xED", "green": "0x6F", "red": "0x2F"},
            },
            "idiom": "universal",
        }],
        "info": {"author": "xcode", "version": 1},
    }
    with open(os.path.join(accent_dir, "Contents.json"), "w", encoding="utf-8") as f:
        json.dump(accent, f, ensure_ascii=False, indent=2)

    with open(os.path.join(ASSETS, "Contents.json"), "w", encoding="utf-8") as f:
        json.dump({"info": {"author": "xcode", "version": 1}}, f, indent=2)

    print("assets written ->", ASSETS)


if __name__ == "__main__":
    main()
