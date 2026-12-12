#!/bin/bash
# A bar for an Ideas build that can say YES. A critic asked for its ten weakest points never passes anything
# (~50 rounds, 12-12), so this asks a question with an end: shown our hero among seven real LEGO Ideas entries
# that reached 10,000 supporters or a Staff Pick, where does a fresh judge rank it?
#
#   tools/ideas_rank.sh HERO.png [OUT]
#
# Three trials. Each is HERO plus seven pool pictures in a fresh shuffled order under the letters A-H, every
# picture trimmed to the model, set on the same white margin and saved alike, so neither framing nor file
# says which is ours. A fresh read-only Claude Code session per trial, run in a folder holding only A.jpg..H.jpg,
# ranks all eight by "which would you most want to see on the LEGO Ideas front page", one line of reason each.
# The session is never told that one of them is ours. Prints our rank in each trial and the median:
# PASS = median 4 or better of 8 (exit 0), FAIL exit 1, a trial with no usable ranking exit 2.
#
# The pool is real fans' pictures: it lives only in a git-ignored results folder, never in the repo.
#   IDEAS_POOL=DIR      pool.tsv (file, title, supporters, url) and the crops it names
#                       (default bench/results/ideasrank-2026-12-12/pool of the main checkout)
#   IDEAS_HOLDOUT=FILE  leave this pool picture out of the seven (calibrating with a pool picture as HERO)
#   IDEAS_TRIALS=3  IDEAS_SEED=N (replays a run's draws)  IDEAS_MODEL=opus
#   IDEAS_DRY=1         build the trials and print their keys, run no session
set -u
[ $# -ge 1 ] && [ -f "$1" ] || { echo "usage: $0 HERO.png [OUT]" >&2; exit 64; }
R=$(dirname "$(git -C "$(dirname "$0")" rev-parse --path-format=absolute --git-common-dir)")
POOL=$(readlink -f "${IDEAS_POOL:-$R/bench/results/ideasrank-2026-12-12/pool}")
[ -f "$POOL/pool.tsv" ] || { echo "no pool: $POOL/pool.tsv" >&2; exit 64; }
HERO=$(readlink -f "$1")
TAG=$(echo "$HERO" | awk -F/ '{print $(NF-2) "-" $(NF-1)}')
OUT=$(readlink -m "${2:-$(dirname "$POOL")/runs/${TAG}_$(date -u +%m%dT%H%M%S)}")
TRIALS=${IDEAS_TRIALS:-3}
SEED=${IDEAS_SEED:-$(od -An -N4 -tu4 /dev/urandom | tr -d ' ')}
mkdir -p "$OUT"
# The sessions' folders sit apart from OUT, so no key is next to the pictures.
PICS=$(mktemp -d "${TMPDIR:-/tmp}/ideasrank.XXXXXX")

# Build the trials: OUT/tN.key (letter, name) and PICS/tN/{A..H}.jpg.
python3 - "$HERO" "$POOL" "$OUT" "$PICS" "$TRIALS" "$SEED" "${IDEAS_HOLDOUT:-}" <<'PY' || exit 2
import csv, os, random, sys
from PIL import Image, ImageChops
hero, pool, out, pics, trials, seed, holdout = sys.argv[1:8]
rows = [r for r in csv.DictReader(open(os.path.join(pool, "pool.tsv")), delimiter="\t")]
names = [r["file"] for r in rows if r["file"] != os.path.basename(holdout)]
if len(names) < 7:
    sys.exit(f"the pool has {len(names)} pictures to draw from; a trial needs 7")

def normal(path):
    """Trim to the model on its ground, set it on a white margin, long side 1000 px: every picture alike."""
    im = Image.open(path).convert("RGB")
    w, h = im.size
    corners = [im.getpixel(p) for p in ((0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1))]
    ground = tuple(sorted(c[i] for c in corners)[1] for i in range(3))
    diff = ImageChops.difference(im, Image.new("RGB", im.size, ground)).convert("L").point(lambda v: 255 if v > 24 else 0)
    box = diff.getbbox() or (0, 0, w, h)
    im = im.crop(box)
    if ground != (255, 255, 255):
        im = Image.composite(Image.new("RGB", im.size, (255, 255, 255)), im, diff.crop(box).point(lambda v: 255 - v))
    side = max(im.size)
    pad = round(side * 0.04)
    canvas = Image.new("RGB", (im.width + 2 * pad, im.height + 2 * pad), (255, 255, 255))
    canvas.paste(im, (pad, pad))
    k = 1000 / max(canvas.size)
    return canvas.resize((round(canvas.width * k), round(canvas.height * k)), Image.LANCZOS)

rng = random.Random(int(seed))
cache = {}
for t in range(1, int(trials) + 1):
    entries = [("CANDIDATE", hero)] + [(n, os.path.join(pool, n)) for n in rng.sample(names, 7)]
    rng.shuffle(entries)
    d = os.path.join(pics, f"t{t}")
    os.makedirs(d)
    with open(os.path.join(out, f"t{t}.key"), "w") as key:
        for letter, (name, path) in zip("ABCDEFGH", entries):
            if path not in cache:
                cache[path] = normal(path)
            cache[path].save(os.path.join(d, f"{letter}.jpg"), quality=90)
            key.write(f"{letter}\t{name}\n")
PY

read -r -d '' ASK <<'EOF'
You are the editor of the LEGO Ideas front page. This folder holds the main pictures of eight fan-designed LEGO
Ideas entries: A.jpg, B.jpg, C.jpg, D.jpg, E.jpg, F.jpg, G.jpg and H.jpg. Each is a building or scene with
figures. Open every picture with the Read tool before you answer.

Rank all eight by one question: which would you most want to see on the LEGO Ideas front page? Judge the model
itself: the idea, the design, the building technique, the detail and the charm, and how much fans would want it
as a set. Judge the model, not the picture: some are photographs and some are digital renders, and every one has
been cropped onto the same plain white ground.

Answer with exactly eight lines and nothing else, best first, each in this form:
1. X - one line of reason
where X is the picture's letter.
EOF

echo "ideas_rank: $(basename "$HERO") (seed $SEED${IDEAS_HOLDOUT:+, holdout $IDEAS_HOLDOUT}) -> $OUT"
if [ -n "${IDEAS_DRY:-}" ]; then
  for t in $(seq 1 "$TRIALS"); do echo "t$t: $(cut -f2 "$OUT/t$t.key" | paste -sd' ')"; done
  echo "pictures in $PICS"; exit 0
fi

# One trial: a fresh session in the pictures' folder; a reply with no usable ranking gets one more fresh session.
trial() {
  local t=$1 n
  for n in 1 2; do
    (cd "$PICS/t$t" && timeout 1200 env -u ANTHROPIC_API_KEY -u ANTHROPIC_AUTH_TOKEN claude -p "$ASK" \
      --model "${IDEAS_MODEL:-opus}" --tools Read --allowedTools Read --strict-mcp-config \
      --no-session-persistence > "$OUT/t$t.txt" 2> "$OUT/t$t.err" </dev/null)
    [ "$(grep -oE '^ *[1-8]\. *\**[A-H]\b' "$OUT/t$t.txt" | grep -oE '[A-H]' | sort -u | wc -l)" = 8 ] && return 0
    cp "$OUT/t$t.txt" "$OUT/t$t.try$n.txt"
  done
  return 1
}
pids=()
for t in $(seq 1 "$TRIALS"); do trial "$t" & pids+=($!); done
for p in "${pids[@]}"; do wait "$p"; done
cp -r "$PICS"/t* "$OUT"/ && rm -rf "$PICS"

python3 - "$OUT" "$TRIALS" <<'PY'
import os, re, statistics, sys
out, trials = sys.argv[1], int(sys.argv[2])
ranks, lines = [], []
for t in range(1, trials + 1):
    key = dict(l.rstrip("\n").split("\t") for l in open(os.path.join(out, f"t{t}.key")))
    order, why = [], {}
    for l in open(os.path.join(out, f"t{t}.txt")):
        m = re.match(r"\s*([1-8])\.\s*\**([A-H])\b\**\s*[-:–—]*\s*(.*)", l)
        if m and m[2] not in order:
            order.append(m[2]); why[m[2]] = m[3].strip()
    if len(order) != 8:
        lines.append(f"t{t}: no usable ranking (see t{t}.txt)"); continue
    us = [k for k, v in key.items() if v == "CANDIDATE"][0]
    rank = order.index(us) + 1
    ranks.append(rank)
    lines.append(f"t{t}: ours {us} ranked {rank} of 8 - {why[us]}")
    lines.append("    " + "  ".join(f"{i}.{key[c]}" for i, c in enumerate(order, 1)))
if len(ranks) < trials:
    verdict, code = f"ranks {ranks}: {trials - len(ranks)} trial(s) unusable", 2
else:
    med = statistics.median(ranks)
    verdict = f"ranks {' '.join(map(str, ranks))}, median {med:g}: " + ("PASS" if med <= 4 else "FAIL") + " (pass = median 4 or better of 8)"
    code = 0 if med <= 4 else 1
text = "\n".join(lines + [verdict])
print(text)
open(os.path.join(out, "result.txt"), "w").write(text + "\n")
sys.exit(code)
PY
