"""Builds the per-story pictures of the Vichar library from the owner's
masters (owner, 2026-11-30; docs/vichar-content.md Library).

The masters come with a white margin and rounded corners drawn into them;
this trims those off (inset past the corner's curve), takes the centred
square the 92 x 92 card shows, and writes a JPEG per picture to
assets/vichar/stories/<name>.jpg, where <name> is the master's file name
without its number: 25_shaheed_singh_rear_view.png -> shaheed-singh-rear-view.

    python3 tools/vichar/build_story_pictures.py <dir with the masters> [...]

The masters are not in git; the JPEGs are. Which story uses which picture is
`storyPictures` in lib/features/library/domain/vichar_picture.dart.
"""
import os
import re
import sys

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets", "vichar", "stories")
# The corner's curve ends about 10 px in on the diagonal (a radius of ~34 px);
# 12 px clears it with a pixel to spare.
INSET = 12
MAX = 600


def name_of(path: str) -> str:
    base = os.path.splitext(os.path.basename(path))[0]
    return re.sub(r"^\d+_", "", base).replace("_", "-")


def build(path: str) -> str:
    im = Image.open(path).convert("RGB")
    w, h = im.size
    im = im.crop((INSET, INSET, w - INSET, h - INSET))
    w, h = im.size
    side = min(w, h)
    left, top = (w - side) // 2, (h - side) // 2
    im = im.crop((left, top, left + side, top + side))
    if side > MAX:
        im = im.resize((MAX, MAX), Image.LANCZOS)
    out = os.path.join(OUT, name_of(path) + ".jpg")
    im.save(out, quality=88, optimize=True, progressive=True)
    return out


def main(dirs: list[str]) -> int:
    os.makedirs(OUT, exist_ok=True)
    for d in dirs:
        for f in sorted(os.listdir(d)):
            if f.lower().endswith((".png", ".jpg", ".jpeg", ".webp")):
                out = build(os.path.join(d, f))
                print(f"{f} -> {os.path.relpath(out, ROOT)} {Image.open(out).size}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
