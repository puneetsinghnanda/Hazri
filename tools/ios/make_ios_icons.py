#!/usr/bin/env python3
"""Draws the iPhone app icon set and launch image from the launcher's own mark.

The same mark, colours and inset as the Play Store icon (tools/store/build.js,
`make_icons.draw_mark`), on the opaque light background: the App Store refuses
an icon with transparency, and iOS rounds the corners itself.

    python3 tools/ios/make_ios_icons.py
"""
import json
import os
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "content_pipeline"))
from make_icons import BG, KESRI, NAVY, draw_mark  # noqa: E402

SET = os.path.join(ROOT, "ios", "Runner", "Assets.xcassets", "AppIcon.appiconset")


def main() -> int:
    with open(os.path.join(SET, "Contents.json"), encoding="utf-8") as fh:
        contents = json.load(fh)
    master = draw_mark(1024, inset=0.66, background=BG, arc_colour=NAVY, sun_colour=KESRI).convert("RGB")
    done = set()
    for image in contents["images"]:
        name = image["filename"]
        if name in done:
            continue
        done.add(name)
        points = float(image["size"].split("x")[0])
        px = round(points * int(image["scale"][0]))
        master.resize((px, px), resample=3).save(os.path.join(SET, name))  # 3 = BICUBIC
        print(f"{name}  {px}px")
    # The launch screen: Android's splash mark (make_icons.py) at 96 pt on the
    # night sky, which LaunchScreen.storyboard paints (#0C0F24).
    launch = os.path.join(ROOT, "ios", "Runner", "Assets.xcassets", "LaunchImage.imageset")
    for scale, name in [(1, "LaunchImage.png"), (2, "LaunchImage@2x.png"), (3, "LaunchImage@3x.png")]:
        draw_mark(96 * scale, inset=0.8, background=None,
                  arc_colour=(243, 239, 230, 255), sun_colour=(242, 162, 78, 255)).save(os.path.join(launch, name))
    print("launch image written")
    return 0


if __name__ == "__main__":
    sys.exit(main())
