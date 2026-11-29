# ADR 0002: The globe is drawn in 2D with SwiftUI Canvas

Date: 28 Nov 2026 · Status: Draft, for review

## Context
Gate G0 (Development Plan, M0): can a SwiftUI `Canvas` globe hold 60 fps on the test iPhone with the S0.6 coastlines, arcs, a range ring and labels? Pass: p95 draw time ≤ 8 ms and no hitches [tune]. Metal was the fallback.

## Decision
**G0 passes. The globe stays on Canvas**, behind the `GlobeRenderer` protocol. Metal is not tried.

## How it was measured
- Every phone number below: **Release build, iPhone 13 (iPhone14,5), 60 Hz, iOS 27.2.1**, Low Power Mode off, brightness 0.60, thermal state nominal at the start and end of every run.
- "Draw time" is the time inside the Canvas drawing closure, over a 60 s run. It does not include the render server's work; Instruments is the check for that.
- The globe moved by itself: a full turn at 40 pt/s at 1x; elsewhere a sway of 39 pt each side, period 8 s [tune].
- Stress scene: coastline, 20 arcs, a 2,500 km ring round New York, text labels.
- Label places are a nudged grid laid over each view: 40, and at 1x a second copy half way round the globe, so **80 places at 1x and 40 in the other views**. Label culling at 1x therefore covers 80. Over a whole turn 55 to 67 are on screen (computed on a Mac, 390×844 view).

## Results

### Draw time, p95 (limit 8 ms)

| View | Centre, zoom | Coast points, still (1) | Label places | Run 1 | Run 2 | Measured on |
| --- | --- | --- | --- | --- | --- | --- |
| A | 40°N 40°W, 1x | 4,810 | 80 | 4.75 ms | 4.88 ms | Release, iPhone 13, iOS 27.2.1 |
| B | New York, 4x | 7,015 | 40 | 4.39 ms | 4.37 ms | Release, iPhone 13, iOS 27.2.1 |
| C | London, 10x | 5,020 | 40 | 4.81 ms | 4.86 ms | Release, iPhone 13, iOS 27.2.1 |
| D | 65°N 10°E, 5.1x | 13,873 | 40 | 5.59 ms | 5.18 ms | Release, iPhone 13, iOS 27.2.1 |
| E | 60°N 10°E, 6x | 13,683 | 40 | 5.17 ms | 5.15 ms | Release, iPhone 13, iOS 27.2.1 |

- **D is 5.2 to 5.6 ms:** its runs differ by 0.41 ms. The other views differ by 0.15 ms or less.
- (1) Computed on a Mac for a 390×844 view, not read from the phone. D and E are the densest views of the S0.6 point budget. During a sway they hold 13,206 to 13,980 (D) and 13,287 to 14,025 (E), so the movement does not make them much easier.
- The centres of A to C were chosen for this gate: A is where the app opens, B has the ring and arcs, and C has coast at 10x (40°N 40°W has none there).

### Hitches
Instruments Animation Hitches, 30 s on view E, HUD off, with drag, flick and pinch: **no hitches** (Release, iPhone 13, iOS 27.2.1).

### What a frame is made of (view A, 1x, median draw time)

| Switches | Median | Measured on |
| --- | --- | --- |
| Stress off, coast off | 0.26 ms (p95 0.29 ms) | Release, iPhone 13, iOS 27.2.1 |
| Stress on, coast off | 4.02 ms | Release, iPhone 13, iOS 27.2.1 |
| Stress on, coast on | 4.34 ms | Release, iPhone 13, iOS 27.2.1 |

- **The fixed cost per frame is 0.26 ms** (disc, ring, the one New York–London arc; HUD off).
- Turning stress on adds about 3.8 ms (20 arcs in place of one, and the labels; the ring is in both). This is not a fixed cost: it depends on what is in the scene.
- Adding the coast raises the total by about 0.3 ms (Release, iPhone 13, iOS 27.2.1). **That is a net difference between two runs, not the coast's own cost:** the timings of the parts moved too (below).

### The label time is not understood
At 1x, the timed label section took about 3.0 ms with the coast off and 1.1 ms with it on (Release, iPhone 13, iOS 27.2.1), for the same label places. Less coast should not make labels dearer.

So part of the frame's cost is moving between sections of the closure. Possible causes, **neither tested**:
- Canvas may put off some preparation until a later call, so the time lands on whichever section triggers it.
- With less work per frame, iOS may run the CPU at a lower clock, so the same work takes longer.

Do not take either figure as the cost of the labels. The total draw time, which the gate uses, includes all of it. Times of single sections, in this ADR or the HUD, are indications only.

## Culling grid: not needed now
The coast choice (detail, fade, culling and picking the points) took about 1.0 to 1.4 ms at p95 on the busiest views (Release, iPhone 13, iOS 27.2.1). On a Mac it was 0.36 ms (Release; S0.6).

**No coarse grid.** The worst p95 of the whole draw is 5.6 ms, 2.4 ms under the limit. A grid would only save part of the culling, which is itself only part of the 1.0 to 1.4 ms. Look again if the number of chunks grows (S3.1, when every airport becomes a coast keep point) or if a 120 Hz target is adopted.

## 60 Hz only
The iPhone 13 shows 60 frames a second, one every 16.7 ms. **Nothing was tested at 120 Hz.**

At 120 Hz a frame lasts 8.3 ms. If a phone drew these scenes in the same time (4.4 to 5.6 ms at p95; Release, iPhone 13, iOS 27.2.1), drawing would take about half to two thirds of the frame, leaving 2.7 ms in the worst view for everything else, the render server included. That is arithmetic, not a result: a 120 Hz phone has a different chip, and the p95 says nothing about the slowest frames. An iPhone app may also need an Info.plist key to run above 60 Hz *(verify)*; the project does not set it.

## What the stress scene does and does not cover
- **Much heavier than the game in text:** 40 or 80 label places, against at most 12 names on screen (Systems Detail 16.2).
- **Heavier in coast than most play:** D and E are the worst views of the coast.
- **Lighter in routes:** 20 arcs. Software Design 8 words the Canvas fallback in terms of 60 routes, which were not tested.
- **Not in it:** airport dots, the label layout, reach tones, route fanning (S1.6).

So this pass does not cover the finished globe. Measure again at S1.6 and with a full network.

## iOS version
Tested on iOS 27.2.1 only. **This ADR makes no claim about a minimum iOS.** The project's deployment target is 18.0 and was not tested.

## Consequences
- The renderer stays Canvas. No G0 fallback is applied: coastline feature size while moving stays unused.
- The `GlobeRenderer` protocol stays, so the choice can be revisited.
- The stress scene, switches and reports are temporary and go at S0.4.

## Still to add before this is accepted
Not in the numbers received so far: the full run reports (frame rate, maximum draw time, coast-choice and label times per view, point and label counts on the phone).
