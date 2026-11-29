#!/usr/bin/env python3
"""Build App/Resources/World/landmask.bin from Natural Earth. Standard library only."""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCES = ["ne_10m_land.geojson", "ne_10m_minor_islands.geojson"]
CACHE = ROOT / "tools/cache"


def build(sources, output):
    raise NotImplementedError
