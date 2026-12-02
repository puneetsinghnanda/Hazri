"""Draws the options for New and Trending labels on the saakhis (owner,
2026-12-02: the dark blue New label of build 357 did not please; "create some
UX design to showcase how to show New, trending etc.").

Each option is the Saakhis library as it ships (newest first, SK16) and
Today's row of small covers, with two saakhis New and one Trending.

    python3 tools/design/review_saakhi_labels.py

Writes design/review/saakhi-labels/ (one HTML board) and, with Playwright,
design/review/saakhi-labels-options.png. Not on the canvas until one is
chosen.
"""
import json
import os
import subprocess

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "design", "review", "saakhi-labels")
FONTS = os.path.join(ROOT, "assets", "fonts")

# Newest first, as the library lists them (SK16).
ORDER = ["the-two-pots-of-sweets", "the-shield-of-ardaas", "the-saint-soldier",
         "why-was-the-hut-broken", "anand-bhaya-meri-maaye", "bhai-lalo-malik-bhago"]
NEW = {"the-two-pots-of-sweets", "the-shield-of-ardaas"}
TRENDING = {"bhai-lalo-malik-bhago"}
MINUTES = {"the-two-pots-of-sweets": 6, "the-shield-of-ardaas": 6, "the-saint-soldier": 3,
           "why-was-the-hut-broken": 3, "anand-bhaya-meri-maaye": 4, "bhai-lalo-malik-bhago": 3}


def saakhi(sid):
    d = json.load(open(os.path.join(ROOT, "content", "source", "saakhi", f"{sid}.json"), encoding="utf-8"))
    return {"id": sid, "pa": d["title"]["pa"], "en": d["title"]["en"], "pages": len(d["pages"]),
            "cover": f"file://{ROOT}/assets/saakhi/{sid}/cover.webp", "min": MINUTES[sid]}


SAAKHIS = [saakhi(s) for s in ORDER]

FLAME = ('<svg width="{s}" height="{s}" viewBox="0 0 24 24" fill="currentColor"><path d="M13.5 2c.5 3-1 4.6-2.4 6.1'
         'C9.6 9.7 8 11.4 8 14a4 4 0 0 0 8 0c0-1.3-.5-2.3-1.1-3.2 2 .8 3.6 2.8 3.6 5.4A6.5 6.5 0 0 1 12 22.6'
         ' 6.5 6.5 0 0 1 5.5 16.2c0-4.6 3.3-6.8 5.4-9.2C12.3 5.4 13.3 3.9 13.5 2z"/></svg>')
SPARK = ('<svg width="{s}" height="{s}" viewBox="0 0 24 24" fill="currentColor"><path d="M12 2l2.2 6.3L20.5 10'
         'l-6.3 2.2L12 18.5l-2.2-6.3L3.5 10l6.3-1.7z"/></svg>')
UP = ('<svg width="{s}" height="{s}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.6" '
      'stroke-linecap="round" stroke-linejoin="round"><path d="M3 17l6-6 4 4 8-8"/><path d="M15 7h6v6"/></svg>')
HEART = ('<svg width="14" height="14" viewBox="0 0 24 24" fill="#E0574A"><path d="M12 21s-7.5-4.6-9.6-9.2'
         'C.9 8.4 3 4.5 6.7 4.5c2.1 0 3.6 1.2 5.3 3 1.7-1.8 3.2-3 5.3-3 3.7 0 5.8 3.9 4.3 7.3C19.5 16.4 12 21 12 21z"/></svg>')

