"""Draws assets/ui/icons/icon_bandage.png (64x64, transparent): a rolled linen bandage with a red-brown stain
and a knotted tie. Project-original. Run: python3 tools/make_icon_bandage.py"""
from PIL import Image, ImageDraw
S = 8  # supersample
im = Image.new("RGBA", (64 * S, 64 * S), (0, 0, 0, 0))
d = ImageDraw.Draw(im)
def r(x0, y0, x1, y1): return [x0 * S, y0 * S, x1 * S, y1 * S]
OUT = (30, 20, 14, 255)
# loose tail
d.polygon([(34 * S, 40 * S), (58 * S, 46 * S), (56 * S, 54 * S), (32 * S, 50 * S)], fill=OUT)
d.polygon([(35 * S, 41.5 * S), (55 * S, 47 * S), (54 * S, 52 * S), (34 * S, 48.5 * S)], fill=(214, 200, 168, 255))
d.line([(38 * S, 44 * S), (53 * S, 49 * S)], fill=(176, 160, 128, 255), width=int(1.2 * S))
# roll body
d.ellipse(r(6, 12, 44, 50), fill=OUT)
d.ellipse(r(8, 14, 42, 48), fill=(226, 212, 180, 255))
for i, (a, c) in enumerate([(10, (200, 184, 150, 255)), (15, (214, 200, 168, 255)), (20, (196, 178, 142, 255))]):
    d.ellipse(r(8 + i * 4.5, 14 + i * 4.5, 42 - i * 4.5, 48 - i * 4.5), outline=c, width=int(1.3 * S))
d.ellipse(r(21, 27, 29, 35), fill=(120, 96, 70, 255))
d.ellipse(r(23, 29, 27, 33), fill=(60, 42, 30, 255))
# stain + tie band
d.ellipse(r(30, 18, 38, 25), fill=(150, 36, 30, 220))
d.polygon([(8 * S, 28 * S), (42 * S, 22 * S), (43 * S, 27 * S), (9 * S, 33 * S)], fill=(120, 40, 32, 255))
d.line([(9 * S, 30 * S), (42 * S, 24.5 * S)], fill=(178, 70, 52, 255), width=int(1.5 * S))
# highlight
d.arc(r(10, 16, 40, 46), 200, 260, fill=(255, 250, 230, 255), width=int(1.6 * S))
im = im.resize((64, 64), Image.LANCZOS)
im.save("assets/ui/icons/icon_bandage.png")
