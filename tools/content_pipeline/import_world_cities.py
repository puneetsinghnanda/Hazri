"""Writes the world's cities for the city picker (01-accounts §5, owner
2026-12-03: "allow user to type its city if it is not available").

Two vendored files, read by build_content_db.py and committed so a fresh
clone rebuilds content.db with no network:

- world_cities.json: every city of 15,000 people or more, from GeoNames'
  cities15000 (CC BY 4.0, https://www.geonames.org), as shipped in the
  `geonamescache` Python package (MIT). Each row is
  [geonameid, name, name_pa, name_hi, country, lat, lon, tz, population];
  the Punjabi and Hindi names are GeoNames' own alternate names in Gurmukhi
  and Devanagari, never written here, and empty where it has none.
- tz_zones.json: one reference point per time zone, from the system's
  zone1970.tab (the IANA tz database's own coordinates), with every link
  (old name) that the phone may report for it, from tzdata.zi. A city typed
  by hand is placed at its phone's time zone's point (option B).
- countries.json: ISO code to English name, for "City, Country".

    pip download --no-deps geonamescache==3.0.2 && unzip geonamescache-*.whl -d whl
    python3 tools/content_pipeline/import_world_cities.py whl/geonamescache/data
"""
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ZONEINFO = "/usr/share/zoneinfo"


def in_script(s: str, lo: int, hi: int) -> bool:
    letters = [ch for ch in s if not (ch.isspace() or ch in "-.'’()")]
    return bool(letters) and all(lo <= ord(ch) <= hi for ch in letters)


def first_in(names, lo, hi) -> str:
    for a in names:
        if in_script(a, lo, hi):
            return a.strip()
    return ""


def iso6709(s: str) -> tuple[float, float]:
    """+DDMM+DDDMM or +DDMMSS+DDDMMSS, as zone1970.tab writes them."""
    m = re.fullmatch(r"([+-])(\d{2})(\d{2})(\d{2})?([+-])(\d{3})(\d{2})(\d{2})?", s)
    assert m, s
    lat = int(m[2]) + int(m[3]) / 60 + int(m[4] or 0) / 3600
    lon = int(m[6]) + int(m[7]) / 60 + int(m[8] or 0) / 3600
    return (lat if m[1] == "+" else -lat, lon if m[5] == "+" else -lon)


def main(data: str) -> int:
    cities = json.load(open(os.path.join(data, "cities15000.json"), encoding="utf-8"))
    rows = []
    for c in cities.values():
        alt = c.get("alternatenames") or []
        rows.append([
            int(c["geonameid"]), c["name"].strip(),
            first_in(alt, 0x0A00, 0x0A7F), first_in(alt, 0x0900, 0x097F),
            c["countrycode"], round(float(c["latitude"]), 4), round(float(c["longitude"]), 4),
            c["timezone"], int(c["population"]),
        ])
    rows.sort(key=lambda r: (-r[8], r[0]))
    with open(os.path.join(HERE, "world_cities.json"), "w", encoding="utf-8") as fh:
        fh.write("[\n" + ",\n".join(json.dumps(r, ensure_ascii=False, separators=(",", ":")) for r in rows) + "\n]\n")

    countries = json.load(open(os.path.join(data, "countries.json"), encoding="utf-8"))
    names = {c["iso"]: c["name"] for c in countries.values()}
    with open(os.path.join(HERE, "countries.json"), "w", encoding="utf-8") as fh:
        json.dump(dict(sorted(names.items())), fh, ensure_ascii=False, indent=0)
        fh.write("\n")

    zones = {}
    for line in open(os.path.join(ZONEINFO, "zone1970.tab"), encoding="utf-8"):
        if line.startswith("#") or not line.strip():
            continue
        cc, coords, tz = line.rstrip("\n").split("\t")[:3]
        lat, lon = iso6709(coords)
        zones[tz] = {"tz": tz, "cc": cc.split(",")[0], "lat": round(lat, 4), "lon": round(lon, 4), "links": []}
    for line in open(os.path.join(ZONEINFO, "tzdata.zi"), encoding="utf-8"):
        parts = line.split()
        if len(parts) == 3 and parts[0] == "L" and parts[1] in zones:
            zones[parts[1]]["links"].append(parts[2])
    out = sorted(zones.values(), key=lambda z: z["tz"])
    for z in out:
        z["links"].sort()
    with open(os.path.join(HERE, "tz_zones.json"), "w", encoding="utf-8") as fh:
        fh.write("[\n" + ",\n".join(json.dumps(z, ensure_ascii=False, separators=(",", ":")) for z in out) + "\n]\n")
    print(f"world_cities.json {len(rows)} cities, countries.json {len(names)}, tz_zones.json {len(out)} zones "
          f"({sum(len(z['links']) for z in out)} links)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1]))