CSS = f"""
@font-face{{font-family:Mukta;src:url(file://{FONTS}/Mukta-Regular.ttf);font-weight:400}}
@font-face{{font-family:Mukta;src:url(file://{FONTS}/Mukta-SemiBold.ttf);font-weight:600}}
@font-face{{font-family:Mukta;src:url(file://{FONTS}/Mukta-Bold.ttf);font-weight:700}}
@font-face{{font-family:Gur;src:url(file://{FONTS}/NotoSerifGurmukhi-Medium.ttf)}}
@font-face{{font-family:Play;src:url(file://{FONTS}/PlayfairDisplay-SemiBold.ttf)}}
*{{box-sizing:border-box;margin:0}}
body{{background:#DAD9E3;font-family:Mukta,sans-serif;padding:28px;width:{4*420+28*2}px;color:#1B1D3A}}
h1{{font:700 26px Mukta;margin:0 0 4px}} .sub{{color:#4D5070;font-size:15px;margin-bottom:22px;max-width:1500px}}
.board{{display:flex;gap:30px;align-items:flex-start}}
.opt{{width:390px}} .opt h2{{font:700 19px Mukta;margin:0 0 2px}} .opt p{{font-size:13.5px;color:#4D5070;min-height:58px;margin-bottom:10px;line-height:1.4}}
.phone{{width:390px;height:844px;background:#F4F3F8;border-radius:34px;overflow:hidden;box-shadow:0 18px 40px rgba(27,29,58,.18);position:relative}}
.bar{{height:96px;padding:46px 20px 0;display:flex;align-items:center;gap:12px;font:700 22px Mukta}}
.list{{padding:4px 16px;display:flex;flex-direction:column;gap:12px}}
.card{{background:#fff;border-radius:20px;padding:10px;display:flex;gap:14px;box-shadow:0 1px 2px rgba(27,29,58,.06),0 10px 28px rgba(27,29,58,.07);position:relative}}
.cov{{width:78px;height:118px;border-radius:14px;background-size:cover;background-position:center;position:relative;flex:none;overflow:hidden}}
.pa{{font:15px Gur;color:#4D5070;line-height:1.35;display:flex;justify-content:space-between}}
.en{{font:19px Play;line-height:1.2;color:#1B1D3A}}
.meta{{font-size:12.5px;color:#85879F;margin-top:2px}}
.chips{{display:flex;gap:8px;margin-top:9px}}
.chip{{height:36px;border-radius:18px;padding:0 13px;display:flex;align-items:center;font-weight:600;font-size:13.5px}}
.listen{{background:#FBE8D2;color:#9A4F00}} .read{{background:#ECEBF3;color:#4D5070}}
.today{{position:absolute;left:0;right:0;bottom:0;padding:14px 16px 22px;background:#F4F3F8;border-top:1px solid #E1E1EA}}
.today .t{{font-size:12px;font-weight:700;color:#85879F;letter-spacing:.06em;margin-bottom:8px}}
.minis{{display:flex;gap:9px}}
.mini{{width:80px;height:118px;border-radius:13px;background-size:cover;background-position:center;position:relative;overflow:hidden}}
.mini .nm{{position:absolute;left:0;right:0;bottom:0;padding:16px 6px 6px;background:linear-gradient(transparent,rgba(0,0,0,.7));color:#fff;font-size:10.5px;font-weight:700;line-height:1.15}}
.mini .tm{{position:absolute;left:5px;top:5px;background:rgba(0,0,0,.55);color:#fff;font-size:9.5px;font-weight:700;border-radius:8px;padding:1px 6px}}
.sec{{font-size:12px;font-weight:700;color:#85879F;letter-spacing:.07em;margin:6px 4px -2px}}
"""


def cover_html(s, extra=""):
    return f'<div class="cov" style="background-image:url({s["cover"]})">{extra}</div>'


def card(s, cover_extra="", title_extra="", meta_extra="", card_style="", after=""):
    fav = HEART if s["id"] == "anand-bhaya-meri-maaye" else ""
    return (f'<div class="card" style="{card_style}">{cover_html(s, cover_extra)}<div style="flex:1;min-width:0;padding-top:3px">'
            f'{title_extra}<div class="pa"><span>{s["pa"]}</span>{fav}</div><div class="en">{s["en"]}</div>'
            f'<div class="meta">{meta_extra}{s["pages"]} pages · Punjabi narration</div>'
            f'<div class="chips"><div class="chip listen">Listen · {s["min"]} min</div><div class="chip read">Read</div></div>'
            f'</div>{after}</div>')


def phone(list_html, minis_html):
    return (f'<div class="phone"><div class="bar"><span style="font-size:22px">←</span>Saakhis</div>'
            f'<div class="list">{list_html}</div>'
            f'<div class="today"><div class="t">ON TODAY · MORE SAAKHIS</div><div class="minis">{minis_html}</div></div></div>')


