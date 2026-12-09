#!/usr/bin/env python3
"""The text the admin's caption check compares against (23-live-captions LC1).

Reads every bani's Gurmukhi from content/source/ (never typed by hand, CLAUDE.md
rule 3) and writes functions/src/live/gurbani-text.json: one string per bani,
its lines normalised as captions.ts normalises a caption (Gurmukhi letters and
signs only, no spaces, dandas or numerals) and joined with "|", so a caption
is found when it is a run of letters inside one bani.
"""
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(ROOT, "content", "source")
OUT = os.path.join(ROOT, "functions", "src", "live", "gurbani-text.json")

# Gurmukhi block, less its digits (U+0A66-U+0A6F); ੴ (U+0A74) stays.
KEEP = re.compile(r"[ਁ-੥ੰ-੿]")


def norm(s: str) -> str:
    return "".join(KEEP.findall(s))


def main() -> int:
    out = {}
    for name in sorted(os.listdir(SRC)):
        if not name.endswith(".json"):
            continue
        with open(os.path.join(SRC, name), encoding="utf-8") as f:
            d = json.load(f)
        lines = d.get("lines") if isinstance(d, dict) else None
        if not isinstance(lines, list):
            continue
        texts = []
        for line in lines:
            t = (line.get("text") or {}).get("gurmukhi_plain") or (line.get("text") or {}).get("gurmukhi")
            if t:
                n = norm(t)
                if n:
                    texts.append(n)
        if texts:
            out[name[:-5].replace("_", "-")] = "|".join(texts)
    with open(OUT, "w", encoding="utf-8") as f:
        json.dump(out, f, ensure_ascii=False, sort_keys=True)
        f.write("\n")
    print(f"{OUT}: {len(out)} banis, {sum(len(v) for v in out.values())} letters")
    return 0


if __name__ == "__main__":
    sys.exit(main())
