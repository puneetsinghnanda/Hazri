"""Draws the options for Send feedback (PRD 3.1, owner 2026-12-02) and the
admin website's Feedback page, for the owner to choose from.

The owner's brief: a section in the app where anybody (with or without a
profile) writes a message of at most 255 characters, with their name, city,
email and phone (all optional, filled from the profile when there is one);
Submit calls the API, which stores it; the admin website lists every
message. No email is sent anywhere.

    python3 tools/design/review_feedback.py

Writes design/review/feedback/; not on the canvas until one is chosen.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import build_phase2 as d  # noqa: E402

OUT = os.path.join(d.ROOT, "design", "review", "feedback")
icon = d.icon

MSG = ("It would be lovely to have Rehras Sahib with the meaning in Hindi too. "
       "My mother reads in Hindi and asks me every evening.")


def counter(n: int) -> str:
    return f'<div style="font-size:12px;color:var(--muted);font-weight:600">{n} / 255</div>'


def textarea(text: str, h: int = 132, placeholder: bool = False) -> str:
    colour = "var(--muted)" if placeholder else "var(--ink)"
    return (f'<div style="background:var(--card);border:1.5px solid var(--primary);border-radius:16px;'
            f'padding:13px 14px;height:{h}px;font-size:15px;line-height:1.5;color:{colour}">{text}</div>')


def chips(on: str) -> str:
    out = []
    for label, ic in (("Idea", "sparkle"), ("Not working", "alert"), ("Other", "mail")):
        sel = label == on
        style = ("background:var(--primary);color:var(--onPrimary)" if sel
                 else "background:var(--card);color:var(--ink2);box-shadow:inset 0 0 0 1px var(--rule)")
        out.append(f'<div class="chip" style="{style};padding:8px 13px">{icon(ic, 15)}{label}</div>')
    return f'<div class="row" style="gap:8px">{"".join(out)}</div>'


def small_field(label: str, value: str) -> str:
    filled = not value.startswith("~")
    return (f'<div class="col" style="gap:3px;flex:1;min-width:0">'
            f'<div style="font-size:11.5px;font-weight:700;color:var(--muted)">{label}</div>'
            f'<div style="background:var(--card);border:1px solid var(--rule);border-radius:12px;padding:10px 12px;'
            f'font-size:14px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;'
            f'color:{"var(--ink)" if filled else "var(--muted)"}">{value.lstrip("~")}</div></div>')


def screen(body: str) -> str:
    return f'<div class="col pad" style="gap:14px;height:100%">{body}</div>'


def option_a() -> str:
    """A. One form: the message on top, the details underneath, filled from
    the profile and marked optional, Submit at the bottom."""
    return screen(f"""
  {d.header("Send feedback", "Ideas, problems, anything at all")}
  <div class="col" style="gap:6px">
    <div class="row" style="justify-content:space-between">
      <div style="font-size:12.5px;font-weight:700;color:var(--ink2)">Your message</div>{counter(118)}
    </div>
    {textarea(MSG)}
  </div>
  <div class="row" style="justify-content:space-between;margin-top:4px">
    <div class="eyebrow">About you</div><div style="font-size:12px;color:var(--muted)">All optional</div>
  </div>
  <div class="row" style="gap:10px">{small_field("Name", "Akshnoor Kaur")}{small_field("City", "Ludhiana")}</div>
  <div class="row" style="gap:10px">{small_field("Email", "~Email")}{small_field("Phone", "98140 12345")}</div>
  <div style="font-size:12px;color:var(--muted);line-height:1.45">Filled in from your profile. Leave an email or phone if you would like a reply.</div>
  <div style="flex:1"></div>
  <div style="padding-bottom:26px">{d.primary("Submit", "check")}</div>""")


def option_b() -> str:
    """B. The message as a card with a kind to pick; the details folded into
    one line under it, opened with Edit."""
    return screen(f"""
  {d.header("Send feedback")}
  <div class="card col" style="padding:16px;gap:12px">
    <div class="disp" style="font-size:19px;font-weight:700;line-height:1.25">What would you like to tell us?</div>
    {chips("Idea")}
    {textarea(MSG, 150)}
    <div class="row" style="justify-content:flex-end">{counter(118)}</div>
  </div>
  <div class="card row" style="padding:12px 14px;gap:12px">
    <div style="width:38px;height:38px;border-radius:12px;background:var(--kesriSoft);color:var(--kesriInk);display:flex;align-items:center;justify-content:center">{icon("sangat", 19)}</div>
    <div class="col" style="flex:1;min-width:0">
      <div style="font-size:14px;font-weight:600">Akshnoor Kaur · Ludhiana</div>
      <div style="font-size:12px;color:var(--muted)">98140 12345 · no email · optional</div>
    </div>
    <div style="font-size:13.5px;font-weight:700;color:var(--kesriInk)">Edit</div>
  </div>
  <div style="flex:1"></div>
  <div style="padding-bottom:26px">{d.primary("Submit")}</div>""")


def option_c() -> str:
    """C. Three kinds as tiles first; the chosen one opens the message and
    the details on the same page."""
    tiles = []
    for label, sub, ic, on in (("An idea", "Something to add", "sparkle", True),
                               ("Not working", "Something wrong", "alert", False),
                               ("A message", "Anything else", "mail", False)):
        style = ("background:var(--kesriSoft);box-shadow:inset 0 0 0 2px var(--kesri)" if on
                 else "background:var(--card);box-shadow:var(--shadow)")
        tiles.append(
            f'<div class="col" style="flex:1;{style};border-radius:16px;padding:12px 10px;gap:6px">'
            f'<div style="color:var(--kesriInk)">{icon(ic, 22)}</div>'
            f'<div style="font-size:13.5px;font-weight:700;line-height:1.2">{label}</div>'
            f'<div style="font-size:11.5px;color:var(--muted);line-height:1.25">{sub}</div></div>')
    return screen(f"""
  {d.header("Send feedback")}
  <div class="row" style="gap:8px">{"".join(tiles)}</div>
  <div class="col" style="gap:6px">
    {textarea(MSG, 118)}
    <div class="row" style="justify-content:flex-end">{counter(118)}</div>
  </div>
  <div class="card col" style="padding:4px 14px">
    {d.listrow("sangat", "Name and city", "Akshnoor Kaur · Ludhiana", "Optional")}
    <div style="height:1px;background:var(--rule)"></div>
    {d.listrow("phone", "Email or phone", "98140 12345", "Optional")}
  </div>
  <div style="flex:1"></div>
  <div style="padding-bottom:26px">{d.primary("Submit")}</div>""")


def sent() -> str:
    """All options end here."""
    return screen(f"""
  {d.header("Send feedback")}
  <div style="flex:1"></div>
  <div class="col" style="align-items:center;gap:14px;text-align:center;padding:0 10px">
    <div style="width:84px;height:84px;border-radius:42px;background:var(--sageSoft);color:var(--sage);display:flex;align-items:center;justify-content:center">{icon("check", 40)}</div>
    <div class="disp" style="font-size:24px;font-weight:700">Thank you</div>
    <div style="color:var(--ink2);line-height:1.5">Your message has reached the Hazri team. Every message is read.</div>
  </div>
  <div style="flex:1.3"></div>
  <div class="col" style="gap:10px;padding-bottom:26px">{d.primary("Back to Today")}{d.ghost("Send another")}</div>""")


ADMIN_CSS = open(os.path.join(d.ROOT, "admin", "src", "style.css"), encoding="utf-8").read()

ROWS = [
    ("New", "2 Dec, 21:14", "Akshnoor Kaur", "Ludhiana", "—", "98140 12345", "Idea", MSG, "1.0.2 · Pixel 7, Android 15"),
    ("New", "2 Dec, 19:02", "—", "—", "—", "—", "Not working",
     "The reminder for Japji Sahib did not come this morning, it came yesterday.", "1.0.2 · Redmi Note 12, Android 13"),
    ("New", "2 Dec, 08:40", "Harpreet Singh", "Toronto", "harpreet@example.com", "—", "Other",
     "Waheguru. Thank you for making this app, my whole family uses it now.", "1.0.2 · Galaxy A54, Android 14"),
    ("Read", "1 Dec, 22:31", "Simran", "Delhi", "—", "—", "Idea",
     "Can you add Sukhmani Sahib in parts, so I can do one ashtpadi a day?", "1.0.1 · Pixel 6a, Android 14"),
    ("Done", "30 Nov, 07:12", "Gurpreet Kaur", "Amritsar", "gk@example.com", "98765 43210", "Not working",
     "The text was too small on my phone even after changing the size.", "1.0.1 · Vivo Y21, Android 11"),
]


def admin() -> str:
    pill = {"New": "background:#fde4c8;color:#8a4a0a", "Read": "", "Done": "background:#dcebdf;color:#2f5a3a"}
    rows = "".join(
        f'<tr><td><span class="pill" style="{pill[s]}">{s}</span></td><td class="small">{t}</td>'
        f'<td><b>{n}</b><div class="small muted">{c}</div></td>'
        f'<td class="small">{e}<br>{p}</td>'
        f'<td><span class="pill">{k}</span><div style="margin-top:4px">{m}</div>'
        f'<div class="small muted" style="margin-top:4px">{dev}</div></td>'
        f'<td style="white-space:nowrap">'
        + ('<button class="quiet">Mark read</button> ' if s == "New" else "")
        + ('<button>Done</button>' if s != "Done" else '<button class="quiet">Reopen</button>')
        + '</td></tr>'
        for s, t, n, c, e, p, k, m, dev in ROWS)
    tabs = "".join(f'<button class="tab{" on" if i == 3 else ""}">{x}</button>'
                   for i, x in enumerate(["New · 3", "Read · 1", "Done · 1", "All · 5"]))
    return f"""<!doctype html><html><head><meta charset="utf-8"><title>Admin · Feedback</title>