def minis(label_fn):
    out = []
    for s in SAAKHIS[:3] + [SAAKHIS[5]]:
        out.append(f'<div class="mini" style="background-image:url({s["cover"]})"><span class="tm">{s["min"]} min</span>'
                   f'{label_fn(s)}<div class="nm">{s["en"]}</div></div>')
    return "".join(out[:4])


# ---- A: ribbon across the cover's corner --------------------------------
def a_cover(s):
    if s["id"] in NEW:
        return ('<div style="position:absolute;top:12px;left:-26px;width:100px;transform:rotate(-45deg);'
                'background:linear-gradient(90deg,#E8891E,#D9730D);color:#fff;font-size:10px;font-weight:700;'
                'letter-spacing:.12em;text-align:center;padding:2px 0;box-shadow:0 2px 5px rgba(0,0,0,.3)">NEW</div>')
    if s["id"] in TRENDING:
        return ('<div style="position:absolute;top:14px;left:-28px;width:104px;transform:rotate(-45deg);'
                'background:#B3261E;color:#fff;font-size:9px;font-weight:700;letter-spacing:.08em;'
                'text-align:center;padding:2px 0;box-shadow:0 2px 5px rgba(0,0,0,.3)">TRENDING</div>')
    return ""


def a_mini(s):
    if s["id"] in NEW or s["id"] in TRENDING:
        # Top right on Today's small covers, whose top left shows the time.
        return a_cover(s).replace("left:-26px", "right:-26px").replace("left:-28px", "right:-28px").replace("rotate(-45deg)", "rotate(45deg)")
    return ""


# ---- B: a tag above the title, off the picture --------------------------
def b_tag(s):
    if s["id"] in NEW:
        return (f'<div style="display:inline-flex;align-items:center;gap:4px;color:#2E7A57;background:#DCEFE5;'
                f'border-radius:7px;padding:1px 8px 1px 6px;font-size:11.5px;font-weight:700;margin-bottom:3px">'
                f'{SPARK.format(s=12)}New</div>')
    if s["id"] in TRENDING:
        return (f'<div style="display:inline-flex;align-items:center;gap:4px;color:#B4441B;background:#FDE4D8;'
                f'border-radius:7px;padding:1px 8px 1px 6px;font-size:11.5px;font-weight:700;margin-bottom:3px">'
                f'{FLAME.format(s=12)}Trending</div>')
    return ""


def b_mini(s):
    if s["id"] in NEW:
        return ('<span style="position:absolute;right:5px;top:5px;width:20px;height:20px;border-radius:10px;background:#2E7A57;'
                f'color:#fff;display:flex;align-items:center;justify-content:center;box-shadow:0 0 0 2px #fff">{SPARK.format(s=11)}</span>')
    if s["id"] in TRENDING:
        return ('<span style="position:absolute;right:5px;top:5px;width:20px;height:20px;border-radius:10px;background:#D9480F;'
                f'color:#fff;display:flex;align-items:center;justify-content:center;box-shadow:0 0 0 2px #fff">{FLAME.format(s=11)}</span>')
    return ""


# ---- C: a sticker band along the cover's foot ---------------------------
def c_cover(s):
    if s["id"] in NEW:
        return ('<div style="position:absolute;left:0;right:0;bottom:0;background:rgba(255,255,255,.94);color:#9A4F00;'
                f'font-size:10.5px;font-weight:700;letter-spacing:.1em;text-align:center;padding:3px 0;'
                f'display:flex;gap:3px;justify-content:center;align-items:center">{SPARK.format(s=10)}NEW</div>')
    if s["id"] in TRENDING:
        return ('<div style="position:absolute;left:0;right:0;bottom:0;background:#262C63;color:#FFC27E;'
                f'font-size:10px;font-weight:700;letter-spacing:.06em;text-align:center;padding:3px 0;'
                f'display:flex;gap:3px;justify-content:center;align-items:center">{FLAME.format(s=10)}TRENDING</div>')
    return ""


def c_mini(s):
    if s["id"] in NEW:
        return ('<div style="position:absolute;left:0;right:0;top:0;background:rgba(255,255,255,.94);color:#9A4F00;'
                'font-size:9.5px;font-weight:700;letter-spacing:.1em;text-align:center;padding:2px 0">NEW</div>')
    if s["id"] in TRENDING:
        return ('<div style="position:absolute;left:0;right:0;top:0;background:#262C63;color:#FFC27E;'
                'font-size:9px;font-weight:700;letter-spacing:.05em;text-align:center;padding:2px 0">TRENDING</div>')
    return ""


