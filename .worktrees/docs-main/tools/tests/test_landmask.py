import functools
import json
import math
import struct
from pathlib import Path

import pytest

import build_landmask

ROOT = Path(__file__).resolve().parents[2]
OUTPUT = ROOT / "App/Resources/World/landmask.bin"
AIRPORTS = ROOT / "App/Resources/World/airports.json"

# The layout: magic, version, columns, rows (little-endian), then one bit to a cell, row by row from
# the south, each from 180 W, the lowest bit of a byte first.
HEADER = struct.Struct("<4sHHH")
COLUMNS, ROWS = 1440, 720
EARTH_KM = 6371
SAMPLE_KM = 25


def is_land(data, lat, lon):
    row = min(int((lat + 90) / 0.25), ROWS - 1)
    column = int((lon + 180) / 0.25) % COLUMNS
    index = row * COLUMNS + column
    return bool(data[HEADER.size + index // 8] >> (index % 8) & 1)


@functools.cache
def mask():
    return OUTPUT.read_bytes()


def test_the_file_is_a_header_and_one_bit_for_every_quarter_degree_cell():
    assert HEADER.unpack_from(mask()) == (b"JBLM", 1, COLUMNS, ROWS)
    assert len(mask()) == HEADER.size + COLUMNS * ROWS // 8


def test_gander_is_land():
    [gander] = [a for a in json.loads(AIRPORTS.read_text()) if a["id"] == "CYQX"]
    assert is_land(mask(), gander["latDeg"], gander["lonDeg"])


def test_the_mid_atlantic_is_water():
    assert not is_land(mask(), 45, -40)


# The two water tests, on the built airports and mask.

def vector(lat, lon):
    lat, lon = math.radians(lat), math.radians(lon)
    return (math.cos(lat) * math.cos(lon), math.cos(lat) * math.sin(lon), math.sin(lat))


def samples(first, second):
    """(km from `first`, km to `second`, is it water) every 25 km along the great circle, and at
    the far end."""
    airports = {a["id"]: a for a in json.loads(AIRPORTS.read_text())}
    a, b = (vector(airports[code]["latDeg"], airports[code]["lonDeg"]) for code in (first, second))
    total = math.acos(sum(x * y for x, y in zip(a, b)))
    length = total * EARTH_KM
    found = []
    for km in [*range(0, math.ceil(length), SAMPLE_KM), length]:
        turned = km / EARTH_KM
        x, y, z = ((math.sin(total - turned) * p + math.sin(turned) * q) / math.sin(total)
                   for p, q in zip(a, b))
        lat, lon = math.degrees(math.asin(z)), math.degrees(math.atan2(y, x))
        found.append((km, length - km, not is_land(mask(), lat, lon)))
    return found


def test_new_york_to_bermuda_is_over_95_percent_water():
    water = [wet for _, _, wet in samples("KLGA", "TXKF")]
    assert sum(water) / len(water) > 0.95


def test_gander_to_shannon_is_all_water_more_than_100_km_from_either_airport():
    crossing = [(km, wet) for km, left, wet in samples("CYQX", "EINN") if km > 100 and left > 100]
    assert len(crossing) > 100
    assert [km for km, wet in crossing if not wet] == []


# The cell rule, on made-up land.

def square(west, south, east, north):
    return [[west, south], [east, south], [east, north], [west, north], [west, south]]


def write_land(path, features):
    path.write_text(json.dumps({"type": "FeatureCollection", "features": [
        {"type": "Feature", "geometry": geometry} for geometry in features]}))
    return path


def build(tmp_path, *sources):
    paths = [write_land(tmp_path / f"{number}.geojson", features)
             for number, features in enumerate(sources)]
    output = tmp_path / "landmask.bin"
    build_landmask.build(paths, output)
    return output.read_bytes()


def land_cells(data):
    """The south-west corner of every land cell."""
    return {(-90 + index // COLUMNS * 0.25, -180 + index % COLUMNS * 0.25)
            for index in range(COLUMNS * ROWS)
            if data[HEADER.size + index // 8] >> (index % 8) & 1}


def polygon(*rings):
    return {"type": "Polygon", "coordinates": list(rings)}


def test_a_cell_is_land_only_if_its_centre_is_land(tmp_path):
    # The first square holds a centre and little else; the second covers most of a cell round it.
    holds_the_centre = polygon(square(10.1, 20.1, 10.15, 20.15))
    misses_the_centre = polygon(square(30.0, 40.0, 30.25, 40.12))
    assert land_cells(build(tmp_path, [holds_the_centre, misses_the_centre])) == {(20.0, 10.0)}


def test_a_hole_in_the_land_is_water(tmp_path):
    ring = polygon(square(0, 0, 0.75, 0.75), square(0.25, 0.25, 0.5, 0.5))
    found = land_cells(build(tmp_path, [ring]))
    assert len(found) == 8
    assert (0.25, 0.25) not in found


def test_every_part_of_every_source_is_land(tmp_path):
    two_parts = {"type": "MultiPolygon", "coordinates": [[square(0, 0, 0.25, 0.25)],
                                                         [square(1, 0, 1.25, 0.25)]]}
    islands = polygon(square(2, 0, 2.25, 0.25))
    assert land_cells(build(tmp_path, [two_parts], [islands])) == {(0, 0), (0, 1), (0, 2)}


def test_the_corners_of_the_world_are_cells(tmp_path):
    corners = [polygon(square(-180, -90, -179.75, -89.75)), polygon(square(179.75, 89.75, 180, 90))]
    assert land_cells(build(tmp_path, corners)) == {(-90, -180), (89.75, 179.75)}


def test_build_is_deterministic_and_matches_the_committed_file(tmp_path):
    sources = [build_landmask.CACHE / name for name in build_landmask.SOURCES]
    assert all(path.exists() for path in sources), "run tools/build_landmask.py to fetch the source"
    one, two = tmp_path / "one.bin", tmp_path / "two.bin"
    build_landmask.build(sources, one)
    build_landmask.build(sources[::-1], two)
    assert one.read_bytes() == two.read_bytes() == OUTPUT.read_bytes()
