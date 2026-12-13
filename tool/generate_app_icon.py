"""Generate the Wellness Saheli app icon and every platform size.

Deterministic Pillow/numpy drawing (no external image service needed).
Run from the project root:

    python tool/generate_app_icon.py            # the chosen style
    python tool/generate_app_icon.py --preview  # also write all styles to build/icon_preview/

Style "golden_lotus" (current): the in-app LotusMark (lib/theme/botanical.dart)
drawn in muted gold on a deep plum gradient. The other two styles that were
offered ("blush_bloom", "moon_lotus") stay here so switching is one line.

Writes: assets/app_icon/app_icon.png (1024 master), assets/brand/mark.png,
Android launcher + adaptive (foreground, background, monochrome) + launch
mark, iOS AppIcon + LaunchImage, macOS, web (favicon, PWA, maskable), Windows.
Palette: AppColors in lib/theme/app_theme.dart.
"""

from __future__ import annotations

import math
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
STYLE = "golden_lotus"
SS = 4


PLUM = (91, 44, 95)
PLUM_DEEP = (69, 34, 75)
CHARCOAL = (38, 28, 44)
GOLD = (196, 164, 106)
GOLD_LIGHT = (226, 200, 150)
IVORY = (252, 245, 244)
BLUSH = (247, 225, 232)
ROSE = (233, 183, 198)
DUSTY = (203, 139, 162)
LILAC = (232, 222, 240)
LAV = (185, 163, 211)


def grad(w, stops, angle_deg=45, radial=None):
    ys, xs = np.mgrid[0:w, 0:w].astype(np.float32) / (w - 1)
    if radial:
        cx, cy, r = radial
        t = np.clip(np.sqrt((xs - cx) ** 2 + (ys - cy) ** 2) / r, 0, 1)
    else:
        a = math.radians(angle_deg)
        t = (xs * math.cos(a) + ys * math.sin(a))
        t = (t - t.min()) / (t.max() - t.min())
    img = np.zeros((w, w, 3), np.float32)
    pos = [s[0] for s in stops]
    for c in range(3):
        img[..., c] = np.interp(t, pos, [s[1][c] for s in stops])
    return Image.fromarray(img.clip(0, 255).astype(np.uint8), "RGB").convert("RGBA")


def cubic(p0, p1, p2, p3, n=80):
    out = []
    for i in range(n + 1):
        t = i / n
        u = 1 - t
        out.append((
            u**3 * p0[0] + 3 * u * u * t * p1[0] + 3 * u * t * t * p2[0] + t**3 * p3[0],
            u**3 * p0[1] + 3 * u * u * t * p1[1] + 3 * u * t * t * p2[1] + t**3 * p3[1],
        ))
    return out


def quad(p0, p1, p2, n=60):
    out = []
    for i in range(n + 1):
        t = i / n
        u = 1 - t
        out.append((u * u * p0[0] + 2 * u * t * p1[0] + t * t * p2[0],
                    u * u * p0[1] + 2 * u * t * p1[1] + t * t * p2[1]))
    return out


def lotus_paths(x, y, w):
    """Same geometry as the in-app LotusMark (lib/theme/botanical.dart)."""
    h = w * 0.72
    P = lambda fx, fy: (x + w * fx, y + h * fy)
    base = P(0.5, 0.92)
    centre = cubic(base, P(0.30, 0.62), P(0.36, 0.25), P(0.5, 0.04)) + \
        cubic(P(0.5, 0.04), P(0.64, 0.25), P(0.70, 0.62), base)[1:]
    left = cubic(base, P(0.28, 0.86), P(0.12, 0.60), P(0.10, 0.32)) + \
        cubic(P(0.10, 0.32), P(0.30, 0.40), P(0.44, 0.62), base)[1:]
    right = cubic(base, P(0.72, 0.86), P(0.88, 0.60), P(0.90, 0.32)) + \
        cubic(P(0.90, 0.32), P(0.70, 0.40), P(0.56, 0.62), base)[1:]
    sweep = quad(P(0.02, 0.70), P(0.22, 0.98), base) + quad(base, P(0.78, 0.98), P(0.98, 0.70))[1:]
    return dict(centre=centre, left=left, right=right, sweep=sweep), h


def stroke(d, pts, color, width, closed=False):
    """Round-capped stroke: stamps discs along the path (Pillow's thick
    line joints leave notches on tight curves)."""
    if closed:
        pts = pts + [pts[0]]
    r = width / 2
    step = max(1.0, r / 4)
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        n = max(1, int(math.hypot(x1 - x0, y1 - y0) / step))
        for i in range(n + 1):
            px, py = x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n
            d.ellipse([px - r, py - r, px + r, py + r], fill=color)


