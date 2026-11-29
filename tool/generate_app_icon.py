"""Generate the Wellness Saheli app icon and every platform size.

Deterministic Pillow/numpy drawing (no external image service needed).
Run from the project root:

    python tool/generate_app_icon.py

Master art: assets/app_icon/app_icon.png (1024x1024, opaque).
Palette: rose700 #912260, rose400 #BE5583, rose200 #DC81A2,
background #FDF3F7, teal #5DCFA0.
"""

from __future__ import annotations

import json
import math
import re
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
SS = 4
SIZE = 1024
W = SIZE * SS

ROSE_700 = (145, 34, 96)
ROSE_400 = (190, 85, 131)
ROSE_200 = (220, 129, 162)
BLUSH = (253, 243, 247)
IVORY = (255, 250, 245)
TEAL = (93, 207, 160)
GOLD = (255, 216, 168)


def rgb(hex_color: str) -> np.ndarray:
    h = hex_color.lstrip("#")
    return np.array([int(h[i : i + 2], 16) for i in (0, 2, 4)], dtype=np.float32)


def background() -> Image.Image:
    ys, xs = np.mgrid[0:W, 0:W].astype(np.float32)
    # Diagonal 3-stop gradient: blush -> rose200 -> rose700.
    t = np.clip((xs + ys) / (2.0 * (W - 1)), 0.0, 1.0) ** 0.92
    c0, c1, c2 = rgb("#FDF3F7"), rgb("#DC81A2"), rgb("#912260")
    img = np.zeros((W, W, 3), dtype=np.float32)
    first = t < 0.58
    a = (t / 0.58)[..., None]
    img[first] = c0 * (1 - a[first]) + c1 * a[first]
    b = ((t - 0.58) / 0.42)[..., None]
    img[~first] = c1 * (1 - b[~first]) + c2 * b[~first]

    # Soft warm glow behind the emblem.
    cx, cy = W * 0.50, W * 0.45
    r = np.sqrt((xs - cx) ** 2 + (ys - cy) ** 2) / (W * 0.52)
    glow = np.clip(1.0 - r, 0.0, 1.0) ** 2.2 * 0.38
    img = img * (1 - glow[..., None]) + rgb("#FFF6F0") * glow[..., None]

    return Image.fromarray(np.clip(img, 0, 255).astype(np.uint8), "RGB").convert(
        "RGBA"
    )


def petal_points(
    cx: float,
    cy: float,
    length: float,
    width: float,
    angle_deg: float,
    steps: int = 90,
) -> list[tuple[float, float]]:
    """Teardrop petal from the base at (cx, cy), pointing 'up' then rotated."""
    ang = math.radians(angle_deg)
    cos_a, sin_a = math.cos(ang), math.sin(ang)
    left: list[tuple[float, float]] = []
    right: list[tuple[float, float]] = []
    for i in range(steps + 1):
        t = i / steps
        half = (width / 2.0) * (math.sin(math.pi * (t**0.82)) ** 0.92) * (
            1.0 - 0.10 * t
        )
        y = -length * t
        for sign, bucket in ((1, left), (-1, right)):
            x, yy = sign * half, y
            rx = x * cos_a - yy * sin_a
            ry = x * sin_a + yy * cos_a
            bucket.append((cx + rx, cy + ry))
    return left + right[::-1]


def emblem() -> Image.Image:
    """The blossom + teal smile on a transparent canvas (W x W)."""
    layer = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)

    cx, cy = W * 0.50, W * 0.552
    length, width = W * 0.309, W * 0.161

    # Outer petals behind, then the inner trio. Deeper blush outside,
    # ivory in the middle, so the flower reads at 48px.
    petals = [
        (-62, "#FBD7E5"),
        (62, "#FBD7E5"),
        (-32, "#FDEAF1"),
        (32, "#FDEAF1"),
        (0, "#FFFDFA"),
    ]

    # Soft rose shadow under the whole blossom for lift.
    shadow = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow)
    for angle, _ in petals:
        sd.polygon(
            petal_points(cx, cy + W * 0.014, length, width, angle),
            fill=(90, 20, 55, 80),
        )
    layer.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(10 * SS)))

    flower_mask = Image.new("L", (W, W), 0)
    md = ImageDraw.Draw(flower_mask)
    for angle, hex_fill in petals:
        pts = petal_points(cx, cy, length, width, angle)
        d.polygon(pts, fill=hex_fill + "FF", outline="#C06E93CC", width=int(2.6 * SS))
        md.polygon(pts, fill=255)

    # Warm blush rising from the petal bases, clipped to the flower.
    grad = np.zeros((W, W, 4), dtype=np.uint8)
    ys = np.arange(W).reshape(-1, 1)
    t = np.clip((ys - (cy - length)) / (length * 1.10), 0.0, 1.0)
    grad[..., 0] = 220
    grad[..., 1] = 129
    grad[..., 2] = 162
    grad[..., 3] = np.broadcast_to((t * 74).astype(np.uint8), (W, W))
    tint = Image.fromarray(grad, "RGBA")
    tint.putalpha(
        Image.composite(tint.getchannel("A"), Image.new("L", (W, W), 0), flower_mask)
    )
    layer.alpha_composite(tint)

    # Slim teal crescent cradling the blossom like a smile.
    crescent = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    cd = ImageDraw.Draw(crescent)
    ccx, ccy = cx, cy + W * 0.057
    rad = W * 0.174
    thick = int(W * 0.044)
    cd.arc(
        [ccx - rad, ccy - rad, ccx + rad, ccy + rad],
        start=24,
        end=156,
        fill=TEAL + (255,),
        width=thick,
    )

    glow = crescent.filter(ImageFilter.GaussianBlur(8 * SS))
    glow.putalpha(glow.getchannel("A").point(lambda v: int(v * 0.35)))
    layer.alpha_composite(glow)
    layer.alpha_composite(crescent)

    # Centre bead.
    bead = W * 0.032
    d.ellipse(
        [cx - bead, cy - bead * 0.70, cx + bead, cy + bead * 1.30],
        fill=GOLD + (255,),
    )
    d.ellipse(
        [cx - bead * 0.38, cy - bead * 0.02, cx + bead * 0.12, cy + bead * 0.48],
        fill=(255, 250, 240, 230),
    )

    return layer


