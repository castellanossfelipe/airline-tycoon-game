#!/usr/bin/env python3
"""Write Packages/JBCore/Tests/Fixtures/wind_legs.json. Standard library only.

A second implementation of Systems Detail 2.4 and 4.4, written from the document and not from the
Swift code, and sharing nothing with the build scripts: the golden tailwinds and ring distances come
from here. The Swift code works with vectors; this works with courses and spherical trigonometry.
It reads wind.bin and the golden legs of geography_legs.json; never edit the fixture by hand.

Where the document leaves the ring's bisection open: it starts between 0 and the range stretched by
the strongest wind of the grid, which no tailwind can beat. Where the wind's steps give a bearing more
than one such distance, this start is what picks it.
"""
import json
import math
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
WIND = ROOT / "App/Resources/World/wind.bin"
LEGS = ROOT / "Packages/JBCore/Tests/Fixtures/geography_legs.json"
OUTPUT = ROOT / "Packages/JBCore/Tests/Fixtures/wind_legs.json"

RADIUS_KM = 6371
POINTS = 20
STEPS = 40
RING_RANGE_KM, RING_CRUISE_KMH = 1500, 270
RING_BEARINGS = [0, 90, 180, 270]
RING_PLACES = [("Gander", 48.9369, -54.5681), ("Shannon", 52.7020, -8.9248),
               ("New York", 40.7772, -73.8726)]


def read_wind():
    """[(u, v)] in km/h, row by row from 90 S, each from 180 W."""
    data = WIND.read_bytes()
    magic, version, columns, rows = struct.unpack_from("<4sHHH", data)
    assert (magic, version, columns, rows) == (b"JBWD", 1, 72, 36)
    return list(struct.iter_unpack("<ff", data[10:]))


def wind_at(wind, lat, lon):
    """The wind of the 5 degree cell holding the place."""
    row = min(int((lat + 90) // 5), 35)
    column = int((lon + 180) // 5) % 72
    return wind[row * 72 + column]


def distance_km(a, b):
    """Haversine."""
    lat1, lon1, lat2, lon2 = (math.radians(x) for x in (*a, *b))
    h = (math.sin((lat2 - lat1) / 2) ** 2
         + math.cos(lat1) * math.cos(lat2) * math.sin((lon2 - lon1) / 2) ** 2)
    return 2 * RADIUS_KM * math.asin(math.sqrt(h))


def initial_course(a, b):
    """The course in radians from north, leaving `a` for `b`."""
    lat1, lon1, lat2, lon2 = (math.radians(x) for x in (*a, *b))
    return math.atan2(math.sin(lon2 - lon1) * math.cos(lat2),
                      math.cos(lat1) * math.sin(lat2)
                      - math.sin(lat1) * math.cos(lat2) * math.cos(lon2 - lon1))


def along(start, course, angle):
    """The place and the course there, `angle` radians along the great circle leaving on `course`."""
    lat1, lon1 = (math.radians(x) for x in start)
    north = math.cos(lat1) * math.cos(angle) * math.cos(course) - math.sin(lat1) * math.sin(angle)
    lat = math.asin(math.sin(lat1) * math.cos(angle)
                    + math.cos(lat1) * math.sin(angle) * math.cos(course))
    lon = lon1 + math.atan2(math.sin(course) * math.sin(angle) * math.cos(lat1),
                            math.cos(angle) - math.sin(lat1) * math.sin(lat))
    there = math.atan2(math.sin(course) * math.cos(lat1), north)
    return math.degrees(lat), (math.degrees(lon) + 180) % 360 - 180, there


def tailwind(wind, start, course, length_km):
    """The mean over 20 points of the wind along the direction of travel; 0 for no leg at all."""
    if length_km <= 1e-6:
        return 0.0
    total = 0.0
    for i in range(POINTS):
        lat, lon, there = along(start, course, (i + 0.5) / POINTS * length_km / RADIUS_KM)
        u, v = wind_at(wind, lat, lon)
        total += u * math.sin(there) + v * math.cos(there)
    return total / POINTS


def leg_tailwind(wind, a, b):
    return tailwind(wind, a, initial_course(a, b), distance_km(a, b))


def ring_distance(wind, start, bearing_deg, range_km, cruise_kmh):
    """Where d = range x (cruise + tailwind of d km on the bearing) / cruise, by bisection."""
    course = math.radians(bearing_deg)
    strongest = max(math.hypot(u, v) for u, v in wind)
    low, high = 0.0, range_km * (cruise_kmh + strongest) / cruise_kmh
    for _ in range(STEPS):
        middle = (low + high) / 2
        reach = range_km * (cruise_kmh + tailwind(wind, start, course, middle)) / cruise_kmh
        if reach >= middle:
            low = middle
        else:
            high = middle
    # No leg meets no wind: a headwind of the cruise speed or more must leave exactly nothing.
    return low if low > 1e-6 else 0.0


def legs():
    wind = read_wind()
    entries = []
    for leg in json.loads(LEGS.read_text())["legs"]:
        a, b = ((leg[end]["latDeg"], leg[end]["lonDeg"]) for end in ("from", "to"))
        out = leg_tailwind(wind, a, b)
        # The way back is the same 20 points flown the other way (2.4).
        entries.append({"name": leg["name"], "from": leg["from"], "to": leg["to"],
                        "tailwindOutKmh": round(out, 4), "tailwindBackKmh": round(-out, 4)})
    return entries


def rings():
    wind = read_wind()
    return [{"name": name, "centre": {"latDeg": lat, "lonDeg": lon},
             "rangeKm": RING_RANGE_KM, "cruiseKmh": RING_CRUISE_KMH,
             "bearingDeg": bearing,
             "distanceKm": round(ring_distance(wind, (lat, lon), bearing,
                                               RING_RANGE_KM, RING_CRUISE_KMH), 4)}
            for name, lat, lon in RING_PLACES for bearing in RING_BEARINGS]


def main():
    def block(entries):
        return ",\n".join(json.dumps(entry) for entry in entries)

    OUTPUT.write_text('{"source": "tools/reference_wind.py", "legs": [\n' + block(legs())
                      + '\n], "rings": [\n' + block(rings()) + "\n]}\n")


if __name__ == "__main__":
    main()