def line_lotus(size, x, y, w, color, width):
    layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    paths, _ = lotus_paths(x, y, w)
    for k in ("left", "right", "centre"):
        stroke(d, paths[k], color, width, closed=True)
    stroke(d, paths["sweep"], color, width)
    return layer


def filled_lotus(size, x, y, w, fills, outline=None, ow=0):
    """fills: dict side/centre -> rgba."""
    layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    paths, _ = lotus_paths(x, y, w)
    for k in ("left", "right", "centre"):
        d.polygon(paths[k], fill=fills[k])
        if outline:
            stroke(d, paths[k], outline, ow, closed=True)
    return layer, paths


def shadow(layer, blur, color, alpha, dy=0):
    a = layer.getchannel("A").filter(ImageFilter.GaussianBlur(blur))
    a = a.point(lambda v: int(v * alpha))
    sh = Image.new("RGBA", layer.size, color + (0,))
    sh.putalpha(a)
    out = Image.new("RGBA", layer.size, (0, 0, 0, 0))
    out.paste(sh, (0, int(dy)), sh)
    return out


N = 1024 * SS

STYLES = {}


def golden_lotus():
    back = grad(N, [(0, (122, 64, 124)), (0.55, PLUM_DEEP), (1, CHARCOAL)], radial=(0.35, 0.25, 1.15))
    bg = Image.new("RGBA", (N, N), (0, 0, 0, 0))  # emblem layer
    w = N * 0.60
    x = (N - w) / 2
    h = w * 0.72
    y = (N - h) / 2 + N * 0.01
    glowsrc = line_lotus(N, x, y, w, GOLD_LIGHT + (255,), N * 0.05)
    bg.alpha_composite(shadow(glowsrc, N * 0.03, GOLD_LIGHT, 0.35))
    bg.alpha_composite(line_lotus(N, x, y, w, GOLD + (255,), N * 0.026))
    # small sparkle above
    d = ImageDraw.Draw(bg)
    sx, sy, r = N * 0.5, y - N * 0.075, N * 0.022
    d.polygon([(sx, sy - r * 2), (sx + r * .45, sy - r * .45), (sx + r * 2, sy), (sx + r * .45, sy + r * .45),
               (sx, sy + r * 2), (sx - r * .45, sy + r * .45), (sx - r * 2, sy), (sx - r * .45, sy - r * .45)],
              fill=GOLD_LIGHT + (255,))
    return back, bg


