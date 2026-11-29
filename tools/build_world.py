#!/usr/bin/env python3
"""Build App/Resources/World/airports.json. Standard library only."""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CACHE = ROOT / "tools/cache"
SOURCE = "ourairports_airports_6ad5c76.csv"


def build(curated, source, output):
    raise NotImplementedError
