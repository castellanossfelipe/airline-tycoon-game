#!/usr/bin/env python3
"""Build App/Resources/World/oceans.bin from Natural Earth. Standard library only.

Systems Detail 2.2: which ocean each 1 degree cell belongs to. The rules read it; nothing draws it.
The file is a header (magic, version, columns, rows, little-endian) and one byte to a cell, row by
row from the south, each from 180 W.

A cell whose centre is in a named marine area reads that area's ocean; any other cell takes the
value of the nearest such cell.

Mac and Linux must write the same bytes. A cell's centre is tested with +, -, * and / alone, and
nearness is compared in whole numbers, so float noise settles nothing.
"""
import bisect
import csv
import json
import math
import struct
from pathlib import Path

import build_landmask
import build_world
import manifest

ROOT = Path(__file__).resolve().parents[1]
# The land mask's pinned Natural Earth, so the two maps are of the same world.
BASE_URL = build_landmask.BASE_URL
SOURCE = "ne_10m_geography_marine_polys.geojson"
CACHE = ROOT / "tools/cache"
NAMES = ROOT / "data/ocean_names.csv"
OUTPUT = ROOT / "App/Resources/World/oceans.bin"

CELL_DEG = 1
COLUMNS, ROWS = 360, 180
HEADER = struct.Struct("<4sHHH")
MAGIC, VERSION = b"JBOC", 1

# The map values. A none sea (the Mediterranean, Black and Caspian) is water of no ocean.
OCEANS = {"none": 0, "atlantic": 1, "pacific": 2, "indian": 3, "arctic": 4, "southern": 5}
UNSET = 255


def polygons(geometry):
    return [geometry["coordinates"]] if geometry["type"] == "Polygon" else geometry["coordinates"]


def first_centre(value, origin):
    """The index of the first cell whose centre is at or past `value`."""
    return math.ceil((value - origin) / CELL_DEG - 0.5)


def fill(cells, rings, value):
    """Sets the cells whose centres are inside the polygon, as build_landmask.fill does."""
    crossings = {}
    for ring in rings:
        for (x1, y1, *_), (x2, y2, *_) in zip(ring, ring[1:]):
            for row in range(first_centre(min(y1, y2), -90), first_centre(max(y1, y2), -90)):
                y = -90 + (row + 0.5) * CELL_DEG
                crossings.setdefault(row, []).append(x1 + (y - y1) * (x2 - x1) / (y2 - y1))
    for row, found in crossings.items():
        found.sort()
        for west, east in zip(found[::2], found[1::2]):
            for column in range(first_centre(west, -180), first_centre(east, -180)):
                cells[row * COLUMNS + column] = value


def east_west(columns, column):
    """Of the sorted columns, the nearest one or two going round the world, with the steps to it."""
    at = bisect.bisect_left(columns, column)
    for other in (columns[at - 1], columns[at % len(columns)]):
        steps = abs(other - column)
        yield min(steps, COLUMNS - steps), other


def nearest(water, row, column):
    """The value of the water cell nearest to (row, column), the lower value of two equally near.

    Distance is taken on a flat map: a row is 1000 and a column is 1000 times the cosine of this
    row's latitude, rounded, so that it is the same whole number everywhere."""
    narrow = round(1000 * math.cos(math.radians(-90 + (row + 0.5) * CELL_DEG)))
    best = None
    for rows_away in range(ROWS):
        north_south = (1000 * rows_away) ** 2
        if best and north_south > best[0]:
            break
        for other_row in {row - rows_away, row + rows_away}:
            if columns := water.get(other_row):
                for steps, other in east_west(columns[0], column):
                    found = (north_south + (narrow * steps) ** 2, columns[1][other])
                    best = min(best, found) if best else found
    return best[1]


def fill_the_rest(cells):
    water = {}
    for row in range(ROWS):
        values = {column: cells[row * COLUMNS + column] for column in range(COLUMNS)
                  if cells[row * COLUMNS + column] != UNSET}
        if values:
            water[row] = (sorted(values), values)
    for index, value in enumerate(cells):
        if value == UNSET:
            cells[index] = nearest(water, *divmod(index, COLUMNS))


def build(source, names, output):
    with names.open(encoding="utf-8", newline="") as file:
        table = {row["name"]: OCEANS[row["ocean"]] for row in csv.DictReader(file)}
    # A few small areas have no name. They are left to their neighbours, like land.
    features = [f for f in json.loads(source.read_text(encoding="utf-8"))["features"]
                if f["properties"]["name"]]
    if unmapped := sorted({f["properties"]["name"] for f in features} - set(table)):
        raise ValueError(f"{names.name} has no ocean for {unmapped}")
    cells = bytearray([UNSET]) * (COLUMNS * ROWS)
    for feature in features:
        value = table[feature["properties"]["name"]]
        for rings in polygons(feature["geometry"]):
            fill(cells, rings, value)
    fill_the_rest(cells)
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_bytes(HEADER.pack(MAGIC, VERSION, COLUMNS, ROWS) + bytes(cells))


def main():
    build_world.fetch(BASE_URL + SOURCE, CACHE / SOURCE)
    build(CACHE / SOURCE, NAMES, OUTPUT)
    manifest.update(OUTPUT)


if __name__ == "__main__":
    main()
