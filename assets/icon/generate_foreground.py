#!/usr/bin/env python3
"""
generate_foreground.py

Simple helper to create `foreground.png` for Android adaptive icons.
It centers `app_icon.png` onto a transparent square canvas with padding
so that the resulting adaptive icon foreground won't be cropped by masks.

Usage:
  python3 assets/icon/generate_foreground.py

This script depends on Pillow. Install with:
  pip3 install pillow
"""
from PIL import Image
from pathlib import Path

ROOT = Path(__file__).resolve().parent
ICON_IN = ROOT / "app_icon.png"
ICON_OUT = ROOT / "foreground.png"

if not ICON_IN.exists():
    print(f"Input icon not found: {ICON_IN}")
    raise SystemExit(1)

# Choose canvas size for foreground (square). 1024 is a good size for adaptive icons.
CANVAS = 1024
# Safe scale factor to avoid cropping by masks; keep artwork within ~72% of canvas.
SAFE_SCALE = 0.72

img = Image.open(ICON_IN).convert("RGBA")

# Resize input to fit within SAFE_SCALE of canvas while preserving aspect ratio
max_target = int(CANVAS * SAFE_SCALE)
orig_w, orig_h = img.size
scale = min(max_target / orig_w, max_target / orig_h, 1.0)
new_w = int(orig_w * scale)
new_h = int(orig_h * scale)
img_resized = img.resize((new_w, new_h), Image.LANCZOS)

canvas = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
offset = ((CANVAS - new_w) // 2, (CANVAS - new_h) // 2)
canvas.paste(img_resized, offset, img_resized)

ICON_OUT.parent.mkdir(parents=True, exist_ok=True)
canvas.save(ICON_OUT, format="PNG")
print(f"Wrote foreground: {ICON_OUT}")