def blush_bloom():
    back = grad(N, [(0, (255, 251, 251)), (0.6, BLUSH), (1, ROSE)], angle_deg=60)
    bg = Image.new("RGBA", (N, N), (0, 0, 0, 0))  # emblem layer
    w = N * 0.64
    x = (N - w) / 2
    h = w * 0.72
    y = (N - h) / 2 - N * 0.01
    fills = {"left": DUSTY + (255,), "right": DUSTY + (255,), "centre": PLUM + (255,)}
    lot, paths = filled_lotus(N, x, y, w, fills)
    bg.alpha_composite(shadow(lot, N * 0.02, PLUM_DEEP, 0.30, dy=N * 0.012))
    bg.alpha_composite(lot)
    d = ImageDraw.Draw(bg)
    # rose highlight inside centre petal
    inner, _ = lotus_paths(x + w * 0.2, y + h * 0.28, w * 0.6)
    d.polygon(inner["centre"], fill=(118, 66, 122, 255))
    d.polygon(inner["left"], fill=ROSE + (255,))
    d.polygon(inner["right"], fill=ROSE + (255,))
    # gold sweep (the "smile") under the bloom
    stroke(d, paths["sweep"], GOLD + (255,), N * 0.03)
    bx, by = paths["sweep"][len(paths["sweep"]) // 2]
    r = N * 0.03
    d.ellipse([bx - r, by - r, bx + r, by + r], fill=GOLD_LIGHT + (255,), outline=GOLD + (255,), width=int(N * 0.008))
    return back, bg


def moon_lotus():
    back = grad(N, [(0, (142, 114, 174)), (0.5, PLUM), (1, PLUM_DEEP)], angle_deg=60)
    bg = Image.new("RGBA", (N, N), (0, 0, 0, 0))  # emblem layer
    d = ImageDraw.Draw(bg)
    # ivory crescent moon (the cycle) cradling a blush lotus
    cx, cy, R = N * 0.5, N * 0.53, N * 0.30
    moon = Image.new("L", (N, N), 0)
    md = ImageDraw.Draw(moon)
    md.ellipse([cx - R, cy - R, cx + R, cy + R], fill=255)
    off = R * 0.22
    md.ellipse([cx - R * 0.93, cy - R - off, cx + R * 0.93, cy + R * 0.90 - off], fill=0)
    moon_l = Image.new("RGBA", (N, N), IVORY + (0,))
    moon_l.putalpha(moon)
    bg.alpha_composite(shadow(moon_l, N * 0.02, CHARCOAL, 0.35, dy=N * 0.01))
    bg.alpha_composite(moon_l)
    w = N * 0.46
    x = (N - w) / 2
    y = cy - R * 0.62
    fills = {"left": ROSE + (255,), "right": ROSE + (255,), "centre": BLUSH + (255,)}
    lot, paths = filled_lotus(N, x, y, w, fills, outline=GOLD + (255,), ow=N * 0.012)
    bg.alpha_composite(lot)
    d = ImageDraw.Draw(bg)
    bx, by = paths["centre"][0]
    r = N * 0.022
    d.ellipse([bx - r, by - r * 1.4, bx + r, by + r * 0.6], fill=GOLD + (255,))
    return back, bg



STYLES.update(golden_lotus=golden_lotus, blush_bloom=blush_bloom, moon_lotus=moon_lotus)

def down(img: Image.Image, size: int) -> Image.Image:
    return img.resize((size, size), Image.LANCZOS)


def rounded(img: Image.Image, size: int, radius: float = 0.225) -> Image.Image:
    """Icon with transparent rounded corners (iOS-style squircle-ish)."""
    big = size * 4
    mask = Image.new("L", (big, big), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, big - 1, big - 1], int(big * radius), fill=255)
    out = down(img.convert("RGBA"), size)
    out.putalpha(mask.resize((size, size), Image.LANCZOS))
    return out


def circle(img: Image.Image, size: int) -> Image.Image:
    big = size * 4
    mask = Image.new("L", (big, big), 0)
    ImageDraw.Draw(mask).ellipse([0, 0, big - 1, big - 1], fill=255)
    out = down(img.convert("RGBA"), size)
    out.putalpha(mask.resize((size, size), Image.LANCZOS))
    return out