# ---- D: shelves instead of labels ---------------------------------------
def d_phone():
    def shelf_card(s, kind):
        badge = (f'<div style="display:flex;align-items:center;gap:4px;font-size:11px;font-weight:700;color:{"#9A4F00" if kind=="new" else "#B4441B"}">'
                 f'{(SPARK if kind=="new" else FLAME).format(s=11)}{"New" if kind=="new" else "Trending"}</div>')
        return (f'<div style="width:112px;flex:none"><div style="height:160px;border-radius:16px;background:url({s["cover"]}) center/cover;'
                f'box-shadow:0 6px 16px rgba(27,29,58,.18)"></div><div style="margin-top:6px">{badge}'
                f'<div style="font:15px Play;line-height:1.2">{s["en"]}</div><div class="meta">{s["min"]} min</div></div></div>')
    shelf = "".join(shelf_card(s, "new") for s in SAAKHIS if s["id"] in NEW)
    shelf += "".join(shelf_card(s, "trend") for s in SAAKHIS if s["id"] in TRENDING)
    rest = "".join(card(s) for s in [x for x in SAAKHIS if x["id"] not in NEW and x["id"] not in TRENDING][:3])
    body = (f'<div class="sec">NEW AND TRENDING</div><div style="display:flex;gap:12px;padding:4px 2px 6px">{shelf}</div>'
            f'<div class="sec">ALL SAAKHIS</div>{rest}')
    return phone(body, minis(b_mini))


def opt(title, text, ph):
    return f'<div class="opt"><h2>{title}</h2><p>{text}</p>{ph}</div>'


# ---- E: a bookmark hanging from the cover, the word in the meta line ------
def e_mark(s, size=1.0):
    if s["id"] not in NEW and s["id"] not in TRENDING:
        return ""
    col = "#D9730D" if s["id"] in NEW else "#B3261E"
    ic = (SPARK if s["id"] in NEW else FLAME).format(s=int(12 * size))
    w, h = int(24 * size), int(34 * size)
    return (f'<div style="position:absolute;right:{int(8*size)}px;top:0;width:{w}px;height:{h}px;background:{col};color:#fff;'
            f'clip-path:polygon(0 0,100% 0,100% 100%,50% 78%,0 100%);display:flex;justify-content:center;'
            f'padding-top:{int(6*size)}px;filter:drop-shadow(0 2px 3px rgba(0,0,0,.3))">{ic}</div>')


def e_meta(s):
    if s["id"] in NEW:
        return '<b style="color:#C2620A">New</b> · '
    if s["id"] in TRENDING:
        return '<b style="color:#B3261E">Trending</b> · '
    return ""


# ---- F: frosted glass on the picture -------------------------------------
def f_pill(s, small=False):
    if s["id"] not in NEW and s["id"] not in TRENDING:
        return ""
    ic = (SPARK if s["id"] in NEW else FLAME).format(s=9 if small else 11)
    word = "New" if s["id"] in NEW else "Trending"
    pos = "right:5px;top:5px" if small else "left:6px;top:6px"
    tint = "rgba(255,255,255,.28)" if s["id"] in NEW else "rgba(179,38,30,.55)"
    return (f'<div style="position:absolute;{pos};display:flex;align-items:center;gap:3px;padding:{"1px 6px" if small else "2px 8px"};'
            f'border-radius:20px;background:{tint};backdrop-filter:blur(8px);-webkit-backdrop-filter:blur(8px);'
            f'border:1px solid rgba(255,255,255,.55);color:#fff;font-size:{9.5 if small else 11}px;font-weight:700;'
            f'text-shadow:0 1px 2px rgba(0,0,0,.4)">{ic}{word}</div>')


# ---- G: a ring round the cover, the word on the ring ---------------------
RING_NEW = "linear-gradient(135deg,#F7B23B,#D9730D 55%,#E0574A)"
RING_TREND = "linear-gradient(135deg,#FF8A3D,#B3261E)"


