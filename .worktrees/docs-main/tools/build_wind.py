#!/usr/bin/env python3
"""Build App/Resources/World/wind.bin from data/wind_ncep_600hpa.csv. Standard library only.

Systems Detail 2.4: the mean wind of each 5 degree cell, in km/h. A cell's value weights the 2.5
degree source nodes in it 1/4, 1/2, 1/4 each way, so its edge nodes are shared with its neighbours.
The file is a header (magic, version, columns, rows, little-endian), then u (east) and v (north) of
each cell as little-endian Float32, row by row from the south, each from 180 W.

Mac and Linux must write the same bytes: only +, * and a fixed order of adding are used.
"""
import csv
import struct
from pathlib import Path

import manifest

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "data/wind_ncep_600hpa.csv"
OUTPUT = ROOT / "App/Resources/World/wind.bin"

COLUMNS, ROWS = 72, 36
HEADER = struct.Struct("<4sHHH")
CELL = struct.Struct("<ff")
MAGIC, VERSION = b"JBWD", 1
# The source's step, and so the number of steps round the world.
NODE_DEG = 2.5
NODE_ROWS, NODE_COLUMNS = 73, 144
WEIGHTS = (0.25, 0.5, 0.25)
KMH_PER_MS = 3.6


def read_nodes(source):
    """(u, v) in m/s for each node, by the row from 90 S and the column from 180 W."""
    nodes = {}
    with source.open(encoding="utf-8", newline="") as file:
        for row in csv.DictReader(line for line in file if not line.startswith("#")):
            south = round((float(row["lat"]) + 90) / NODE_DEG)
            east = round((float(row["lon"]) + 180) / NODE_DEG) % NODE_COLUMNS
            nodes[south, east] = float(row["u_ms"]), float(row["v_ms"])
    if len(nodes) != NODE_ROWS * NODE_COLUMNS:
        raise ValueError(f"{source.name} holds {len(nodes)} nodes, not {NODE_ROWS * NODE_COLUMNS}")
    return nodes


def cell(nodes, row, column):
    u = v = 0.0
    for i, north_south in enumerate(WEIGHTS):
        for j, east_west in enumerate(WEIGHTS):
            node = nodes[2 * row + i, (2 * column + j) % NODE_COLUMNS]
            u += north_south * east_west * node[0]
            v += north_south * east_west * node[1]
    return u * KMH_PER_MS, v * KMH_PER_MS


def build(source, output):
    nodes = read_nodes(source)
    cells = [CELL.pack(*cell(nodes, row, column))
             for row in range(ROWS) for column in range(COLUMNS)]
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_bytes(HEADER.pack(MAGIC, VERSION, COLUMNS, ROWS) + b"".join(cells))


def main():
    build(SOURCE, OUTPUT)
    manifest.update(OUTPUT)


if __name__ == "__main__":
    main()
