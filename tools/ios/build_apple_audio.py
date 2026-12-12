#!/usr/bin/env python3
"""Makes the iPhone's copy of every recording Hazri ships as Ogg Opus.

iOS cannot play Ogg (AVPlayer has no demuxer for it), so the iPhone build
carries an AAC copy of each recitation and live loop under the same name with
`.m4a` (ARCHITECTURE §1.4, 2026-12-12). Android is untouched: its build never
sees these files.

    assets/audio/<slug>.ogg  ->  ios/audio/assets/audio/<slug>.m4a
    assets/live/<id>.ogg     ->  ios/audio/assets/live/<id>.m4a
    public/audio/<slug>.ogg  ->  public/audio/<slug>.m4a   (downloaded once)

`codemagic.yaml` copies `ios/audio/assets/` over `assets/` and removes the
Ogg files before `flutter build ipa`, so the iPhone app holds only the AAC.

Mono AAC-LC at 64 kbps, 48 kHz: what the recitations were before they moved
to Opus on 2026-11-19, when the timings were shown to match the Opus files to
the millisecond. ffmpeg's MP4 muxer writes an edit list for the encoder's
priming samples, so the iPhone plays each file from its first real sample
and a live loop's length stays sample-exact (test/tools/apple_audio_test.dart
holds every copy to its Ogg's length).

Run after any recording changes, then rebuild content.db, which records the
downloaded copies' size and SHA-256:

    python3 tools/ios/build_apple_audio.py
    /usr/bin/python3 tools/content_pipeline/build_content_db.py
"""
import json
import os
import subprocess
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
BUNDLED = ["assets/audio", "assets/live"]
APPLE_ROOT = os.path.join(ROOT, "ios", "audio")


def pairs():
    for rel in BUNDLED:
        src_dir = os.path.join(ROOT, rel)
        for name in sorted(os.listdir(src_dir)):
            if name.endswith(".ogg"):
                yield (os.path.join(src_dir, name),
                       os.path.join(APPLE_ROOT, rel, name[:-4] + ".m4a"))
    with open(os.path.join(ROOT, "tools", "audio_pipeline", "downloads.json"), encoding="utf-8") as fh:
        for slug in json.load(fh)["downloads"]:
            src = os.path.join(ROOT, "public", "audio", f"{slug}.ogg")
            if os.path.exists(src):
                yield src, src[:-4] + ".m4a"


def convert(src: str, dst: str) -> None:
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    subprocess.run(
        ["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", src,
         "-map", "0:a:0", "-ac", "1", "-ar", "48000", "-c:a", "aac", "-b:a", "64k",
         "-map_metadata", "-1", "-movflags", "+faststart", "-fflags", "+bitexact",
         "-flags:a", "+bitexact", dst],
        check=True,
    )


def main() -> int:
    only = set(sys.argv[1:])
    for src, dst in pairs():
        if only and os.path.basename(src)[:-4] not in only:
            continue
        convert(src, dst)
        print(f"{os.path.relpath(dst, ROOT)}  {os.path.getsize(dst) / 1e6:.1f} MB")
    return 0


if __name__ == "__main__":
    sys.exit(main())
