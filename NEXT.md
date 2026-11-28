S0.6 Coastline detail (issue #15) done. Next slice: S0.2c (issue #3).

## Later

- Tarawa: Hawkins Field on Betio is 9 km from the nearest 10m coast, so the 5 km check will fail at S3.1. Decide then.
- S1.6: airports get dots, so review how Wake, Bermuda and the others read at wide zoom.
- Culling checks all 7,658 coast chunks every frame (0.36 ms on the Mac). A coarse grid could cut that if G0 needs it.
- Measure the fixed cost per frame at G0.