def build_icon() -> Image.Image:
    base = background()
    base.alpha_composite(emblem())
    return base.convert("RGB")


def brand_mark(size: int = 512) -> Image.Image:
    """Tight, transparent version of the emblem for in-app branding."""
    art = emblem()
    bbox = art.getbbox()
    if bbox is None:
        raise RuntimeError("emblem rendered empty")
    crop = art.crop(bbox)
    side = max(crop.size)
    pad = int(side * 0.05)
    canvas = Image.new("RGBA", (side + 2 * pad, side + 2 * pad), (0, 0, 0, 0))
    canvas.paste(
        crop,
        (pad + (side - crop.width) // 2, pad + (side - crop.height) // 2),
        crop,
    )
    return canvas.resize((size, size), Image.LANCZOS)


def padded_square(img: Image.Image, size: int, fraction: float, bg: tuple[int, int, int]) -> Image.Image:
    canvas = Image.new("RGB", (size, size), bg)
    inner = max(1, int(size * fraction))
    resized = img.resize((inner, inner), Image.LANCZOS)
    canvas.paste(resized, ((size - inner) // 2, (size - inner) // 2))
    return canvas


def main() -> None:
    art = build_icon().resize((SIZE, SIZE), Image.LANCZOS)
    master_dir = ROOT / "assets" / "app_icon"
    master_dir.mkdir(parents=True, exist_ok=True)
    master = master_dir / "app_icon.png"
    art.save(master, "PNG", optimize=True)

    # In-app brand mark (transparent, used by the sign-in and About screens).
    brand_dir = ROOT / "assets" / "brand"
    brand_dir.mkdir(parents=True, exist_ok=True)
    brand_mark().save(brand_dir / "mark.png", "PNG", optimize=True)

    # ---- Android -------------------------------------------------------
    android_sizes = {
        "mipmap-mdpi": 48,
        "mipmap-hdpi": 72,
        "mipmap-xhdpi": 96,
        "mipmap-xxhdpi": 144,
        "mipmap-xxxhdpi": 192,
    }
    for folder, size in android_sizes.items():
        target = ROOT / "android" / "app" / "src" / "main" / "res" / folder / "ic_launcher.png"
        art.resize((size, size), Image.LANCZOS).save(target, "PNG", optimize=True)

    # ---- iOS -----------------------------------------------------------
    ios_dir = ROOT / "ios" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"
    for png in ios_dir.glob("Icon-App-*.png"):
        m = re.match(r"Icon-App-([\d.]+)x([\d.]+)@(\d)x\.png", png.name)
        if not m:
            continue
        px = max(1, round(float(m.group(1)) * int(m.group(3))))
        art.resize((px, px), Image.LANCZOS).save(png, "PNG", optimize=True)

    # ---- macOS ---------------------------------------------------------
    macos_dir = ROOT / "macos" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"
    for png in macos_dir.glob("app_icon_*.png"):
        m = re.match(r"app_icon_(\d+)\.png", png.name)
        if not m:
            continue
        px = int(m.group(1))
        art.resize((px, px), Image.LANCZOS).save(png, "PNG", optimize=True)

    # ---- Web -----------------------------------------------------------
    web = ROOT / "web"
    art.resize((32, 32), Image.LANCZOS).save(web / "favicon.png", "PNG", optimize=True)
    for size in (192, 512):
        art.resize((size, size), Image.LANCZOS).save(
            web / "icons" / f"Icon-{size}.png", "PNG", optimize=True
        )
        padded_square(art, size, 0.78, ROSE_700).save(
            web / "icons" / f"Icon-maskable-{size}.png", "PNG", optimize=True
        )

    # ---- Windows -------------------------------------------------------
    ico = ROOT / "windows" / "runner" / "resources" / "app_icon.ico"
    art.save(ico, format="ICO", sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])

    print(f"master: {master}")
    print("updated android, ios, macos, web, windows icons")


if __name__ == "__main__":
    main()


