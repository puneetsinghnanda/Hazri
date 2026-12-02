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


def build():
    four = SAAKHIS[:3] + [SAAKHIS[5]]  # two New, one plain, the Trending one
    a = phone("".join(card(s, cover_extra=a_cover(s)) for s in four), minis(a_mini))
    b = phone("".join(card(s, title_extra=b_tag(s)) for s in four), minis(b_mini))
    c = phone("".join(card(s, cover_extra=c_cover(s)) for s in four), minis(c_mini))
    d = d_phone()
    board = "".join([
        opt("A · Corner ribbon", "A sash across the cover's corner: saffron NEW, red TRENDING. Loud, reads at a glance; "
            "covers a little of the picture.", a),
        opt("B · Tag beside the title", "A small soft pill over the name, off the picture: green ✦ New, "
            "orange-red flame Trending. Quietest; on Today a round dot on the cover.", b),
        opt("C · Sticker along the cover's foot", "A band across the bottom of the cover like a bookshop sticker: "
            "white NEW, navy TRENDING with a flame. The picture's face stays clear.", c),
        opt("D · A shelf, no labels on the list", "New and Trending as a row of large covers at the top, "
            "then All saakhis as now. The list itself stays clean; Today uses B's dots.", d),
    ])
    return (f'<!doctype html><html><head><meta charset="utf-8"><style>{CSS}</style></head><body>'
            f'<h1>Saakhis · New and Trending labels</h1>'
            f'<div class="sub">The library as it ships, newest first. Two New (the last added), one Trending '
            f'(Bhai Lalo, for the picture). Bottom: Today\'s small covers with the same label.</div>'
            f'<div class="board">{board}</div></body></html>')


def main():
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, "options.html")
    with open(path, "w", encoding="utf-8") as fh:
        fh.write(build())
    png = os.path.join(ROOT, "design", "review", "saakhi-labels-options.png")
    js = (f"const {{chromium}}=require('playwright');(async()=>{{const b=await chromium.launch();"
          f"const p=await b.newPage({{deviceScaleFactor:2}});await p.goto('file://{path}');await p.waitForTimeout(600);"
          f"await p.screenshot({{path:'{png}',fullPage:true}});await b.close();}})();")
    subprocess.run(["node", "-e", js], check=True)
    print("wrote", os.path.relpath(path, ROOT), "and", os.path.relpath(png, ROOT))


if __name__ == "__main__":
    main()
