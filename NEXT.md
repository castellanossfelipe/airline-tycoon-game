S1.1a (ocean map) is merged (PR #29). S1.1b stopped on a question: issue #23 expects New York to Montreal to have 0 water km, but the decided rules give 25 (one sample in the Hudson at the Tappan Zee); next, after the owner's answer: tests for leg sampling in JBGeo (branch s1.1b-leg-geography, reference and fixture committed).

## Later

- G0 open item 1: a 200 ms stall at 49.97 s of Instruments run 1, cause unknown, not seen again in 68 s of drag, flick and pinch. Tripwire: a stall over 100 ms seen again is a bug to fix at S0.4 (ADR 0002).
- G0 open item 2: no recording of the spin alone; that run 1 included some is an inference (ADR 0002).
- No 60 fps cap, decided 29 Nov 2026; S1.6 re-measures on the iPhone 13.
- Tarawa: Hawkins Field on Betio is 9 km from the nearest 10m coast, so the 5 km check will fail at S3.1. Decide then.
- S1.6: airports get dots, so review how Wake, Bermuda and the others read at wide zoom.
- Culling checks all 7,658 coast chunks every frame. G0 needs no grid (ADR 0002); look again at S3.1.
- S1.6: re-measure G0 with 60 arcs, airport dots and the label layout in the scene (G0 had 20 arcs, no dots, no layout; ADR 0002).
- The label draw time moved between sections at G0 and is not understood (ADR 0002).
- S0.3 v0 airports carry id, city, name, tags only; populations, traits, dated runways and names, successor, hot flag and runway ends arrive in the full data build. Paris, Rome, Oslo and London use the 1946 field.
- ENFB is also the OurAirports code of an oil platform (Statfjord B); the S3.1 regional-town filter must exclude it so ids never collide.
- S0.3 deferred issue #4's 'dated runway entries in date order' test to S3.1, when dated runways arrive.
- allow_type exists for BGBW only; if S3.1 finds more mistyped real fields, use the same column.
- build_coastlines.py settles near-tie corners by float noise. On Linux chunk 406 differs from the Mac (one corner of a 1.6 km island, 0.01 deg). A fixed tie rule would also change chunks 129, 943, 3262, 4096 and 5241 on the Mac, so it was not applied (decided 29 Nov 2026). CI skips test_a_rebuild_gives_the_committed_chunks for this reason. Revisit only if coastlines are ever rebuilt off the Mac.
- S0.4 deferred save backups (Software Design 7 keeps the last 3 versions): only `save.json` is kept.
- S0.4 has no away cap (Systems Detail 11.3): the whole gap is earned. Clock set back and forward again earns the same hours again. Accepted for a single-player offline game (decided 29 Nov 2026); revisit only if a global board scores cash (heritage challenges).
- S0.4 pick weights are 1.5 (your cities) and 1.0 only; "in reach and just beyond" (1.5) and "far" (0.6) need range data.
- A route cannot be removed or edited yet, the second tap commits at once, the same pair can be opened twice, and a double-tap on a second airport while one is selected opens a route. Review at S1.5.
- `FrameRecorder.runSummary` and the report parts of `Phone` are unused until S1.6.
- S0.4 shell wiring (what may be written, one store for all windows, a stopping touch is no tap) has no automated test: there is no app test target.
- S1.6: draw plane icons from simTime at display rate; S0.4 moves the dot once a second.
- Privacy manifest declares no APIs. Re-check it when UserDefaults (settings), file timestamps or disk-space calls arrive.
- S0.4's second-tap-opens-a-route is a stopgap; S1.5 replaces it with drawing and Engine.preview.
- GameStore's write rules have no test; consider moving them into a core GameSession when S2.4 and S2.7 grow the save logic.
- Lakes are not drawn and read as land: the coastline and land-mask sources have none. Great Lakes: consider ne_10m_lakes in the art pass (M6). Cosmetic only.
