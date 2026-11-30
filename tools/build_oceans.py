#!/usr/bin/env python3
"""Build App/Resources/World/oceans.bin from Natural Earth. Standard library only.

Systems Detail 2.2: which ocean each 1 degree cell belongs to. The rules read it; nothing draws it.
The file is a header (magic, version, columns, rows, little-endian) and one byte to a cell, row by
row from the south, each from 180 W.

Only +, -, * and / on the source's numbers decide a cell, so Mac and Linux write the same bytes.
"""
import csv
import json
import math
import struct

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


def build(source, names, output):
    with names.open(encoding="utf-8", newline="") as file:
        table = {row["name"]: OCEANS[row["ocean"]] for row in csv.DictReader(file)}
    features = json.loads(source.read_text(encoding="utf-8"))["features"]
    if unmapped := sorted({f["properties"]["name"] for f in features} - set(table)):
        raise ValueError(f"{names.name} has no ocean for {unmapped}")
    cells = bytearray([UNSET]) * (COLUMNS * ROWS)
    for feature in features:
        value = table[feature["properties"]["name"]]
        for rings in polygons(feature["geometry"]):
            fill(cells, rings, value)
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_bytes(HEADER.pack(MAGIC, VERSION, COLUMNS, ROWS) + bytes(cells))
