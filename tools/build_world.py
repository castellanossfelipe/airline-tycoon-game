#!/usr/bin/env python3
"""Build App/Resources/World/airports.json. Standard library only.

The airports are curated in data/airports_era3.csv; position and elevation come from OurAirports,
joined on the row's `ourairports` id if it has one, otherwise on its ICAO `id`. `id` is the key
saves store, not a claim about which field was in use in 1946.
"""
import csv
import json
import math
import urllib.request
from pathlib import Path

import manifest

ROOT = Path(__file__).resolve().parents[1]
# OurAirports updates every night, so one commit of its data repository is pinned.
COMMIT = "6ad5c76c6d890471a65c873b440adfff75befd54"
URL = f"https://raw.githubusercontent.com/davidmegginson/ourairports-data/{COMMIT}/airports.csv"
CACHE = ROOT / "tools/cache"
SOURCE = f"ourairports_airports_{COMMIT[:7]}.csv"
CURATED = ROOT / "data/airports_era3.csv"
OUTPUT = ROOT / "App/Resources/World/airports.json"
DIVERSION_OUTPUT = ROOT / "App/Resources/World/diversion_fields.json"
# Diversion fields (Systems Detail 4.3): large and medium airports within this distance of a curated one.
DIVERSION_TYPES = {"large_airport", "medium_airport"}
DIVERSION_REGION_KM = 2000  # [tune]
EARTH_KM = 6371

REQUIRED = ["id", "city", "name", "tags", "base_runway_m", "hot"]
TAGS = set("SHXGIBRW")
# A heliport, seaplane base or oil platform is the wrong record, unless the row allows its type.
AIRPORT_TYPES = {"large_airport", "medium_airport", "small_airport", "closed"}


def read_csv(path):
    with path.open(encoding="utf-8", newline="") as file:
        return list(csv.DictReader(file))


def airport(row, records):
    for column in REQUIRED:
        if not row[column].strip():
            raise ValueError(f"{row['id'] or 'a row'}: {column} is empty")
    tags = row["tags"].split()
    if unknown := set(tags) - TAGS:
        raise ValueError(f"{row['id']}: unknown tags {sorted(unknown)}")
    if row["hot"] not in {"true", "false"}:
        raise ValueError(f"{row['id']}: hot is {row['hot']!r}, not true or false")
    ident = row["ourairports"] or row["id"]
    record = records.get(ident)
    if record is None:
        raise ValueError(f"{row['id']}: OurAirports has no airport {ident}")
    kind = record["type"]
    if kind not in AIRPORT_TYPES and kind != row["allow_type"]:
        raise ValueError(f"{row['id']}: OurAirports {ident} is a {kind}, not an airport")
    for field in ["latitude_deg", "longitude_deg", "elevation_ft"]:
        if not record[field]:
            raise ValueError(f"{row['id']}: OurAirports {ident} has no {field}")
    return {"id": row["id"], "city": row["city"], "name": row["name"], "tags": tags,
            "latDeg": float(record["latitude_deg"]), "lonDeg": float(record["longitude_deg"]),
            "elevationFt": int(record["elevation_ft"]),
            "baseRunwayM": int(row["base_runway_m"]), "hot": row["hot"] == "true"}


def build(curated, source, output):
    records = {record["ident"]: record for record in read_csv(source)}
    airports = {}
    for row in read_csv(curated):
        if row["id"] in airports:
            raise ValueError(f"{row['id']} is listed twice")
        airports[row["id"]] = airport(row, records)
    # One airport to a line, so a change reads well in a diff.
    lines = [json.dumps(airports[key], ensure_ascii=False, separators=(",", ":"))
             for key in sorted(airports)]
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text("[\n" + ",\n".join(lines) + "\n]\n", encoding="utf-8")


def _km(a, b):
    la, lb = math.radians(a[0]), math.radians(b[0])
    h = math.sin((lb - la) / 2) ** 2 + math.cos(la) * math.cos(lb) * math.sin(math.radians(b[1] - a[1]) / 2) ** 2
    return 2 * EARTH_KM * math.asin(math.sqrt(h))


def build_diversion_fields(curated, source, output):
    """The never-drawn layer of landplane fields that only the 60-minute band uses."""
    records = read_csv(source)
    by_ident = {record["ident"]: record for record in records}
    centres, taken = [], set()
    for row in read_csv(curated):
        ident = row["ourairports"] or row["id"]
        taken |= {row["id"], ident}
        record = by_ident[ident]
        centres.append((float(record["latitude_deg"]), float(record["longitude_deg"])))
    fields, skipped = {}, 0
    for record in records:
        if record["type"] not in DIVERSION_TYPES or record["ident"] in taken:
            continue
        if not record["latitude_deg"] or not record["longitude_deg"]:
            skipped += 1
            continue
        place = (float(record["latitude_deg"]), float(record["longitude_deg"]))
        if any(_km(place, centre) <= DIVERSION_REGION_KM for centre in centres):
            fields[record["ident"]] = {"id": record["ident"], "latDeg": place[0], "lonDeg": place[1]}
    lines = [json.dumps(fields[key], separators=(",", ":")) for key in sorted(fields)]
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text("[\n" + ",\n".join(lines) + "\n]\n", encoding="utf-8")
    print(f"{len(fields)} diversion fields, {skipped} skipped without a position")


def fetch(url, path):
    """Downloads a source into the cache, once. It takes its name only when whole."""
    if not path.exists():
        path.parent.mkdir(parents=True, exist_ok=True)
        part = path.with_name(path.name + ".part")
        try:
            urllib.request.urlretrieve(url, part)
            part.replace(path)
        finally:
            part.unlink(missing_ok=True)


def main():
    fetch(URL, CACHE / SOURCE)
    build(CURATED, CACHE / SOURCE, OUTPUT)
    manifest.update(OUTPUT)
    build_diversion_fields(CURATED, CACHE / SOURCE, DIVERSION_OUTPUT)
    manifest.update(DIVERSION_OUTPUT)


if __name__ == "__main__":
    main()
