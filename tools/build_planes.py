#!/usr/bin/env python3
"""Build App/Resources/World/planes_era3.json from data/planes_era3.json. Standard library only.

The plane types and part options of Systems Detail 3.1 and 3.2. The source is curated by hand; this
checks that every entry has every field and writes one entry to a line.
"""
import json
from pathlib import Path

import manifest

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "data/planes_era3.json"
OUTPUT = ROOT / "App/Resources/World/planes_era3.json"

TYPE_FIELDS = {"id", "name", "engines", "seats", "rangeKm", "cruiseKmh", "runwayNeedM", "pressurized",
               "arrives", "priceDollars", "runningCostPerFhDollars", "available"}
OPTION_FIELDS = {"id", "name", "range", "cruise", "runway", "seats", "price", "fuelCost", "fares",
                 "key", "available"}
SLOTS = ["wings", "engines", "tanks", "cabin"]
# The part every slot of a starting plane has.
STANDARD = "standard"


def check(entries, fields, kind):
    seen = set()
    for entry in entries:
        ident = entry.get("id", "an entry")
        if set(entry) != fields:
            raise ValueError(f"{kind} {ident}: fields {sorted(set(entry) ^ fields)} are missing or unknown")
        if ident in seen:
            raise ValueError(f"{kind} {ident} is listed twice")
        seen.add(ident)
    return seen


def array(entries):
    return ",\n".join(json.dumps(entry, ensure_ascii=False, separators=(",", ":")) for entry in entries)


def build(source, output):
    data = json.loads(source.read_text(encoding="utf-8"))
    types, parts = data["types"], data["parts"]
    check(types, TYPE_FIELDS, "type")
    if missing := [slot for slot in SLOTS if slot not in parts]:
        raise ValueError(f"no options for {missing}")
    for slot in SLOTS:
        if STANDARD not in check(parts[slot], OPTION_FIELDS, slot):
            raise ValueError(f"{slot} has no {STANDARD} option")
    slots = ",\n".join(f'"{slot}":[\n{array(parts[slot])}\n]' for slot in SLOTS)
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(f'{{"types":[\n{array(types)}\n],\n"parts":{{\n{slots}\n}}}}\n', encoding="utf-8")


def main():
    build(SOURCE, OUTPUT)
    manifest.update(OUTPUT)


if __name__ == "__main__":
    main()
