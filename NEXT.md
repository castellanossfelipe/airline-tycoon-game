S0.2c on branch `s0.2c-g0`, checkpoint 1 (core green): next is the app side (themes, stress scene, controls, HUD), after Felipe picks the 1x/4x/10x view centres. No failing test.

## Later

- Tarawa: Hawkins Field on Betio is 9 km from the nearest 10m coast, so the 5 km check will fail at S3.1. Decide then.
- S1.6: airports get dots, so review how Wake, Bermuda and the others read at wide zoom.
- Culling checks all 7,658 coast chunks every frame (0.36 ms on the Mac). A coarse grid could cut that if G0 needs it.
- Measure the fixed cost per frame at G0.
