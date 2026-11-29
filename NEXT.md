S0.3 (issue #4) done: 60 airports and the 0.25° land mask are built and decoded by JBWorld; check on the phone that the console says "Loaded 60 airports". The tidy after it is done: CI also rebuilds the airports and land mask and runs pytest (tools.yml). Next: S0.4 (issue #6), starting with the test for `apply(createRoute)`.

## Later

- G0 open item 1: a 200 ms stall at 49.97 s of Instruments run 1, cause unknown, not seen again in 68 s of drag, flick and pinch. Tripwire: a stall over 100 ms seen again is a bug to fix at S0.4 (ADR 0002).
- G0 open item 2: no recording of the spin alone; that run 1 included some is an inference (ADR 0002).
- Cool-down: cap the game at 60 fps or not.
- Tarawa: Hawkins Field on Betio is 9 km from the nearest 10m coast, so the 5 km check will fail at S3.1. Decide then.
- S1.6: airports get dots, so review how Wake, Bermuda and the others read at wide zoom.
- Culling checks all 7,658 coast chunks every frame. G0 needs no grid (ADR 0002); look again at S3.1.
- S1.6: re-measure G0 with 60 arcs, airport dots and the label layout in the scene (G0 had 20 arcs, no dots, no layout; ADR 0002).
- The label draw time moved between sections at G0 and is not understood (ADR 0002).
- S0.3 v0 airports carry id, city, name, tags only; populations, traits, dated runways and names, successor, hot flag and runway ends arrive in the full data build. Paris, Rome, Oslo and London use the 1946 field.
- ENFB is also the OurAirports code of an oil platform (Statfjord B); the S3.1 regional-town filter must exclude it so ids never collide.
- S0.3 deferred issue #4's 'dated runway entries in date order' test to S3.1, when dated runways arrive.
- allow_type exists for BGBW only; if S3.1 finds more mistyped real fields, use the same column.
- build_coastlines.py settles near-tie corners by float noise. On Linux chunk 406 differs from the Mac (one corner of a 1.6 km island, 0.01 deg). A fixed tie rule would also change chunks 129, 943, 3262, 4096 and 5241 on the Mac, so it was not applied (decided 29 Nov 2026). CI skips test_no_source_point_is_far_from_the_line_at_sample_zooms for this reason. Revisit only if coastlines are ever rebuilt off the Mac.
- test_no_source_point_is_far_from_the_line_at_sample_zooms first checks that a rebuild matches the committed chunks, not only the distance rule its name describes; split it at the cool-down.
