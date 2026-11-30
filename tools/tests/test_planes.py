import copy
import hashlib
import json
from pathlib import Path

import pytest

import build_planes

ROOT = Path(__file__).resolve().parents[2]
OUTPUT = ROOT / "App/Resources/World/planes_era3.json"

# Typed from docs/systems-detail.md 3.1, not from the data file:
# id, name, engines, seats, range km, cruise km/h, runway need m, pressurized, arrives, price, running per fh.
TYPES = [
    ("dakota", "Dakota", 2, 21, 1500, 270, 1000, False, "1946 (start)", 120_000, 150),
    ("skymaster", "Skymaster", 4, 44, 3400, 360, 1600, False, "1946", 900_000, 420),
    ("connie", "Connie", 4, 60, 3900, 480, 1800, True, "1946–47", 2_400_000, 620),
    ("liner", "Liner", 2, 40, 1200, 440, 1300, True, "1948", 1_200_000, 330),
    ("whisper", "Whisper", 4, 48, 1800, 510, 1500, True, "Apr 1953", 1_800_000, 470),
    ("seven-seas", "Seven Seas", 4, 90, 6500, 550, 1940, True, "Jun 1956", 4_500_000, 900),
]
TYPE_FIELDS = ["id", "name", "engines", "seats", "rangeKm", "cruiseKmh", "runwayNeedM", "pressurized",
               "arrives", "priceDollars", "runningCostPerFhDollars"]
# Systems Detail's issue #37: only these two can be bought in S1.3.
AVAILABLE_TYPES = {"dakota", "skymaster"}

# Typed from 3.2: slot, id, name, then the multipliers (range, cruise, runway need, seats, price,
# fuel cost, fares) and the key.
START = {"start": True}
PARTS = [
    ("wings", "standard", "Standard", 1, 1, 1, 1, 1.00, 1, 1, START),
    ("wings", "long-span", "Long-span", 1.08, 1, 1.15, 1, 1.05, 1, 1, START),
    ("wings", "short-field", "Short-field", 0.95, 0.95, 0.75, 1, 1.05, 1, 1, {"fromYear": 1947}),
    ("engines", "standard", "Standard", 1, 1, 1, 1, 1.00, 1, 1, START),
    ("engines", "power", "Power", 1, 1.08, 0.90, 1, 1.10, 1.15, 1, {"fromYear": 1947}),
    ("engines", "economy", "Economy", 1.06, 0.95, 1, 1, 1.00, 0.90, 1, {"fromYear": 1948}),
    ("tanks", "standard", "Standard", 1, 1, 1, 1, 1.00, 1, 1, START),
    ("tanks", "extra", "Extra tanks", 1.12, 1, 1, 0.90, 1.03, 1, 1, START),
    ("tanks", "ferry", "Ferry tanks", 1.25, 1, 1, 0.75, 1.05, 1, 1, {"fromYear": 1949}),
    ("cabin", "standard", "Standard", 1, 1, 1, 1, 1.00, 1, 1, START),
    ("cabin", "sleeper", "Sleeper berths", 1, 1, 1, 0.6, 1.05, 1, 1, {"start": True, "pressurizedOnly": True}),
    ("cabin", "tourist", "Tourist class", 1, 1, 1, 1.2, 1.00, 1, 0.8, {"milestone": "A10"}),
    ("cabin", "freighter", "Freighter", 1, 1, 1, 0, 1.00, 1, 1,
     {"engineering": "Conversion line", "fromYear": 1950}),
    ("cabin", "combi", "Combi", 1, 1, 1, 0.5, 1.00, 1, 1, {"fromYear": 1950}),
]
MULTIPLIERS = ["range", "cruise", "runway", "seats", "price", "fuelCost", "fares"]


def built():
    return json.loads(OUTPUT.read_text(encoding="utf-8"))


def source():
    return json.loads(build_planes.SOURCE.read_text(encoding="utf-8"))


def test_the_build_is_deterministic_and_matches_the_committed_file(tmp_path):
    one, two = tmp_path / "one.json", tmp_path / "two.json"
    build_planes.build(build_planes.SOURCE, one)
    build_planes.build(build_planes.SOURCE, two)
    assert one.read_bytes() == two.read_bytes() == OUTPUT.read_bytes()


def test_the_build_script_updates_only_its_own_manifest_entry(tmp_path, monkeypatch):
    stale = {"version": 1, "sha256": "stale"}
    (tmp_path / "manifest.json").write_text(json.dumps({"files": {"wind.bin": stale}}))
    monkeypatch.setattr(build_planes, "OUTPUT", tmp_path / "planes_era3.json")
    build_planes.main()
    own = {"version": 1, "sha256": hashlib.sha256((tmp_path / "planes_era3.json").read_bytes()).hexdigest()}
    assert json.loads((tmp_path / "manifest.json").read_text())["files"] == {
        "planes_era3.json": own, "wind.bin": stale}


def test_the_file_has_the_six_types_with_every_field():
    types = built()["types"]
    assert [plane["id"] for plane in types] == [row[0] for row in TYPES]
    for plane in types:
        assert set(plane) == set(TYPE_FIELDS) | {"available"}


def test_every_number_of_every_type_is_the_documents():
    for plane, row in zip(built()["types"], TYPES, strict=True):
        assert plane == dict(zip(TYPE_FIELDS, row)) | {"available": row[0] in AVAILABLE_TYPES}


def test_the_file_has_all_14_part_options_with_every_field():
    parts = built()["parts"]
    assert {slot: len(options) for slot, options in parts.items()} == {
        "wings": 3, "engines": 3, "tanks": 3, "cabin": 5}
    for options in parts.values():
        for option in options:
            assert set(option) == {"id", "name", "key", "available", *MULTIPLIERS}


def test_every_multiplier_and_key_is_the_documents():
    found = [(slot, option["id"], option["name"], *(option[m] for m in MULTIPLIERS), option["key"])
             for slot, options in built()["parts"].items() for option in options]
    assert found == PARTS


def test_only_the_standard_cabin_is_offered():
    offered = {(slot, option["id"]) for slot, options in built()["parts"].items()
               for option in options if option["available"]}
    assert offered == {(slot, ident) for slot, ident, *_ in PARTS if slot != "cabin"} | {("cabin", "standard")}


def broken(change):
    data = copy.deepcopy(source())
    change(data)
    return data


@pytest.mark.parametrize("change, named", [
    (lambda d: d["types"][0].pop("seats"), "dakota"),
    (lambda d: d["types"][1].update(extra=1), "skymaster"),
    (lambda d: d["types"].append(d["types"][0]), "dakota"),
    (lambda d: d["parts"]["wings"][1].pop("cruise"), "long-span"),
    (lambda d: d["parts"]["tanks"].append(d["parts"]["tanks"][1]), "extra"),
    (lambda d: d["parts"].pop("cabin"), "cabin"),
    (lambda d: d["parts"]["engines"].pop(0), "standard"),
], ids=["no-seats", "unknown-field", "type-twice", "no-cruise", "option-twice", "no-slot", "no-standard"])
def test_a_source_that_is_wrong_fails_the_build_and_writes_nothing(tmp_path, change, named):
    path = tmp_path / "planes.json"
    path.write_text(json.dumps(broken(change)))
    with pytest.raises(ValueError, match=named):
        build_planes.build(path, tmp_path / "out.json")
    assert not (tmp_path / "out.json").exists()