def g_cover(s, w=78, h=118, radius=14, small=False):
    flagged = s["id"] in NEW or s["id"] in TRENDING
    if not flagged:
        return None
    ring = RING_NEW if s["id"] in NEW else RING_TREND
    word = "NEW" if s["id"] in NEW else "TRENDING"
    col = "#D9730D" if s["id"] in NEW else "#B3261E"
    return (f'<div style="position:relative;flex:none;width:{w}px;height:{h}px;padding:2.5px;border-radius:{radius+3}px;background:{ring}">'
            f'<div style="width:100%;height:100%;border-radius:{radius}px;border:2px solid #fff;background:url({s["cover"]}) center/cover"></div>'
            f'<div style="position:absolute;left:50%;bottom:-7px;transform:translateX(-50%);background:{col};color:#fff;'
            f'font-size:{8.5 if small else 9.5}px;font-weight:700;letter-spacing:.08em;padding:1px 7px;border-radius:6px;'
            f'border:2px solid #fff;white-space:nowrap">{word}</div></div>')


def g_card(s):
    ring = g_cover(s)
    html = card(s)
    if ring:
        html = html.replace(cover_html(s), ring, 1)
    return html


def g_minis():
    out = []
    for s in SAAKHIS[:3] + [SAAKHIS[5]]:
        inner = f'<span class="tm">{s["min"]} min</span><div class="nm">{s["en"]}</div>'
        if s["id"] not in NEW and s["id"] not in TRENDING:
            out.append(f'<div class="mini" style="background-image:url({s["cover"]})">{inner}</div>')
            continue
        ring = RING_NEW if s["id"] in NEW else RING_TREND
        word = "NEW" if s["id"] in NEW else "TRENDING"
        col = "#D9730D" if s["id"] in NEW else "#B3261E"
        out.append(f'<div style="position:relative;flex:none;width:80px;height:118px;padding:2.5px;border-radius:15px;background:{ring}">'
                   f'<div class="mini" style="width:100%;height:100%;border:2px solid #fff;border-radius:12px;'
                   f'background-image:url({s["cover"]})">{inner}</div>'
                   f'<div style="position:absolute;left:50%;bottom:-7px;transform:translateX(-50%);background:{col};color:#fff;'
                   f'font-size:8.5px;font-weight:700;letter-spacing:.08em;padding:1px 7px;border-radius:6px;'
                   f'border:2px solid #fff;white-space:nowrap">{word}</div></div>')
    return "".join(out)


# ---- H: the newest as a hero, the word in colour on the others -----------
def h_phone():
    s0 = SAAKHIS[0]
    hero = (f'<div class="card" style="flex-direction:column;gap:0;padding:0;overflow:hidden">'
            f'<div style="height:150px;background:url({s0["cover"]}) center 30%/cover;position:relative">'
            f'<div style="position:absolute;inset:0;background:linear-gradient(transparent 40%,rgba(0,0,0,.65))"></div>'
            f'<div style="position:absolute;left:14px;top:12px;background:#fff;color:#C2620A;font-size:11px;font-weight:700;'
            f'border-radius:8px;padding:2px 8px;display:flex;gap:4px;align-items:center">{SPARK.format(s=11)}Just added</div>'
            f'<div style="position:absolute;left:14px;bottom:10px;color:#fff"><div style="font:14px Gur;opacity:.9">{s0["pa"]}</div>'
            f'<div style="font:21px Play">{s0["en"]}</div></div></div>'
            f'<div style="display:flex;gap:8px;padding:10px 12px 12px;align-items:center">'
            f'<div class="chip listen">Listen · {s0["min"]} min</div><div class="chip read">Read</div>'
            f'<div class="meta" style="margin-left:auto">{s0["pages"]} pages</div></div></div>')
    rest = "".join(card(s, meta_extra=e_meta(s)) for s in [SAAKHIS[1], SAAKHIS[5], SAAKHIS[2]])
    return phone(hero + rest, minis(b_mini))


def page(title, board):
    return (f'<!doctype html><html><head><meta charset="utf-8"><style>{CSS}</style></head><body>'
            f'<h1>{title}</h1>'
            f'<div class="sub">The library as it ships, newest first. Two New (the last added), one Trending '
            f'(Bhai Lalo, for the picture). Bottom: Today\'s small covers with the same label. '
            f'In Punjabi and Hindi the words follow the app\'s language (ਨਵੀਂ, ਚਰਚਾ ਵਿੱਚ / नई, चर्चा में).</div>'
            f'<div class="board">{board}</div></body></html>')