<style>{ADMIN_CSS} main{{max-width:1180px}}</style></head><body>
<header><b>Hazri admin</b><nav id="nav"><a href="#">Dashboard</a><a href="#">Built-in groups</a><a href="#">Reports</a><a href="#">People</a><a href="#">Announcements</a><a class="on" href="#">Feedback <span class="pill" style="background:var(--kesri);color:#fff">3</span></a></nav><span id="who">puneetsingh1802@gmail.com</span></header>
<main>
<h1 style="margin:6px 0 2px">Feedback</h1>
<p class="muted" style="margin:0 0 10px">Messages sent from the app's Send feedback screen, newest first.</p>
<div class="row" style="justify-content:space-between;align-items:center"><div class="tabs">{tabs}</div>
<div class="row" style="align-items:center"><select><option>Every kind</option><option>Idea</option><option>Not working</option><option>Other</option></select><input placeholder="Search messages" style="width:220px"></div></div>
<div class="card" style="padding:4px 12px"><table><thead><tr><th>Status</th><th>Sent</th><th>From</th><th>Contact</th><th>Message</th><th></th></tr></thead><tbody>{rows}</tbody></table></div>
</main></body></html>"""


OPTIONS = {
    "A": ("A · One form", option_a()),
    "B": ("B · Message card, details folded", option_b()),
    "C": ("C · Kind first", option_c()),
    "sent": ("Sent", sent()),
}


def main() -> int:
    os.makedirs(OUT, exist_ok=True)
    for key, (title, body) in OPTIONS.items():
        head = d.HEAD.format(title=title, light=d.css_vars("light"), dark=d.css_vars("dark"), cls="light")
        with open(os.path.join(OUT, f"{key}.html"), "w", encoding="utf-8") as fh:
            fh.write(head + body + d.TAIL)
        print(f"wrote design/review/feedback/{key}.html")
    with open(os.path.join(OUT, "admin.html"), "w", encoding="utf-8") as fh:
        fh.write(admin())
    print("wrote design/review/feedback/admin.html")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
