#!/usr/bin/env python3
"""Write Packages/JBCore/Tests/Fixtures/charting_golden.json. Standard library only.

Independent reference, pending S2.0 fixtures. A second implementation of Systems Detail 4.5 for the
five golden legs of section 17 only (New York with a stock Dakota; a stock Skymaster from New York).
It is not tools/balance/ (S2.0). It takes the leg, runway and band rules of 4.1 to 4.3 from the
document, with the built airports and wind.

The expected status of each leg is written here from Systems Detail 4.5 and 17. The reference
computes the status on its own and must agree; if it does not, this script stops and writes nothing.
Never change an expected status to make it agree: the document may be wrong.
"""
import bisect
import json
import math
import sys
from pathlib import Path

import reference_wind as wind_ref
from reference_geography import sample_points

ROOT = Path(__file__).resolve().parents[1]
AIRPORTS = ROOT / "App/Resources/World/airports.json"
FIELDS = ROOT / "App/Resources/World/diversion_fields.json"
OUTPUT = ROOT / "Packages/JBCore/Tests/Fixtures/charting_golden.json"

JUST_BEYOND_FLOOR = -0.25  # 4.5 item 4 [tune]
PLANES = {  # stock designs: type numbers of planes_era3.json, every option standard
    "dakota": {"range": 1500, "cruise": 270, "runway": 1000, "engines": 2},
    "skymaster": {"range": 3400, "cruise": 360, "runway": 1600, "engines": 4},
}

# (plane, from, to, status the document gives, gap kind). Systems Detail 17, 4.5.
# "band" means blocked only by the 60-minute band; "km" means short of range.
EXPECTED = [
    ("dakota", "KLGA", "CYUL", "charted", None),       # Montreal charted
    ("dakota", "KLGA", "CYQX", "justBeyond", "km"),    # Gander just beyond
    ("dakota", "KLGA", "TXKF", "justBeyond", "band"),  # Bermuda just beyond, for the band
    ("dakota", "KLGA", "EINN", "uncharted", None),     # Shannon uncharted
    ("skymaster", "KLGA", "CYQX", "charted", None),    # a stock Skymaster design charts Gander
]


# (plane, from, to, whether the band breaks). Systems Detail 4.3 (14 Dec 2026): overland legs a
# DC-3 flew daily pass once the never-drawn diversion fields count; ocean gaps still break.
BAND_EXPECTED = [
    ("dakota", "KLGA", "CYYZ", False), ("dakota", "KLGA", "KMDW", False),
    ("dakota", "KLGA", "KATL", False), ("dakota", "LOWW", "LSZH", False),
    ("dakota", "KLGA", "TXKF", True), ("dakota", "CYQX", "EINN", True),
    ("dakota", "BIKF", "EGPK", True),
]
_fields = []


def diversion_places():
    if not _fields:
        _fields.extend((x["latDeg"], x["lonDeg"]) for x in json.loads(FIELDS.read_text()))
    return _fields


def runway_factor(airport, plane):
    """4.2: 1, the ratio when it is 0.7 to 1, or None for unusable."""
    need = plane["runway"] * (1 + 0.06 * airport["elevationFt"] / 1000) * (1.15 if airport["hot"] else 1)
    ratio = airport["baseRunwayM"] / need
    return 1.0 if ratio >= 1 else ratio if ratio >= 0.7 else None


# Off only to check that the bucket changes no answer (tests do).
USE_BUCKET = True
_by_latitude = []  # (latitude, place) of every airport and diversion field, sorted by latitude


def _places_by_latitude(airports):
    if not _by_latitude:
        places = [(x["latDeg"], x["lonDeg"]) for x in airports.values()] + diversion_places()
        _by_latitude.extend(sorted((p[0], p) for p in places))
    return _by_latitude


