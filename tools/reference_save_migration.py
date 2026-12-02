#!/usr/bin/env python3
"""What a migrated save should have reached and charted (S1.6a), worked out from the golden saves
and the built airport data, not from the Swift migration.

Prints the sets that `Tests/JBSaveTests/MigrationReachTests.swift` expects. Reached is New York plus
every route stop; charted is reached plus every airport that some plane of the fleet or some saved
design flies to from a reached city (Systems Detail 4.5 item 3), by the independent rules of
`reference_charting.py`. Run it from `tools/`. Standard library only.
"""
import json, sys
import reference_charting as rc, reference_wind as rw
ROOT = rc.ROOT
airports = {x["id"]: x for x in json.loads(rc.AIRPORTS.read_text())}
planes = json.loads((ROOT/"App/Resources/World/planes_era3.json").read_text())
types = {t["id"]: t for t in planes["types"]}
parts = {s: {o["id"]: o for o in l} for s, l in planes["parts"].items()}
wind = rw.read_wind()

def plane(type_, wings="standard", engines="standard", tanks="standard"):
    t = types[type_]; w = parts["wings"][wings]; e = parts["engines"][engines]; k = parts["tanks"][tanks]
    return {"range": t["rangeKm"]*w["range"]*e["range"]*k["range"],
            "cruise": t["cruiseKmh"]*w["cruise"]*e["cruise"],
            "runway": t["runwayNeedM"]*w["runway"]*e["runway"], "engines": t["engines"]}

def charted_from(reached, specs):
    out = set(reached)
    for code, a in airports.items():
        if code in out: continue
        for r in reached:
            s = airports[r]
            for sp in specs:
                rc.PLANES["x"] = sp
                status, kind, d, eff, tw = rc.classify("x", r, code, airports, wind)
                if status == "charted": out.add(code)
    return out

def show(name, reached, specs):
    c = charted_from(reached, specs)
    print(name, "reached:", sorted(reached)); print(name, "charted:", sorted(c), len(c))

dakota = plane("dakota")
oceandak = plane("dakota", wings="long-span", tanks="extra")
hauler = plane("skymaster", wings="short-field", engines="economy", tanks="ferry")
for n,p in [("dakota",dakota),("oceandak",oceandak),("hauler",hauler)]: print(n,p)
show("v1", {"KLGA","EGLL"}, [dakota])
show("v2", {"KLGA","EGLL","CYQX","EINN"}, [dakota, oceandak, hauler])
