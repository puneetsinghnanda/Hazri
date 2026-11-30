"""Builds the Vichar stories' pictures from the owner's masters (owner,
2026-11-30; docs/vichar-content.md Library).

The masters come with a white margin and rounded corners drawn into them;
this trims those off, reading how far each corner's white reaches in.

    python3 tools/vichar/build_story_pictures.py --app <800px masters>
    python3 tools/vichar/build_story_pictures.py --site <1200px masters>

--app writes the centred square, at most 600 px, the 92 x 92 card shows, to
assets/vichar/stories/<name>.jpg. --site writes the whole picture at most
1200 px wide to public/img/stories/<name>.jpg for the story page, and a
1200 x 630 crop to public/img/stories/og/<name>.jpg for a link's preview.

<name> is the master's file name without its number:
25_shaheed_singh_rear_view.jpg -> shaheed-singh-rear-view. Which story uses
which picture is tools/vichar/story_pictures.json, read by the website's
build and held equal to the app's `storyPictures` by a test. The masters are
not in git; what this writes is.
"""
import os
import re
import sys

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
APP = os.path.join(ROOT, "assets", "vichar", "stories")
SITE = os.path.join(ROOT, "public", "img", "stories")


def inset_of(im: Image.Image) -> int:
    """How far in the white corner reaches, read on the diagonal from each
    corner, plus a margin so no antialiased edge is left."""
    w, h = im.size
    white = lambda p: min(p) > 240
    reach = 0
    for sx, sy, dx, dy in ((0, 0, 1, 1), (w - 1, 0, -1, 1), (0, h - 1, 1, -1), (w - 1, h - 1, -1, -1)):
        d = next((i for i in range(min(w, h) // 2) if not white(im.getpixel((sx + dx * i, sy + dy * i)))), 0)
        reach = max(reach, d)
    return reach + max(3, round(min(w, h) / 150))


def name_of(path: str) -> str:
    base = os.path.splitext(os.path.basename(path))[0]
    return re.sub(r"^\d+_", "", base).replace("_", "-")


def trimmed(path: str) -> Image.Image:
    im = Image.open(path).convert("RGB")
    w, h = im.size
    i = inset_of(im)
    return im.crop((i, i, w - i, h - i))


def cover(im: Image.Image, w: int, h: int, y_bias: float = 0.5) -> Image.Image:
    """Scales to fill w x h and crops, keeping the top when y_bias < 0.5."""
    s = max(w / im.width, h / im.height)
    im = im.resize((round(im.width * s), round(im.height * s)), Image.LANCZOS)
    left = (im.width - w) // 2
    top = round((im.height - h) * y_bias)
    return im.crop((left, top, left + w, top + h))


def save(im: Image.Image, path: str, quality: int) -> None:
    os.makedirs(os.path.dirname(path), exist_ok=True)
    im.save(path, quality=quality, optimize=True, progressive=True)


def build_app(path: str) -> str:
    im = trimmed(path)
    side = min(im.size)
    im = cover(im, side, side)
    if side > 600:
        im = im.resize((600, 600), Image.LANCZOS)
    out = os.path.join(APP, name_of(path) + ".jpg")
    save(im, out, 88)
    return out


def build_site(path: str) -> str:
    im = trimmed(path)
    if im.width > 1200:
        im = im.resize((1200, round(im.height * 1200 / im.width)), Image.LANCZOS)
    out = os.path.join(SITE, name_of(path) + ".jpg")
    save(im, out, 82)
    # A face of light sits in the upper part of most pictures; keep it.
    save(cover(im, 1200, 630, y_bias=0.3), os.path.join(SITE, "og", name_of(path) + ".jpg"), 82)
    return out


def main(args: list[str]) -> int:
    mode, dirs = args[0], args[1:]
    build = {"--app": build_app, "--site": build_site}[mode]
    for d in dirs:
        for f in sorted(os.listdir(d)):
            if f.lower().endswith((".png", ".jpg", ".jpeg", ".webp")):
                out = build(os.path.join(d, f))
                print(f"{f} -> {os.path.relpath(out, ROOT)} {Image.open(out).size}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
