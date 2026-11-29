#!/usr/bin/env python3
"""Build App/Resources/World/landmask.bin from Natural Earth. Standard library only.

Systems Detail 2.2: 0.25 degree cells over the world, and a cell is land if its centre is land. The
rules read it; nothing draws it. The file is a header (magic, version, columns, rows, little-endian)
and one bit to a cell, row by row from the south, each from 180 W, the lowest bit of a byte first.
"""
import json
import math
import struct
import urllib.request
from pathlib import Path

import build_world

ROOT = Path(__file__).resolve().parents[1]
BASE_URL = ("https://raw.githubusercontent.com/nvkelso/natural-earth-vector/"
            "v5.1.2/geojson/")
SOURCES = ["ne_10m_land.geojson", "ne_10m_minor_islands.geojson"]
CACHE = ROOT / "tools/cache"
OUTPUT = ROOT / "App/Resources/World/landmask.bin"

CELL_DEG = 0.25
COLUMNS, ROWS = 1440, 720
HEADER = struct.Struct("<4sHHH")
MAGIC, VERSION = b"JBLM", 1


def polygons(source):
    """Each polygon of the file, as its rings: the outline first, then any holes."""
    for feature in json.loads(source.read_text())["features"]:
        geometry = feature["geometry"]
        if geometry["type"] == "Polygon":
            yield geometry["coordinates"]
        elif geometry["type"] == "MultiPolygon":
            yield from geometry["coordinates"]
        else:
            raise ValueError(f"{source.name}: a {geometry['type']} is not land")


def first_centre(value, origin):
    """The index of the first cell whose centre is at or past `value`."""
    return math.ceil((value - origin) / CELL_DEG - 0.5)


def fill(bits, rings):
    """Sets the cells whose centres are inside the polygon: along each row of centres, those between
    the first and second crossing of its edges, the third and fourth, and so on. Edges are straight
    in longitude and latitude, as GeoJSON has them."""
    crossings = {}
    for ring in rings:
        for (x1, y1, *_), (x2, y2, *_) in zip(ring, ring[1:]):
            # Taking the lower end and not the upper counts a vertex on a row of centres once.
            for row in range(first_centre(min(y1, y2), -90), first_centre(max(y1, y2), -90)):
                y = -90 + (row + 0.5) * CELL_DEG
                crossings.setdefault(row, []).append(x1 + (y - y1) * (x2 - x1) / (y2 - y1))
    for row, found in crossings.items():
        found.sort()
        for west, east in zip(found[::2], found[1::2]):
            for column in range(first_centre(west, -180), first_centre(east, -180)):
                index = row * COLUMNS + column
                bits[index // 8] |= 1 << (index % 8)


def build(sources, output):
    bits = bytearray(COLUMNS * ROWS // 8)
    for source in sources:
        for rings in polygons(source):
            fill(bits, rings)
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_bytes(HEADER.pack(MAGIC, VERSION, COLUMNS, ROWS) + bytes(bits))


def main():
    for name in SOURCES:
        if not (CACHE / name).exists():
            CACHE.mkdir(parents=True, exist_ok=True)
            urllib.request.urlretrieve(BASE_URL + name, CACHE / name)
    build([CACHE / name for name in SOURCES], OUTPUT)
    build_world.write_manifest(OUTPUT.parent)


if __name__ == "__main__":
    main()
