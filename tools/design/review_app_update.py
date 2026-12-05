"""Draws the options for how Hazri tells somebody an update is ready
(docs/features/17-app-updates.md), for the owner to choose from, 2026-11-29.

Each option is a few phone screens built from build_phase2's own parts, so they
look like the app. Written to design/review/app-update/, light only; not on the
canvas until one is chosen.

    python3 tools/design/review_app_update.py
"""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import build_phase2 as d  # noqa: E402

OUT = os.path.join(d.ROOT, "design", "review", "app-update")
EN = d.EN


def today(extra_top: str = "", overlay: str = "") -> str:
    """Today with a profile (design 85), with something above the hazri banner
    and something laid over the screen."""
    return f"""
{d.app_bar("Welcome, Harpreet")}
<div class="col" style="gap:13px;padding:0 20px;margin-top:-32px">
  {extra_top}
  {d.hazri_banner(dict(EN, hazriWith="Marked at 5:10 AM, with Japji Sahib"))}
  {d.streak_strip()}
  {d.goal_widget()}
  <div class="btn" style="background:var(--primary);color:var(--onPrimary)">
    {d.icon("simran", 20)}<div>Start Naam Simran · 11 min</div></div>
</div>
{d.nav("today")}
{overlay}
"""


def card(title: str, body: str, action: str | None, progress: float | None = None, done: bool = False) -> str:
    bar = (f'<div style="height:5px;border-radius:3px;background:var(--rule);overflow:hidden;margin-top:8px">'
           f'<div style="height:100%;width:{progress * 100:.0f}%;background:var(--kesri)"></div></div>'
           if progress is not None else "")
    btn = (f'<div class="btn" style="min-height:40px;padding:0 16px;font-size:14px;border-radius:12px;flex:none;'
           f'background:var(--primary);color:var(--onPrimary)">{action}</div>' if action else "")
    mark = ("var(--sage)", "var(--sageSoft)") if done else ("var(--kesriInk)", "var(--kesriSoft)")
    return f"""
<div class="card row" style="gap:12px;padding:12px 14px;position:relative;z-index:2">
  <div style="width:40px;height:40px;border-radius:12px;flex:none;background:{mark[1]};color:{mark[0]};display:flex;
    align-items:center;justify-content:center">{d.icon("check" if done else "sparkle", 20)}</div>
  <div class="col" style="flex:1;min-width:0"><div style="font-weight:700;font-size:15px">{title}</div>
    <div style="font-size:12.5px;color:var(--ink2);line-height:1.35">{body}</div>{bar}</div>
  {btn}
</div>"""


def snackbar(text: str, action: str | None, progress: float | None = None) -> str:
    bar = (f'<div style="position:absolute;left:0;bottom:0;height:3px;width:{progress * 100:.0f}%;background:#F2A24E"></div>'
           if progress is not None else "")
    act = f'<div style="font-weight:700;color:#F2A24E;font-size:15px">{action}</div>' if action else ""
    return f"""
<div class="row" style="position:absolute;left:14px;right:14px;bottom:96px;gap:12px;padding:14px 16px;border-radius:14px;
  background:#1B1D3A;color:#fff;box-shadow:0 10px 30px rgba(0,0,0,.3);overflow:hidden;z-index:5">
  <div style="flex:1;font-size:14px">{text}</div>{act}{bar}</div>"""


def play_sheet() -> str:
    """Google Play's own consent sheet for a flexible update: Play draws it, not
    Hazri, so this is an illustration of what Android shows."""
    return f"""
<div style="position:absolute;inset:0;background:rgba(20,22,45,.45);z-index:6"></div>
<div class="col" style="position:absolute;left:0;right:0;bottom:0;background:#fff;color:#1F1F1F;border-radius:24px 24px 0 0;
  padding:22px 22px 30px;gap:10px;z-index:7;font-family:Roboto,system-ui,sans-serif">
  <div class="row" style="gap:12px">
    <div style="width:44px;height:44px;border-radius:12px;background:#0C0F24;display:flex;align-items:center;justify-content:center">
      {d.app_mark(30, arc="#fff", sun="#F2A24E")}</div>
    <div class="col"><div style="font-size:17px;font-weight:500">Update available</div>
      <div style="font-size:13px;color:#5f6368">Hazri · Google Play</div></div></div>
  <div style="font-size:14px;color:#444;line-height:1.45">An update for this app is available. It downloads in the
    background while you keep using the app.</div>
  <div class="row" style="justify-content:flex-end;gap:10px;margin-top:6px">
    <div style="padding:10px 16px;border-radius:20px;color:#0b57d0;font-weight:500">No thanks</div>
    <div style="padding:10px 22px;border-radius:20px;background:#0b57d0;color:#fff;font-weight:500">Update</div></div>
  <div style="font-size:11px;color:#9aa0a6;text-align:center;margin-top:4px">Drawn by Google Play, not Hazri</div>
</div>"""


def menu(update_row: bool) -> str:
    body = d.menu_saakhis()
    if update_row:
        row = (f'<div class="row" style="gap:12px;margin:10px 16px 4px;padding:12px 14px;border-radius:14px;'
               f'background:var(--kesriSoft);color:var(--kesriInk)">{d.icon("sparkle", 20)}'
               f'<div class="col" style="flex:1"><div style="font-weight:700">Update Hazri</div>'
               f'<div style="font-size:12px;color:var(--ink2)">Version 1.0.1 is ready</div></div>'
               f'<div style="width:9px;height:9px;border-radius:5px;background:#E5484D"></div></div>')
        marker = "<!--MENU_FIRST_ROW-->"
        body = body.replace(marker, row) if marker in body else body + (
            f'<div style="position:absolute;left:0;top:250px;width:300px;z-index:9">{row}</div>')
    return body


def menu_dot() -> str:
    return ('<div style="position:absolute;left:46px;top:22px;width:11px;height:11px;border-radius:6px;'
            'background:#E5484D;box-shadow:0 0 0 2px #262C63;z-index:9"></div>')


OPTIONS = {
    "A1": ("A · A card on Today", today(card("A new Hazri is ready", "Version 1.0.1 · What's new: the Sukhmani Sahib download, fixes", "Update"))),
    "A2": ("A · Downloading, in the card", today(card("Downloading the update", "You can keep using Hazri", None, .45))),
    "A3": ("A · Ready: restart, or it installs when you leave", today(card("Update ready", "Restart now, or it installs by itself when you leave Hazri", "Restart", done=True))),
    "B1": ("B · Google Play's sheet at app start", today(overlay=play_sheet())),
    "B2": ("B · Downloading, a quiet bar", today(overlay=snackbar("Downloading the update…", None, .45))),
    "B3": ("B · Ready, the same bar", today(overlay=snackbar("Update downloaded", "Restart"))),
    "C1": ("C · A dot on the menu", today(overlay=menu_dot())),
    "C2": ("C · Update Hazri in the menu", menu(True)),
    "C3": ("C · Ready, a bar", today(overlay=snackbar("Update downloaded", "Restart"))),
}


def main() -> int:
    os.makedirs(OUT, exist_ok=True)
    for key, (title, body) in OPTIONS.items():
        head = d.HEAD.format(title=title, light=d.css_vars("light"), dark=d.css_vars("dark"), cls="light")
        with open(os.path.join(OUT, f"{key}.html"), "w", encoding="utf-8") as fh:
            fh.write(head + body + d.TAIL)
        print(f"wrote design/review/app-update/{key}.html")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