def _nearest(sample, cruise, airports, use_bucket=None):
    """Distance to the nearest place. A place within the band is at most `cruise` / 111.19 degrees
    of latitude away, so the places in that window find it exactly; if none is within the band, the
    sample is out of it and every place is looked at."""
    places = _places_by_latitude(airports)
    if USE_BUCKET if use_bucket is None else use_bucket:
        reach = cruise / (math.pi * wind_ref.RADIUS_KM / 180) + 1e-6
        low = bisect.bisect_left(places, (sample[0] - reach, ()))
        high = bisect.bisect_right(places, (sample[0] + reach, (float("inf"),)))
        near = min((wind_ref.distance_km(sample, p) for _, p in places[low:high]), default=None)
        if near is not None and near <= cruise:
            return near
    return min(wind_ref.distance_km(sample, p) for _, p in places)


def band_worst_minutes(a, b, plane, airports, use_bucket=None):
    """4.3: a twin's 25 km samples must each be within one hour of some airport, curated or a
    diversion field. How many minutes more than an hour the worst sample is; 0 if none is."""
    if plane["engines"] != 2:
        return 0.0
    farthest = max(_nearest(s, plane["cruise"], airports, use_bucket) for s in sample_points(a, b))
    return max(0.0, (farthest - plane["cruise"]) / plane["cruise"] * 60)


def band_broken(a, b, plane, airports):
    return band_worst_minutes(a, b, plane, airports) > 0


def classify(plane_name, start, end, airports, wind):
    plane = PLANES[plane_name]
    a, b = airports[start], airports[end]
    pa, pb = (a["latDeg"], a["lonDeg"]), (b["latDeg"], b["lonDeg"])
    distance = wind_ref.distance_km(pa, pb)
    factor = runway_factor(a, plane)
    tailwind = wind_ref.leg_tailwind(wind, pa, pb)
    effective = (0 if factor is None
                 else plane["range"] * max(0, plane["cruise"] + tailwind) / plane["cruise"] * factor)
    margin = None if factor is None else effective / distance - 1
    # The band only matters for a leg the range allows (4.5 item 3), so it is not worked for the rest.
    broken = margin is not None and margin >= 0 and band_broken(pa, pb, plane, airports)
    if margin is not None and margin >= 0 and not broken:
        return "charted", None, distance, effective, tailwind
    if margin is not None and margin >= 0 and broken:
        return "justBeyond", "band", distance, effective, tailwind
    if margin is not None and margin >= JUST_BEYOND_FLOOR:
        return "justBeyond", "km", distance, effective, tailwind
    return "uncharted", None, distance, effective, tailwind


def main():
    airports = {x["id"]: x for x in json.loads(AIRPORTS.read_text())}
    wind = wind_ref.read_wind()
    rows, mismatches = [], []
    for plane, start, end, status, kind in EXPECTED:
        got, got_kind, distance, effective, tailwind = classify(plane, start, end, airports, wind)
        if (got, got_kind) != (status, kind):
            mismatches.append(f"{plane} {start}->{end}: document says {status}/{kind}, "
                              f"reference says {got}/{got_kind} (distance {distance:.1f} km, "
                              f"effective range {effective:.1f} km)")
        rows.append({"plane": plane, "from": start, "to": end, "status": status, "gap": kind,
                     "distanceKm": round(distance, 2), "effectiveRangeKm": round(effective, 2),
                     "gapKm": round(max(0, distance - effective), 2)})
    band_rows = []
    for plane, start, end, broken in BAND_EXPECTED:
        a, b = airports[start], airports[end]
        minutes = band_worst_minutes((a["latDeg"], a["lonDeg"]), (b["latDeg"], b["lonDeg"]),
                                     PLANES[plane], airports)
        if (minutes > 0) != broken:
            mismatches.append(f"{plane} {start}->{end}: document says band broken={broken}, "
                              f"reference says {minutes > 0} ({minutes:.2f} min)")
        band_rows.append({"plane": plane, "from": start, "to": end, "broken": broken,
                          "worstMinutes": round(minutes, 3)})
    if mismatches:
        sys.exit("reference disagrees with Systems Detail 4.5 / 17:\n" + "\n".join(mismatches))
    OUTPUT.write_text(json.dumps({
        "source": "independent reference, pending S2.0 fixtures (tools/reference_charting.py)",
        "legs": rows, "bandLegs": band_rows}, indent=1) + "\n")


if __name__ == "__main__":
    main()
