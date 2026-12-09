import os
from PIL import Image, ImageDraw, ImageFont

OUT = r"E:\deepseek工作区\ios-app\resources"
os.makedirs(OUT, exist_ok=True)

BRAND_TOP = (63, 125, 255)
BRAND_BOT = (30, 79, 214)


def gradient(size):
    img = Image.new("RGB", (size, size))
    d = ImageDraw.Draw(img)
    for y in range(size):
        t = y / max(1, size - 1)
        r = int(BRAND_TOP[0] + (BRAND_BOT[0] - BRAND_TOP[0]) * t)
        g = int(BRAND_TOP[1] + (BRAND_BOT[1] - BRAND_TOP[1]) * t)
        b = int(BRAND_TOP[2] + (BRAND_BOT[2] - BRAND_TOP[2]) * t)
        d.line([(0, y), (size, y)], fill=(r, g, b))
    return img


def draw_glyph(img, text, ratio):
    size = img.size[0]
    font = ImageFont.truetype(r"C:\Windows\Fonts\msyh.ttc", int(size * ratio))
    d = ImageDraw.Draw(img)
    d.text((size / 2, size / 2), text, font=font, fill=(255, 255, 255), anchor="mm")
    return img


# 1024 icon, no alpha (App Store style)
icon = draw_glyph(gradient(1024), "填", 0.5)
icon.save(os.path.join(OUT, "icon.png"), "PNG")

# 2732 splash: brand background + glyph
splash = draw_glyph(gradient(2732), "添乘填报助手", 0.075)
splash.save(os.path.join(OUT, "splash.png"), "PNG")
print("ok", os.listdir(OUT))
