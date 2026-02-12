#!/usr/bin/env bash
set -euo pipefail

if [[ "${OSTYPE:-}" != darwin* ]]; then
  echo "This script supports macOS only." >&2
  exit 1
fi

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT_ICNS="${1:-$REPO_ROOT/App/Resources/AppIcon.icns}"

if ! command -v python3 >/dev/null 2>&1; then
  echo "python3 not found." >&2
  exit 1
fi

if ! command -v iconutil >/dev/null 2>&1; then
  echo "iconutil not found. Install Xcode Command Line Tools first." >&2
  exit 1
fi

if ! python3 - <<'PY' >/dev/null 2>&1
from PIL import Image
PY
then
  echo "Pillow is required. Install with: pip3 install pillow" >&2
  exit 1
fi

WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

BASE_PNG="$WORK_DIR/AppIcon1024.png"
ICONSET_DIR="$WORK_DIR/AppIcon.iconset"

python3 - "$BASE_PNG" <<'PY'
from PIL import Image, ImageDraw, ImageFont
import os
import sys

out_path = sys.argv[1]
size = 1024

img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
draw = ImageDraw.Draw(img)

inset = 64
x0, y0 = inset, inset
x1, y1 = size - inset, size - inset
radius = 220

# Gradient background clipped to rounded rectangle.
grad = Image.new("RGBA", (size, size), (0, 0, 0, 0))
grad_px = grad.load()
for y in range(size):
    t = y / (size - 1)
    r = int(20 + (23 - 20) * t)
    g = int(92 + (168 - 92) * t)
    b = int(204 + (148 - 204) * t)
    for x in range(size):
        grad_px[x, y] = (r, g, b, 255)

mask = Image.new("L", (size, size), 0)
mask_draw = ImageDraw.Draw(mask)
mask_draw.rounded_rectangle((x0, y0, x1, y1), radius=radius, fill=255)
img = Image.composite(grad, img, mask)
draw = ImageDraw.Draw(img)

# Soft highlight and pearl accents.
draw.ellipse((220, 640, 740, 860), fill=(255, 255, 255, 42))
draw.ellipse((260, 260, 440, 440), fill=(255, 255, 255, 52))
draw.ellipse((430, 300, 630, 500), fill=(255, 255, 255, 62))
draw.ellipse((620, 250, 780, 410), fill=(255, 255, 255, 48))

# Title text.
font_candidates = [
    "/System/Library/Fonts/SFNS.ttf",
    "/System/Library/Fonts/Supplemental/Arial Bold.ttf",
    "/Library/Fonts/Arial Bold.ttf",
]
font = None
for candidate in font_candidates:
    if os.path.exists(candidate):
        try:
            font = ImageFont.truetype(candidate, 320)
            break
        except Exception:
            pass
if font is None:
    font = ImageFont.load_default()

text = "DJ"
bbox = draw.textbbox((0, 0), text, font=font)
text_w = bbox[2] - bbox[0]
text_h = bbox[3] - bbox[1]
text_x = (size - text_w) // 2
text_y = int(size * 0.35) - text_h // 2

draw.text((text_x, text_y), text, font=font, fill=(255, 255, 255, 235))

img.save(out_path, format="PNG")
PY

mkdir -p "$ICONSET_DIR"

make_icon() {
  local px="$1"
  local name="$2"
  sips -z "$px" "$px" "$BASE_PNG" --out "$ICONSET_DIR/$name" >/dev/null
}

make_icon 16 icon_16x16.png
make_icon 32 icon_16x16@2x.png
make_icon 32 icon_32x32.png
make_icon 64 icon_32x32@2x.png
make_icon 128 icon_128x128.png
make_icon 256 icon_128x128@2x.png
make_icon 256 icon_256x256.png
make_icon 512 icon_256x256@2x.png
make_icon 512 icon_512x512.png
make_icon 1024 icon_512x512@2x.png

mkdir -p "$(dirname "$OUT_ICNS")"
iconutil -c icns "$ICONSET_DIR" -o "$OUT_ICNS"

echo "Generated icon: $OUT_ICNS"
