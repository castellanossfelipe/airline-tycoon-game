S0.3 (issue #4) stopped on branch s0.3-data-v0 before any build code: EDDI is not an OurAirports ident, ENFB resolves to Statfjord B (an oil platform), and London has 28 airports within 2,000 km (limit 25). Next after Felipe decides: pytest for build_world.py.

## Later

- G0 open item 1: a 200 ms stall at 49.97 s of Instruments run 1, cause unknown, not seen again in 68 s of drag, flick and pinch. Tripwire: a stall over 100 ms seen again is a bug to fix at S0.4 (ADR 0002).
- G0 open item 2: no recording of the spin alone; that run 1 included some is an inference (ADR 0002).
- Cool-down: cap the game at 60 fps or not.
- Tarawa: Hawkins Field on Betio is 9 km from the nearest 10m coast, so the 5 km check will fail at S3.1. Decide then.
- S1.6: airports get dots, so review how Wake, Bermuda and the others read at wide zoom.
- Culling checks all 7,658 coast chunks every frame. G0 needs no grid (ADR 0002); look again at S3.1.
- S1.6: re-measure G0 with 60 arcs, airport dots and the label layout in the scene (G0 had 20 arcs, no dots, no layout; ADR 0002).
- The label draw time moved between sections at G0 and is not understood (ADR 0002).
- S0.3 v0 airports carry id, city, name, tags only; populations, traits, dated runways and names, successor, hot flag and runway ends arrive in the full data build. Paris, Rome, Oslo and London use the 1946 field (see note column).
