"""אייקון: קבלה שנקרעת לשניים על מפה משובצת. שימוש: python tools/icon.py"""
from pathlib import Path
from PIL import Image, ImageDraw
S = 2
W = 1024 * S
im = Image.new("RGB", (W, W), (176, 20, 66))
ov = Image.new("RGBA", (W, W), (0, 0, 0, 0))
d = ImageDraw.Draw(ov)
for p in range(0, 1024, 256):
    d.rectangle([p*S, 0, (p+128)*S, W], fill=(255, 255, 255, 34))
im.paste(ov, (0, 0), ov)
ov = Image.new("RGBA", (W, W), (0, 0, 0, 0))
d = ImageDraw.Draw(ov)
for p in range(0, 1024, 256):
    d.rectangle([0, p*S, W, (p+128)*S], fill=(255, 255, 255, 34))
im.paste(ov, (0, 0), ov)

def half(side):
    lay = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    tear = [(512 + (34 if i % 2 else -34), 170 + i * 76) for i in range(10)]
    edge = 232 if side < 0 else 792
    d.polygon([(x*S, y*S) for x, y in [(edge, 170)] + tear + [(edge, 854)]], fill=(255, 250, 240, 255))
    x0, x1 = (290, 440) if side < 0 else (584, 734)
    for y, col in ((290, (70, 40, 45)), (400, (70, 40, 45)), (510, (70, 40, 45))):
        d.rounded_rectangle([x0*S, y*S, x1*S, (y+48)*S], 24*S, fill=col)
    d.rounded_rectangle([x0*S, 660*S, x1*S, 764*S], 30*S, fill=(255, 196, 37))
    return lay.rotate(-6 * side, resample=Image.BICUBIC, center=(512*S, 854*S)), side * 34

for side in (-1, 1):
    lay, dx = half(side)
    im.paste(lay, (dx*S, 0), lay)
im.resize((1024, 1024), Image.LANCZOS).save(Path(__file__).resolve().parent.parent / "Assets.xcassets/AppIcon.appiconset/icon.png")
