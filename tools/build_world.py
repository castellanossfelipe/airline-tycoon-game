#!/usr/bin/env python3
"""Build App/Resources/World/airports.json. Standard library only.

The airports are curated in data/airports_era3.csv; position and elevation come from OurAirports,
joined on the row's `ourairports` id if it has one, otherwise on its ICAO `id`. `id` is the key
saves store, not a claim about which field was in use in 1946. manifest.json, beside it, holds the
SHA-256 of every built data file; each build script rewrites it.
"""
import csv
import hashlib
import json
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
# OurAirports updates every night, so one commit of its data repository is pinned.
COMMIT = "6ad5c76c6d890471a65c873b440adfff75befd54"
URL = f"https://raw.githubusercontent.com/davidmegginson/ourairports-data/{COMMIT}/airports.csv"
CACHE = ROOT / "tools/cache"
SOURCE = f"ourairports_airports_{COMMIT[:7]}.csv"
CURATED = ROOT / "data/airports_era3.csv"
OUTPUT = ROOT / "App/Resources/World/airports.json"

REQUIRED = ["id", "city", "name", "tags"]
TAGS = set("SHXGIBRW")
# A heliport, seaplane base or oil platform is the wrong record, unless the row allows its type.
AIRPORT_TYPES = {"large_airport", "medium_airport", "small_airport", "closed"}
# The version of each built file's format, as manifest.json states it.
MANIFEST_VERSION = 1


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
            "elevationFt": int(record["elevation_ft"])}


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


def write_manifest(directory):
    files = {path.name: {"version": MANIFEST_VERSION,
                         "sha256": hashlib.sha256(path.read_bytes()).hexdigest()}
             for path in sorted(directory.iterdir())
             if path.suffix in {".json", ".bin"} and path.name != "manifest.json"}
    (directory / "manifest.json").write_text(json.dumps({"files": files}, indent=2) + "\n")


def fetch(url, path):
    """Downloads a source into the cache, once. It takes its name only when whole."""
    if not path.exists():
        path.parent.mkdir(parents=True, exist_ok=True)
        part = path.with_name(path.name + ".part")
        urllib.request.urlretrieve(url, part)
        part.replace(path)


def main():
    fetch(URL, CACHE / SOURCE)
    build(CURATED, CACHE / SOURCE, OUTPUT)
    write_manifest(OUTPUT.parent)


if __name__ == "__main__":
    main()