def build():
    four = SAAKHIS[:3] + [SAAKHIS[5]]  # two New, one plain, the Trending one
    a = phone("".join(card(s, cover_extra=a_cover(s)) for s in four), minis(a_mini))
    b = phone("".join(card(s, title_extra=b_tag(s)) for s in four), minis(b_mini))
    c = phone("".join(card(s, cover_extra=c_cover(s)) for s in four), minis(c_mini))
    d = d_phone()
    return page("Saakhis · New and Trending labels", "".join([
        opt("A · Corner ribbon", "A sash across the cover's corner: saffron NEW, red TRENDING. Loud, reads at a glance; "
            "covers a little of the picture.", a),
        opt("B · Tag beside the title", "A small soft pill over the name, off the picture: green ✦ New, "
            "orange-red flame Trending. Quietest; on Today a round dot on the cover.", b),
        opt("C · Sticker along the cover's foot", "A band across the bottom of the cover like a bookshop sticker: "
            "white NEW, navy TRENDING with a flame. The picture's face stays clear.", c),
        opt("D · A shelf, no labels on the list", "New and Trending as a row of large covers at the top, "
            "then All saakhis as now. The list itself stays clean; Today uses B's dots.", d),
    ]))


def build_more():
    four = SAAKHIS[:3] + [SAAKHIS[5]]
    e = phone("".join(card(s, cover_extra=e_mark(s), meta_extra=e_meta(s)) for s in four),
              minis(lambda s: e_mark(s, 0.8)))
    f = phone("".join(card(s, cover_extra=f_pill(s)) for s in four), minis(lambda s: f_pill(s, small=True)))
    g = phone("".join(g_card(s) for s in four), g_minis())
    h = h_phone()
    return page("Saakhis · New and Trending labels, more options", "".join([
        opt("E · Bookmark", "A ribbon bookmark hangs from the cover's top edge, saffron with ✦ for New, red with a flame "
            "for Trending; the word itself sits first in the grey line, in colour.", e),
        opt("F · Frosted glass", "A see-through pill on the picture, blurred behind: clear glass for New, red glass "
            "for Trending. Modern and light; the picture shows through.", f),
        opt("G · Ring round the cover", "A warm gradient ring round the cover with the word on the ring, like a "
            "story you have not seen yet. Saffron for New, red for Trending; the same on Today.", g),
        opt("H · Newest as a hero", "The newest saakhi as a wide card at the top, Just added. The others say "
            "New or Trending in colour in their grey line; Today uses B's dots.", h),
    ]))


# ---- G in other colours (owner, 2026-12-02: "I liked G but color should be different")
PALETTES = [
    ("G1 · Navy and gold", "Hazri's own navy for New, gold for Trending: the app bar's colours.",
     ("linear-gradient(135deg,#4A55A8,#262C63)", "#262C63"), ("linear-gradient(135deg,#F5C451,#C8961E)", "#A87A0C")),
    ("G2 · Green and saffron", "Fresh green for New, Hazri's saffron for Trending.",
     ("linear-gradient(135deg,#5BC08A,#2E7A57)", "#2E7A57"), ("linear-gradient(135deg,#F7B23B,#D9730D)", "#D9730D")),
    ("G3 · Teal and coral", "Cool teal for New, warm coral for Trending; softer than G's red.",
     ("linear-gradient(135deg,#4FC1D3,#1F7A8C)", "#1F7A8C"), ("linear-gradient(135deg,#FF9A7A,#E0574A)", "#D9483B")),
    ("G4 · Blue and orange", "A bright sky blue for New, flame orange for Trending: the most contrast.",
     ("linear-gradient(135deg,#5AA9FF,#2F6FE0)", "#2F6FE0"), ("linear-gradient(135deg,#FFB04A,#F0640F)", "#E0590A")),
    ("G5 · Violet and pink", "Violet for New, rose pink for Trending; the Instagram feel.",
     ("linear-gradient(135deg,#A88BFF,#6C4BD8)", "#6C4BD8"), ("linear-gradient(135deg,#FF8FB1,#E0457B)", "#D63B72")),
    ("G6 · Gold and maroon", "Gold for New, deep maroon for Trending: rich, like a gurdwara's rumala.",
     ("linear-gradient(135deg,#F5C451,#C8961E)", "#A87A0C"), ("linear-gradient(135deg,#B04A5A,#7A1F2E)", "#7A1F2E")),
]


