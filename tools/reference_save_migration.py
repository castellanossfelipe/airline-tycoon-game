#!/usr/bin/env python3
"""What a migrated save should have reached and charted (S1.6a), worked out from the golden save
files and the built airport and plane data, not from the Swift migration. Standard library only.

It reads `Packages/JBCore/Tests/Fixtures/save_v1.json` and `save_v2.json` itself. The two rules it
takes from the migration are the ones the design decided: every old save began at New York (KLGA),
and a version 1 plane was a stock Dakota (it held only an id). Reached is New York plus every route
stop. Charted is reached plus every airport that some plane of the fleet, or some saved design,
flies to from a reached city (Systems Detail 4.5 item 3), by the independent rules of
`reference_charting.py`.

`python3 reference_save_migration.py` prints the sets; `--check` compares them with the ones in
`Tests/JBSaveTests/MigrationReachTests.swift` and exits 1 if they differ. Run it from `tools/`.
"""
import json
import re
import sys

import reference_charting as rc
import reference_wind as rw

ROOT = rc.ROOT
FIXTURES = ROOT / "Packages/JBCore/Tests/Fixtures"
SWIFT_TESTS = ROOT / "Packages/JBCore/Tests/JBSaveTests/MigrationReachTests.swift"
START = "KLGA"
STOCK = {"type": "dakota", "wings": "standard", "engines": "standard", "tanks": "standard"}

airports = {x["id"]: x for x in json.loads(rc.AIRPORTS.read_text())}
catalog = json.loads((ROOT / "App/Resources/World/planes_era3.json").read_text())
types = {t["id"]: t for t in catalog["types"]}
parts = {slot: {o["id"]: o for o in options} for slot, options in catalog["parts"].items()}
wind = rw.read_wind()


def stats(spec):
    """Systems Detail 3.2: the multipliers stack."""
    t, w = types[spec["type"]], parts["wings"][spec["wings"]]
    e, k = parts["engines"][spec["engines"]], parts["tanks"][spec["tanks"]]
    return {"range": t["rangeKm"] * w["range"] * e["range"] * k["range"],
            "cruise": t["cruiseKmh"] * w["cruise"] * e["cruise"],
            "runway": t["runwayNeedM"] * w["runway"] * e["runway"], "engines": t["engines"]}


def specs_of(save):
    """Every plane in the fleet and every saved design. A version 1 plane has no spec: a stock Dakota."""
    found = [plane.get("spec", STOCK) for plane in save["fleet"].values()]
    found += [design["spec"] for design in save.get("designs", {}).values()]
    return found


def reached_of(save):
    return {START} | {stop for route in save["routes"].values() for stop in route["stops"]}


def charted_of(save):
    reached = reached_of(save)
    flyers = [stats(spec) for spec in specs_of(save)]
    out = set(reached)
    for code in airports:
        if code in reached:
            continue
        for start in reached:
            for flyer in flyers:
                rc.PLANES["migrated"] = flyer
                if rc.classify("migrated", start, code, airports, wind)[0] == "charted":
                    out.add(code)
    return out


def swift_sets():
    """The literal sets in the Swift tests, by name."""
    text = SWIFT_TESTS.read_text()
    found = {}
    for name in ("v1Reached", "v2Reached", "v1Charted", "v2Charted"):
        body = re.search(rf"let {name}: Set<String> = \[(.*?)\]", text, re.S).group(1)
        found[name] = set(re.findall(r'"([A-Z0-9]+)"', body))
    return found


def main():
    results = {}
    for tag in ("v1", "v2"):
        save = json.loads((FIXTURES / f"save_{tag}.json").read_text())
        results[f"{tag}Reached"], results[f"{tag}Charted"] = reached_of(save), charted_of(save)
    if "--check" not in sys.argv:
        for name, cities in results.items():
            print(name, len(cities), sorted(cities))
        return
    expected, bad = swift_sets(), []
    for name, cities in results.items():
        if cities != expected[name]:
            bad.append(f"{name}: only here {sorted(cities - expected[name])}, "
                       f"only in Swift {sorted(expected[name] - cities)}")
    if bad:
        sys.exit("the Swift expected sets differ from this reference:\n" + "\n".join(bad))
    print("the reference and the Swift tests agree:", {n: len(c) for n, c in results.items()})


if __name__ == "__main__":
    main()
