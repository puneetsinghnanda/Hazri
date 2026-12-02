#!/usr/bin/env bash
# Builds docs/marketing/promo-video-01 into OUT (default: ./promo-out). See README.md.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd); ROOT=$(cd "$HERE/../.." && pwd); OUT=${OUT:-$PWD/promo-out}; PY=${PY:-python3}
mkdir -p "$OUT/web" "$OUT/vo" "$OUT/screens"; cp "$HERE"/*.py "$HERE"/*.js "$HERE"/*.json "$OUT/"; cp "$HERE/web/video.html" "$OUT/web/"
cd "$OUT"
node shots.js 123-SimranCounts 121-NitnemTinted 102-SangatHome 104-GroupGlobe 111-SaakhiLibrary 114-QuizQuestion 106-GoalPlanner
cp screens/*.png web/; for f in BalooPaaji2-Bold BalooPaaji2-SemiBold BalooPaaji2-Medium NotoSerifGurmukhi-SemiBold NotoSerifGurmukhi-Medium Mukta-SemiBold Mukta-Bold; do cp "$ROOT/assets/fonts/$f.ttf" web/; done
cp "$ROOT/assets/saakhi/anand-bhaya-meri-maaye/cover.webp" web/saakhi1.webp; cp "$ROOT/assets/saakhi/bhai-lalo-malik-bhago/p3.webp" web/saakhi2.webp; cp "$ROOT/assets/vichar/dawn.jpg" web/
[ -n "${SKIP_VOICE:-}" ] || HF_HUB_DISABLE_XET=1 $PY takes.py     # best take of each line into vo/
echo "then: timeline, mix.py, frames.js, ffmpeg mix: see README.md"
