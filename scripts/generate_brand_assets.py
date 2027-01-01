"""Génère les icônes de Prinvesta à partir du logo vectoriel.

Le SVG est rendu par Edge en mode headless, puis découpé en carré arrondi
pour produire le PNG, l'icône Windows (.ico) et les icônes Android.
"""

from __future__ import annotations

import subprocess
import tempfile
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "branding"
SVG = OUT / "prinvesta-mark.svg"
SIZE = 1024

EDGE_CANDIDATES = [
    Path(r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"),
    Path(r"C:\Program Files\Microsoft\Edge\Application\msedge.exe"),
]


def render_with_edge() -> Image.Image:
    edge = next((path for path in EDGE_CANDIDATES if path.exists()), None)
    if edge is None:
        raise SystemExit("Microsoft Edge est nécessaire pour rendre le logo SVG.")

    svg = SVG.read_text(encoding="utf-8")
    html = f"""<!doctype html>
<html><head><meta charset="utf-8"><style>
html,body{{margin:0;padding:0;overflow:hidden;background:#fff}}
svg{{display:block;width:{SIZE}px;height:{SIZE}px}}
</style></head><body>{svg}</body></html>"""
    work = Path(tempfile.gettempdir()) / "prinvesta-brand-render"
    work.mkdir(parents=True, exist_ok=True)
    page = work / "logo.html"
    shot = work / "logo.png"
    page.write_text(html, encoding="utf-8")

    subprocess.run(
        [
            str(edge),
            "--headless=new",
            "--disable-gpu",
            "--hide-scrollbars",
            "--force-device-scale-factor=1",
            f"--screenshot={shot}",
            f"--window-size={SIZE},{SIZE}",
            page.as_uri(),
        ],
        check=True,
        capture_output=True,
        timeout=90,
    )

    image = Image.open(shot).convert("RGBA")
    mask = Image.new("L", (SIZE, SIZE), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        (32, 32, SIZE - 32, SIZE - 32), radius=280, fill=255
    )
    image.putalpha(mask)
    return image


icon = render_with_edge()
icon.save(OUT / "prinvesta-mark.png", optimize=True)
icon.resize((512, 512), Image.LANCZOS).save(
    OUT / "prinvesta-mark-512.png", optimize=True
)

# Icône Windows multi-résolution.
icon.save(
    ROOT / "windows" / "runner" / "resources" / "app_icon.ico",
    sizes=[(16, 16), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)],
)

# Icônes macOS.
macos_icons = ROOT / "macos" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"
for px in (16, 32, 64, 128, 256, 512, 1024):
    icon.resize((px, px), Image.LANCZOS).save(
        macos_icons / f"app_icon_{px}.png", optimize=True
    )

# Icônes Android.
android_sizes = {
    "mipmap-mdpi": 48,
    "mipmap-hdpi": 72,
    "mipmap-xhdpi": 96,
    "mipmap-xxhdpi": 144,
    "mipmap-xxxhdpi": 192,
}
for folder, px in android_sizes.items():
    target = (
        ROOT
        / "android"
        / "app"
        / "src"
        / "main"
        / "res"
        / folder
        / "ic_launcher.png"
    )
    icon.resize((px, px), Image.LANCZOS).save(target, optimize=True)

print("Brand assets generated:", OUT)