def adaptive_layers(back: Image.Image, emblem: Image.Image) -> tuple[Image.Image, Image.Image]:
    """108dp canvases. The launcher shows the middle 72dp, so the full icon
    art is scaled to 72/108 and centred; the background fills everything."""
    inner = round(N * 72 / 108)
    fg = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    off = (N - inner) // 2
    fg.alpha_composite(emblem.resize((inner, inner), Image.LANCZOS), (off, off))
    bg_crop = back.crop(((N - inner) // 2, (N - inner) // 2, (N + inner) // 2, (N + inner) // 2))
    return bg_crop.resize((N, N), Image.LANCZOS).convert("RGB"), fg


def feature_graphic() -> Image.Image:
    """Play Store feature graphic (1024x500) in the same plum and gold."""
    fw, fh = 1024 * SS, 500 * SS
    sq = grad(fw, [(0, (122, 64, 124)), (0.55, PLUM_DEEP), (1, CHARCOAL)], radial=(0.18, 0.2, 1.1))
    img = sq.crop((0, (fw - fh) // 3, fw, (fw - fh) // 3 + fh))
    lw = fh * 0.56
    lx, ly = fh * 0.22, (fh - lw * 0.72) / 2
    glow = line_lotus(fw, lx, ly, lw, GOLD_LIGHT + (255,), fh * 0.045).crop((0, 0, fw, fh))
    img.alpha_composite(shadow(glow, fh * 0.03, GOLD_LIGHT, 0.3))
    img.alpha_composite(line_lotus(fw, lx, ly, lw, GOLD + (255,), fh * 0.024).crop((0, 0, fw, fh)))
    d = ImageDraw.Draw(img)
    fonts = ROOT / "assets" / "fonts"
    title = ImageFont.truetype(str(fonts / "PlayfairDisplay-SemiBold.ttf"), int(fh * 0.15))
    tag = ImageFont.truetype(str(fonts / "PlayfairDisplay-MediumItalic.ttf"), int(fh * 0.066))
    small = ImageFont.truetype(str(fonts / "Montserrat-Medium.ttf"), int(fh * 0.042))
    tx = fw * 0.45
    d.text((tx, fh * 0.25), "Wellness Saheli", font=title, fill=IVORY)
    d.text((tx, fh * 0.47), "Your cycle. Your health. Your space.", font=tag, fill=ROSE)
    d.line([(tx, fh * 0.60), (fw * 0.93, fh * 0.60)], fill=GOLD, width=int(fh * 0.005))
    d.text((tx, fh * 0.65), "Cycle tracking  \u00b7  PCOS screening  \u00b7  AI check-ins", font=small, fill=LILAC)
    d.text((tx, fh * 0.74), "English  \u00b7  Urdu", font=small, fill=LILAC)
    return img.resize((1024, 500), Image.LANCZOS).convert("RGB")


def write_png(img: Image.Image, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path, "PNG", optimize=True)


def main() -> None:
    if "--preview" in sys.argv:
        out = ROOT / "build" / "icon_preview"
        for name, fn in STYLES.items():
            b, e = fn()
            b.alpha_composite(e)
            write_png(down(b, 1024).convert("RGB"), out / f"{name}.png")
        print(f"previews: {out}")

    back, emblem = STYLES[STYLE]()
    full = back.copy()
    full.alpha_composite(emblem)
    art = down(full, 1024).convert("RGB")

    write_png(art, ROOT / "assets" / "app_icon" / "app_icon.png")
    # In-app badge (sign-in, About): the icon with rounded corners.
    write_png(rounded(full, 512), ROOT / "assets" / "brand" / "mark.png")

    # ---- Android -------------------------------------------------------
    res = ROOT / "android" / "app" / "src" / "main" / "res"
    adaptive_bg, adaptive_fg = adaptive_layers(back, emblem)
    for dpi, scale in (("mdpi", 1), ("hdpi", 1.5), ("xhdpi", 2), ("xxhdpi", 3), ("xxxhdpi", 4)):
        legacy = round(48 * scale)
        write_png(down(art, legacy), res / f"mipmap-{dpi}" / "ic_launcher.png")
        write_png(circle(full, legacy), res / f"mipmap-{dpi}" / "ic_launcher_round.png")
        layer = round(108 * scale)
        write_png(down(adaptive_bg, layer), res / f"drawable-{dpi}" / "ic_launcher_background.png")
        write_png(down(adaptive_fg, layer), res / f"drawable-{dpi}" / "ic_launcher_foreground.png")
        # Launch mark on the ivory launch background (120dp).
        write_png(rounded(full, round(120 * scale)), res / f"drawable-{dpi}" / "launch_mark.png")

    # ---- iOS -----------------------------------------------------------
    ios = ROOT / "ios" / "Runner" / "Assets.xcassets"
    for png in (ios / "AppIcon.appiconset").glob("Icon-App-*.png"):
        m = re.match(r"Icon-App-([\d.]+)x([\d.]+)@(\d)x\.png", png.name)
        if m:
            write_png(down(art, max(1, round(float(m.group(1)) * int(m.group(3))))), png)
    for suffix, scale in (("", 1), ("@2x", 2), ("@3x", 3)):
        write_png(rounded(full, 120 * scale), ios / "LaunchImage.imageset" / f"LaunchImage{suffix}.png")

    # ---- macOS ---------------------------------------------------------
    macos_dir = ROOT / "macos" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"
    for png in macos_dir.glob("app_icon_*.png"):
        m = re.match(r"app_icon_(\d+)\.png", png.name)
        if m:
            write_png(rounded(full, int(m.group(1)), 0.2), png)

    # ---- Web -----------------------------------------------------------
    web = ROOT / "web"
    write_png(rounded(full, 32, 0.2), web / "favicon.png")
    for size in (192, 512):
        write_png(rounded(full, size, 0.2), web / "icons" / f"Icon-{size}.png")
        # Full bleed: the emblem already sits inside the 80% safe zone.
        write_png(down(art, size), web / "icons" / f"Icon-maskable-{size}.png")

    # ---- Play Store graphics -----------------------------------------
    write_png(down(art, 512), ROOT / "store" / "graphics" / "app_icon_512.png")
    write_png(feature_graphic(), ROOT / "store" / "graphics" / "feature_graphic_1024x500.png")

    # ---- Windows -------------------------------------------------------
    ico = ROOT / "windows" / "runner" / "resources" / "app_icon.ico"
    rounded(full, 256, 0.2).save(
        ico, format="ICO", sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)]
    )

    print(f"style: {STYLE}; updated assets, android, ios, macos, web, windows")


if __name__ == "__main__":
    main()
