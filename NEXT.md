S0.2c on branch `s0.2c-g0`: G0 passed (Canvas); ADR 0002 has every run and waits for Felipe's review. Don't accept or merge before it. After: merge, then S0.3 (issue #4). No failing test.

## Later

- Tarawa: Hawkins Field on Betio is 9 km from the nearest 10m coast, so the 5 km check will fail at S3.1. Decide then.
- S1.6: airports get dots, so review how Wake, Bermuda and the others read at wide zoom.
- Culling checks all 7,658 coast chunks every frame. G0 needs no grid (ADR 0002); look again at S3.1.
- S1.6: re-measure G0 with 60 arcs, airport dots and the label layout in the scene (G0 had 20 arcs, no dots, no layout; ADR 0002).
- The label draw time moved between sections at G0 and is not understood (ADR 0002).