def ring(s, palette, w, h, radius, small, inner):
    new, trend = palette
    if s["id"] in NEW:
        grad, col, word = new[0], new[1], "NEW"
    elif s["id"] in TRENDING:
        grad, col, word = trend[0], trend[1], "TRENDING"
    else:
        return f'<div class="{"mini" if small else "cov"}" style="background-image:url({s["cover"]})">{inner}</div>'
    return (f'<div style="position:relative;flex:none;width:{w}px;height:{h}px;padding:2.5px;border-radius:{radius+3}px;background:{grad}">'
            f'<div class="{"mini" if small else "cov"}" style="width:100%;height:100%;border:2px solid #fff;border-radius:{radius}px;'
            f'background-image:url({s["cover"]})">{inner}</div>'
            f'<div style="position:absolute;left:50%;bottom:-7px;transform:translateX(-50%);background:{col};color:#fff;'
            f'font-size:{8.5 if small else 9.5}px;font-weight:700;letter-spacing:.08em;padding:1px 7px;border-radius:6px;'
            f'border:2px solid #fff;white-space:nowrap">{word}</div></div>')


def palette_panel(title, text, new, trend):
    pal = (new, trend)
    cards = ""
    for s in (SAAKHIS[0], SAAKHIS[2], SAAKHIS[5]):
        cards += card(s).replace(cover_html(s), ring(s, pal, 78, 118, 14, False, ""), 1)
    minis_html = "".join(
        ring(s, pal, 80, 118, 12, True, f'<span class="tm">{s["min"]} min</span><div class="nm">{s["en"]}</div>')
        for s in SAAKHIS[:3] + [SAAKHIS[5]])
    return (f'<div class="opt" style="width:390px"><h2>{title}</h2><p style="min-height:22px">{text}</p>'
            f'<div style="background:#F4F3F8;border-radius:26px;padding:14px 16px 20px;box-shadow:0 18px 40px rgba(27,29,58,.16)">'
            f'<div class="list" style="padding:0">{cards}</div>'
            f'<div class="t" style="font-size:12px;font-weight:700;color:#85879F;letter-spacing:.06em;margin:16px 0 8px">ON TODAY · MORE SAAKHIS</div>'
            f'<div class="minis">{minis_html}</div></div></div>')


def build_colours():
    panels = [palette_panel(*p) for p in PALETTES]
    rows = (f'<div class="board" style="margin-bottom:34px">{"".join(panels[:3])}</div>'
            f'<div class="board">{"".join(panels[3:])}</div>')
    return (f'<!doctype html><html><head><meta charset="utf-8"><style>{CSS} body{{width:{3*390+2*30+56}px}}</style></head><body>'
            f'<h1>Saakhis · option G in six colours</h1>'
            f'<div class="sub">The ring round the cover with the word on it. Each panel: a New saakhi, a plain one and a '
            f'Trending one, then Today\'s small covers.</div>{rows}</body></html>')


def shoot(path, png):
    js = (f"const {{chromium}}=require('playwright');(async()=>{{const b=await chromium.launch();"
          f"const p=await b.newPage({{deviceScaleFactor:2}});await p.goto('file://{path}');await p.waitForTimeout(600);"
          f"await p.screenshot({{path:'{png}',fullPage:true}});await b.close();}})();")
    subprocess.run(["node", "-e", js], check=True)


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, html, png in (("options.html", build(), "saakhi-labels-options.png"),
                            ("more-options.html", build_more(), "saakhi-labels-more-options.png"),
                            ("g-colours.html", build_colours(), "saakhi-labels-g-colours.png")):
        path = os.path.join(OUT, name)
        with open(path, "w", encoding="utf-8") as fh:
            fh.write(html)
        shoot(path, os.path.join(ROOT, "design", "review", png))
        print("wrote", os.path.relpath(path, ROOT), "and design/review/" + png)


if __name__ == "__main__":
    main()
