"""Compose the App Store screenshots: a caption band over a framed capture.

Usage:
  python3 -I scripts/compose-store-screenshots.py <raw dir> <fonts dir> [out dir]

<raw dir> holds the simulator captures from apps/mobile/tool/store_screenshots.dart,
named <scene>-<lang>.png (1320x2868, iPhone 6.9"). <fonts dir> holds
InterDisplay-Bold.otf, InterDisplay-SemiBold.otf (Inter, OFL) and
NotoSansSC.ttf (the Noto Sans SC variable font, OFL). Output goes to
<out dir>/<locale>/0<scene>.png, by default docs/release/screenshots.
Needs Pillow. See docs/release/screenshots/README.md.
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

W, H = 1320, 2868
INK = (0x20, 0x35, 0x1C)
INK2 = (0x29, 0x44, 0x1F)
LIME = (0xD0, 0xF5, 0x8A)
WHITE = (0xF8, 0xFB, 0xEF)
BEZEL = (0x0E, 0x17, 0x0B)
LOCALES = (("en", "en-AU"), ("zh", "zh-Hans"))

# Kicker and headline per scene, following the screenshot plan in
# docs/positioning-nz-camera-navigation.md.
CAPTIONS = {
    "en": [
        ("SAFETY CAMERAS", "Know every NZTA camera before you reach it."),
        ("BUS LANES", "Auckland bus lanes, called out in time."),
        ("JOURNEY BRIEF", "ETA, traffic and cameras on route, before you go."),
        ("CAMERA MAP", "Every published NZTA fixed camera, updated automatically."),
        ("VOICE", "English or Chinese voice guidance."),
        ("WAYBI PLUS", "One-time unlock, not a subscription. 7 days free."),
    ],
    "zh": [
        ("测速提醒", "前方 300 米区间测速\n提前知道"),
        ("公交车道", "奥克兰公交车道\n提前提醒"),
        ("行程简报", "出发前就知道\n沿途有几个摄像头"),
        ("摄像头地图", "全国官方摄像头地图\n自动更新"),
        ("中文导航", "中文语音导航\n中英文随时切换"),
        ("Waybi Plus", "一次买断，不是订阅\n免费试用 7 天"),
    ],
}


def font(fonts, lang, size, weight):
    if lang == "zh":
        f = ImageFont.truetype(str(fonts / "NotoSansSC.ttf"), size)
        f.set_variation_by_name(weight)
        return f
    return ImageFont.truetype(str(fonts / f"InterDisplay-{weight}.otf"), size)


def wrap(draw, text, f, width):
    lines = []
    for para in text.split("\n"):
        spaced = " " in para
        words = para.split(" ") if spaced else list(para)
        joiner = " " if spaced else ""
        line = ""
        for word in words:
            trial = line + joiner + word if line else word
            if draw.textlength(trial, font=f) <= width:
                line = trial
            else:
                lines.append(line)
                line = word
        lines.append(line)
    return lines


def rounded_mask(size, radius):
    mask = Image.new("L", size, 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        (0, 0, size[0] - 1, size[1] - 1), radius, fill=255
    )
    return mask


def compose(fonts, scene, lang, raw_path, out_path):
    gradient = Image.new("RGB", (1, H))
    for y in range(H):
        t = y / H
        gradient.putpixel(
            (0, y), tuple(int(INK[i] * (1 - t) + INK2[i] * t) for i in range(3))
        )
    canvas = gradient.resize((W, H))
    draw = ImageDraw.Draw(canvas)
    kicker, headline = CAPTIONS[lang][scene - 1]
    en = lang == "en"
    kicker_font = font(fonts, lang, 44 if en else 46, "SemiBold" if en else "Bold")
    headline_font = font(fonts, lang, 88 if en else 92, "Bold")
    margin, y = 96, 150
    x = margin
    for ch in kicker:
        draw.text((x, y), ch, font=kicker_font, fill=LIME)
        x += draw.textlength(ch, font=kicker_font) + (6 if en else 4)
    y += 82
    for line in wrap(draw, headline, headline_font, W - 2 * margin):
        draw.text((margin, y), line, font=headline_font, fill=WHITE)
        y += 108 if en else 122
    band = max(y + 50, 560)

    shot = Image.open(raw_path).convert("RGB")
    if shot.size != (W, H):
        raise SystemExit(f"{raw_path}: {shot.size}, expected {(W, H)}")
    bezel = 18
    scale = min((W - 280) / W, (H - band - 70 - 2 * bezel) / H)
    sw, sh = int(W * scale), int(H * scale)
    shot = shot.resize((sw, sh), Image.LANCZOS)
    fw, fh = sw + 2 * bezel, sh + 2 * bezel
    fx, fy = (W - fw) // 2, band
    shadow = Image.new("L", (W, H), 0)
    ImageDraw.Draw(shadow).rounded_rectangle(
        (fx + 6, fy + 18, fx + fw + 6, fy + fh + 18), 120, fill=110
    )
    canvas.paste(
        Image.new("RGB", (W, H), (8, 14, 6)),
        (0, 0),
        shadow.filter(ImageFilter.GaussianBlur(28)),
    )
    canvas.paste(Image.new("RGB", (fw, fh), BEZEL), (fx, fy), rounded_mask((fw, fh), 118))
    canvas.paste(shot, (fx + bezel, fy + bezel), rounded_mask((sw, sh), 100))
    out_path.parent.mkdir(parents=True, exist_ok=True)
    canvas.save(out_path, optimize=True)


def main():
    if len(sys.argv) < 3:
        raise SystemExit(__doc__)
    raw, fonts = Path(sys.argv[1]).resolve(), Path(sys.argv[2]).resolve()
    out = Path(sys.argv[3]) if len(sys.argv) > 3 else (
        Path(__file__).resolve().parent.parent / "docs/release/screenshots"
    )
    for lang, locale in LOCALES:
        for scene in range(1, 7):
            path = raw / f"{scene}-{lang}.png"
            if path.exists():
                compose(fonts, scene, lang, path, out / locale / f"0{scene}.png")
                print("composed", locale, f"0{scene}.png")


if __name__ == "__main__":
    main()
