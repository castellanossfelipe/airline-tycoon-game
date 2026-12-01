#!/usr/bin/env python3
"""Write Packages/JBCore/Tests/Fixtures/geography_legs.json. Standard library only.

A second implementation of Systems Detail 2.1 and 2.2, written from the document and not from the
Swift code, and sharing nothing with the build scripts: the golden legs' expected numbers come from
here. It reads the two built maps and writes the fixture; never edit the fixture by hand.
"""
import json
import math
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
WORLD = ROOT / "App/Resources/World"
OUTPUT = ROOT / "Packages/JBCore/Tests/Fixtures/geography_legs.json"

RADIUS_KM = 6371
SPACING_KM = 25
OCEAN_OVER_KM = 1000
NAMES = {1: "atlantic", 2: "pacific", 3: "indian", 4: "arctic", 5: "southern"}

# (name, latitude, longitude) of each end. Positions are the fields', to four places.
NEW_YORK = ("New York", 40.7772, -73.8726)
MONTREAL = ("Montreal", 45.4706, -73.7408)
BERMUDA = ("Bermuda", 32.3640, -64.6787)
LONDON = ("London", 51.4706, -0.4619)
GANDER = ("Gander", 48.9369, -54.5681)
SHANNON = ("Shannon", 52.7020, -8.9248)
HONOLULU = ("Honolulu", 21.3187, -157.9225)
TOKYO = ("Tokyo", 35.5523, 139.7798)
ROME = ("Rome", 41.8081, 12.5947)
CAIRO = ("Cairo", 30.1219, 31.4056)
BOMBAY = ("Bombay", 19.0896, 72.8656)
NAIROBI = ("Nairobi", -1.3192, 36.9278)
NADI = ("Nadi", -17.7554, 177.4430)
APIA = ("Apia", -13.8300, -172.0080)
BOSTON = ("Boston", 42.3643, -71.0052)
HALIFAX = ("Halifax", 44.8808, -63.5086)
OSLO = ("Oslo", 59.8960, 10.6172)
ANCHORAGE = ("Anchorage", 61.1743, -149.9962)
DELHI = ("Delhi", 28.5665, 77.1031)
NAGPUR = ("Nagpur", 21.0922, 79.0472)

LEGS = [
    (NEW_YORK, LONDON), (NEW_YORK, MONTREAL), (NEW_YORK, BERMUDA), (GANDER, SHANNON),
    (HONOLULU, TOKYO), (ROME, CAIRO), (BOMBAY, NAIROBI), (NADI, APIA), (BOSTON, HALIFAX),
    (OSLO, ANCHORAGE), (DELHI, NAGPUR), (NEW_YORK, GANDER),
]


def distance_km(a, b):
    """Haversine."""
    lat1, lon1, lat2, lon2 = (math.radians(x) for x in (*a, *b))
    h = (math.sin((lat2 - lat1) / 2) ** 2
         + math.cos(lat1) * math.cos(lat2) * math.sin((lon2 - lon1) / 2) ** 2)
    return 2 * RADIUS_KM * math.asin(math.sqrt(h))


def sample_points(a, b):
    """n = ceil(d / 25) points, point i at fraction (i + 0.5) / n along the great circle."""
    d = distance_km(a, b)
    n = math.ceil(d / SPACING_KM)
    angle = d / RADIUS_KM
    ends = []
    for lat, lon in (a, b):
        lat, lon = math.radians(lat), math.radians(lon)
        ends.append((math.cos(lat) * math.cos(lon), math.cos(lat) * math.sin(lon), math.sin(lat)))
    for i in range(n):
        f = (i + 0.5) / n
        p = math.sin((1 - f) * angle) / math.sin(angle)
        q = math.sin(f * angle) / math.sin(angle)
        x, y, z = (p * u + q * v for u, v in zip(*ends))
        yield math.degrees(math.atan2(z, math.hypot(x, y))), math.degrees(math.atan2(y, x))


def cell(lat, lon, per_degree):
    """The row and column of the cell holding a place, in a grid from 90 S and 180 W."""
    row = min(int((lat + 90) * per_degree), 180 * per_degree - 1)
    column = math.floor((lon + 180) * per_degree) % (360 * per_degree)
    return row, column


def is_land(mask, lat, lon):
    row, column = cell(lat, lon, 4)
    index = row * 1440 + column
    return mask[10 + index // 8] >> (index % 8) & 1 == 1


def ocean_value(oceans, lat, lon):
    row, column = cell(lat, lon, 1)
    return oceans[10 + row * 360 + column]


def leg(first, second, mask, oceans):
    a, b = first[1:], second[1:]
    points = list(sample_points(a, b))
    water = [point for point in points if not is_land(mask, *point)]
    counts = {value: 0 for value in NAMES}
    for point in water:
        if value := ocean_value(oceans, *point):
            counts[value] += 1
    # The most samples; of equals, the lowest value.
    best = min(counts, key=lambda value: (-counts[value], value))
    return {"name": f"{first[0]} to {second[0]}",
            "from": {"latDeg": a[0], "lonDeg": a[1]},
            "to": {"latDeg": b[0], "lonDeg": b[1]},
            "distanceKm": round(distance_km(a, b), 3),
            "sampleCount": len(points),
            "waterKm": SPACING_KM * len(water),
            "ocean": NAMES[best] if counts[best] * SPACING_KM > OCEAN_OVER_KM else None}


def legs():
    mask = (WORLD / "landmask.bin").read_bytes()
    oceans = (WORLD / "oceans.bin").read_bytes()
    return [leg(first, second, mask, oceans) for first, second in LEGS]


def main():
    lines = [json.dumps(entry) for entry in legs()]
    OUTPUT.write_text('{"source": "tools/reference_geography.py", "legs": [\n'
                      + ",\n".join(lines) + "\n]}\n")


if __name__ == "__main__":
    main()
