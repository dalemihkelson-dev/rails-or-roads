"""Builds the itch.io page kit from frames rendered by game/tools/kit.gd.
usage: python3 tools/make_kit.py <frames dir> <out zip>"""
import glob, os, sys, zipfile
from PIL import Image, ImageDraw, ImageFont, ImageFilter

src, out = sys.argv[1], sys.argv[2]
os.makedirs(os.path.dirname(out) or ".", exist_ok=True)
font_path = "game/assets/ext/font/Inter.ttf"


def font(size, weight=700):
    try:
        f = ImageFont.truetype(font_path, size)
        try:
            f.set_variation_by_axes([14, weight])
        except Exception:
            pass
        return f
    except Exception:
        return ImageFont.load_default()


PITCH = "Build transit across the real Toronto region and watch thousands of real commuters use it, or get stuck in traffic."
files = {}

# cover: 630x500 (itch's cover size), title over the skyline
cov = Image.open(os.path.join(src, "cover.png")).convert("RGB")
w, h = cov.size
scale = 500 / h
cov = cov.resize((int(w * scale), 500), Image.LANCZOS)
x0 = (cov.width - 630) // 2
cov = cov.crop((x0, 0, x0 + 630, 500))
shade = Image.new("L", (630, 500), 0)
d = ImageDraw.Draw(shade)
for y in range(500):
    d.line([(0, y), (630, y)], fill=int(max(0, (y - 300) / 200) * 200))
dark = Image.new("RGB", (630, 500), (8, 12, 18))
cov = Image.composite(dark, cov, shade)
d = ImageDraw.Draw(cov)
d.text((28, 392), "Right of Way", font=font(52), fill=(245, 247, 250))
d.text((30, 452), "Greater Golden Horseshoe  ·  a city builder about how we get around", font=font(19, 500), fill=(214, 222, 230))
cov.save("/tmp/cover.png")
files["cover.png"] = "/tmp/cover.png"

# gameplay gif: 640x360, about 0.12 s a frame
frames = [Image.open(f).convert("RGB").resize((640, 360), Image.LANCZOS) for f in sorted(glob.glob(os.path.join(src, "gif_*.png")))]
if frames:
    pal = [f.quantize(colors=200, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE) for f in frames]
    pal[0].save("/tmp/gameplay.gif", save_all=True, append_images=pal[1:], duration=120, loop=0, optimize=True)
    files["gameplay.gif"] = "/tmp/gameplay.gif"
    frames[len(frames) // 2].save("/tmp/screenshot.png")
    files["screenshot.png"] = "/tmp/screenshot.png"

with open("/tmp/pitch.txt", "w") as f:
    f.write(PITCH + "\n")
files["pitch.txt"] = "/tmp/pitch.txt"

with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
    for name, path in files.items():
        z.write(path, name)
print("kit:", ", ".join(files))
