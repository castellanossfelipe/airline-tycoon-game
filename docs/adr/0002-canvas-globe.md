# ADR 0002: The globe is drawn in 2D with SwiftUI Canvas

Date: 28 Nov 2026 · Status: Accepted

## Context
Gate G0 (Development Plan, M0): can a SwiftUI `Canvas` globe hold 60 fps on the test iPhone with the S0.6 coastlines, arcs, a range ring and labels? Pass: p95 draw time ≤ 8 ms and no hitches [tune]. Metal was the fallback.

## Decision
**G0 is accepted as good enough, and the globe stays on Canvas**, behind the `GlobeRenderer` protocol. Metal is not tried.

**This is the product owner's decision (Felipe, 28 Nov 2026), not a result that met every part of the rule.** The draw time met its limit; the hitch rule was not fully met or fully tested (Hitches, below). No more tests are being run for G0.

## How it was measured
- Every phone number below: **Release build, iPhone 13 (iPhone14,5), 60 Hz, iOS 27.2.1**, Low Power Mode off, brightness 0.60, thermal state nominal at the start and end of every run.
- "Draw time" is the time inside the Canvas drawing closure, over a 60 s run. It does not include the render server's work; Instruments is the check for that.
- The globe moved by itself: a full turn at 40 pt/s at 1x; elsewhere a sway of 39 pt each side, period 8 s [tune].
- Stress scene: coastline, 20 arcs, a 2,500 km ring round New York, text labels.
- Label places are a nudged grid laid over each view: 40, and at 1x a second copy half way round the globe, so **80 places at 1x and 40 in the other views**. Label culling at 1x therefore covers 80. Over a whole turn 55 to 67 are on screen (computed on a Mac, 390×844 view).

## Results

The phone figures below come from the app's run reports: stress on, coast on, HUD off, Grey box theme, **Release, iPhone 13, iOS 27.2.1**. Launch to first globe draw was 0.20 s (run 1) and 0.25 s (run 2).

### Draw time (limit: p95 ≤ 8 ms)

| View | Centre, zoom | Run | Median | p95 | Max | Frames in 60 s (per second) | Measured on |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A | 40°N 40°W, 1x | 1 | 4.32 ms | 4.75 ms | 11.44 ms | 3,637 (60.6) | Release, iPhone 13, iOS 27.2.1 |
| A | | 2 | 4.34 ms | 4.88 ms | 10.44 ms | 3,635 (60.6) | Release, iPhone 13, iOS 27.2.1 |
| B | New York, 4x | 1 | 4.13 ms | 4.39 ms | 8.53 ms | 3,636 (60.6) | Release, iPhone 13, iOS 27.2.1 |
| B | | 2 | 4.17 ms | 4.37 ms | 10.06 ms | 3,628 (60.5) | Release, iPhone 13, iOS 27.2.1 |
| C | London, 10x | 1 | 4.35 ms | 4.81 ms | 9.88 ms | 3,647 (60.8) | Release, iPhone 13, iOS 27.2.1 |
| C | | 2 | 4.40 ms | 4.86 ms | 9.00 ms | 3,638 (60.6) | Release, iPhone 13, iOS 27.2.1 |
| D | 65°N 10°E, 5.1x | 1 | 4.91 ms | 5.59 ms | 11.48 ms | 3,615 (60.2) | Release, iPhone 13, iOS 27.2.1 |
| D | | 2 | 4.90 ms | 5.18 ms | 7.85 ms | 3,619 (60.3) | Release, iPhone 13, iOS 27.2.1 |
| E | 60°N 10°E, 6x | 1 | 4.67 ms | 5.17 ms | 14.10 ms | 3,620 (60.3) | Release, iPhone 13, iOS 27.2.1 |
| E | | 2 | 4.68 ms | 5.15 ms | 12.15 ms | 3,613 (60.2) | Release, iPhone 13, iOS 27.2.1 |

- **D is 5.2 to 5.6 ms at p95:** its runs differ by 0.41 ms. The other views differ by 0.15 ms or less.
- **Single frames went over 8 ms** in every view, up to 14.10 ms. The gate is on p95, and none reached the 16.7 ms of a 60 Hz frame.
- **The frame counts are of draws, not of screen refreshes.** They are a little over 60 a second on a 60 Hz screen, so some draws were extra (or a run lasted slightly over 60 s); not looked into. They cannot show a dropped frame; Instruments does that.
- The reports are stamped when a run ends, 62 to 79 s apart, so the pauses between runs were short. Thermal state stayed nominal throughout.

### Coast choice and labels, per run

| View | Run | Coast choice median / p95 / max | Labels median / p95 / max | Measured on |
| --- | --- | --- | --- | --- |
| A | 1 | 0.84 / 1.00 / 2.30 ms | 1.08 / 1.32 / 2.95 ms | Release, iPhone 13, iOS 27.2.1 |
| A | 2 | 0.84 / 0.99 / 3.61 ms | 1.08 / 1.33 / 2.98 ms | Release, iPhone 13, iOS 27.2.1 |
| B | 1 | 0.81 / 0.90 / 2.17 ms | 0.79 / 0.83 / 1.47 ms | Release, iPhone 13, iOS 27.2.1 |
| B | 2 | 0.83 / 0.89 / 2.05 ms | 0.79 / 0.84 / 1.48 ms | Release, iPhone 13, iOS 27.2.1 |
| C | 1 | 1.29 / 1.33 / 4.77 ms | 0.81 / 1.05 / 1.95 ms | Release, iPhone 13, iOS 27.2.1 |
| C | 2 | 1.29 / 1.37 / 3.36 ms | 0.80 / 1.03 / 2.09 ms | Release, iPhone 13, iOS 27.2.1 |
| D | 1 | 1.02 / 1.42 / 3.64 ms | 0.31 / 0.37 / 0.85 ms | Release, iPhone 13, iOS 27.2.1 |
| D | 2 | 1.03 / 1.07 / 2.56 ms | 0.31 / 0.37 / 0.78 ms | Release, iPhone 13, iOS 27.2.1 |
| E | 1 | 0.72 / 0.74 / 3.59 ms | 0.35 / 0.42 / 2.30 ms | Release, iPhone 13, iOS 27.2.1 |
| E | 2 | 0.73 / 0.75 / 2.86 ms | 0.35 / 0.41 / 1.49 ms | Release, iPhone 13, iOS 27.2.1 |

### Points and labels drawn

| View | Coast points, still (Mac) | Coast points over a run (phone) | Labels drawn of places (phone) | Measured on |
| --- | --- | --- | --- | --- |
| A | 4,810 | 4,231 to 5,765 | 55 to 67 of 80 | Release, iPhone 13, iOS 27.2.1 |
| B | 7,015 | 6,730 to 7,082 | 40 of 40 | Release, iPhone 13, iOS 27.2.1 |
| C | 5,020 | 4,521 to 5,378 | 40 of 40 | Release, iPhone 13, iOS 27.2.1 |
| D | 13,873 | 13,206 to 13,988 | 40 of 40 | Release, iPhone 13, iOS 27.2.1 |
| E | 13,683 | 13,287 to 14,032 | 40 of 40 | Release, iPhone 13, iOS 27.2.1 |

- The ranges cover both runs. The "still" column was computed on a Mac for a 390×844 view; the phone reports hold no still counts.
- D and E are the densest views of the S0.6 point budget. The movement does not make them much easier: their lowest counts are within 5% of the still ones.
- The centres of A to C were chosen for this gate: A is where the app opens, B has the ring and arcs, and C has coast at 10x (40°N 40°W has none there).

### Hitches
Instruments Animation Hitches, with Time Profiler, Thread Activity and Hangs on in all three recordings (**Release, iPhone 13, iOS 27.2.1**). These recordings replace the earlier report of one 30 s run on view E with no hitches.

| Recording | What was done | Length | Hitches | Hitch time | Per second | Hang marks | Measured on |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Run 1 | Everything from launch: setup and touch | 55.8 s | 9 | 383.5 ms | 6.9 ms | near 8.7, 18.4 and 50 s | Release, iPhone 13, iOS 27.2.1 |
| Recording 1 | Drag and flick only, view E | 33 s | 2 | 33.4 ms | 1.0 ms | none | Release, iPhone 13, iOS 27.2.1 |
| Recording 2 | Pinch only, view E | 35.8 s | 0 | 0 ms | 0 ms | one near 2.6 s, during launch | Release, iPhone 13, iOS 27.2.1 |

Run 1's hitches (Release, iPhone 13, iOS 27.2.1):

| At | Length | Instruments' cause |
| --- | --- | --- |
| 2.55 s | 33.33 ms | expensive render |
| 2.73 s | 16.67 ms | not noted |
| 8.72 s | 33.38 ms | app update |
| 9.21 s | 16.69 ms | app update |
| 18.38 s | 16.70 ms | app update |
| 18.45 s | 16.70 ms | app update |
| 26.74 s | 16.71 ms | expensive render |
| 40.61 s | 33.33 ms | app update |
| 49.97 s | 199.99 ms | none tagged |

Recording 1's two hitches were one frame each: 16.67 ms at 2.14 s, and 16.69 ms at 12.45 s ("expensive render, 4 offscreen passes").

**The rule** (Felipe, 28 Nov 2026): no stall over 100 ms during drag, flick, pinch or spin, and under 5 ms of hitching per second. The plan's wording was "no hitches [tune]". The rule is stricter than having no limit, but looser than the plan: it allows a single dropped frame, and in fact about one every 3.3 s.

**Met:**
- Recordings 1 and 2 (68.8 s of drag, flick and pinch): no stall over 100 ms, and under 5 ms of hitching per second.

**Not fully met:**
- **Under 5 ms per second:** run 1 as a whole had 6.9 ms. Without its 200 ms stall it would be 3.3 ms.
- **No stall over 100 ms:** run 1 had one of 200 ms. What was being done at that moment was not recorded.
- **Spin:** no recording was made of the spin alone (open item 2).

### What a frame is made of (view A, 1x)

| Switches | Draw median / p95 / max | Labels median | Coast choice median | Measured on |
| --- | --- | --- | --- | --- |
| Stress off, coast off | 0.26 / 0.29 / 2.59 ms | 0.00 ms | 0.00 ms | Release, iPhone 13, iOS 27.2.1 |
| Stress on, coast off | 4.02 / 4.43 / 5.06 ms | 3.00 ms | 0.00 ms | Release, iPhone 13, iOS 27.2.1 |
| Stress on, coast on (runs 1, 2) | 4.32, 4.34 / 4.75, 4.88 / 11.44, 10.44 ms | 1.08 ms | 0.84 ms | Release, iPhone 13, iOS 27.2.1 |

The two coast-off rows are one run each: stress off 3,701 draws (61.7 a second), stress on 3,676 (61.3).

- **The fixed cost per frame is 0.26 ms** (disc, ring, the one New York–London arc; HUD off).
- Turning stress on adds about 3.8 ms (20 arcs in place of one, and the labels; the ring is in both). This is not a fixed cost: it depends on what is in the scene.
- Adding the coast raises the median total by about 0.3 ms. **That is a net difference between runs, not the coast's own cost:** the coast choice alone takes 0.84 ms with the coast on, more than the whole difference, because the label time moved the other way (below).

### The label time is not understood
At 1x, with the same 80 places, the median label time was 3.00 ms with the coast off and 1.08 ms with it on (Release, iPhone 13, iOS 27.2.1). Less coast should not make labels dearer.

Across the views it also tends to fall as the coast gets heavier: 40 labels took a median of about 0.8 ms in B and C (5,000 to 7,000 points) and 0.31 to 0.35 ms in D and E (13,000 to 14,000 points). The views differ in other ways too, so this is a pattern, not a proof.

Possible causes, **neither tested**:
- With less work per frame, iOS may run the CPU at a lower clock, so the same work takes longer. The pattern above fits this.
- Canvas may put off some preparation until a later call, so the time lands on whichever section triggers it.

Do not take any of these figures as the cost of the labels. The total draw time, which the gate uses, includes all of it. Times of single sections, in this ADR or the HUD, are indications only.

## Culling grid: not needed now
The coast choice (detail, fade, culling and picking the points) took 0.74 to 1.42 ms at p95 across the five views, highest in D and C, with single frames up to 4.77 ms (Release, iPhone 13, iOS 27.2.1). It does not simply follow the points drawn: C has about 5,000 and E about 13,700. On a Mac it was 0.36 ms (Release; S0.6).

**No coarse grid.** The worst p95 of the whole draw is 5.59 ms, 2.4 ms under the limit. A grid would only save part of the culling, which is itself only part of the coast choice. Look again if the number of chunks grows (S3.1, when every airport becomes a coast keep point) or if a 120 Hz target is adopted.

## Coast point budget
The target stays **12,000 points [tune]**. D and E drew up to 14,032 within the draw-time limit (Release, iPhone 13, iOS 27.2.1), under the 16,000 ceiling. **Nothing above 14,032 points was measured, so the 16,000 ceiling is unmeasured.** The Systems Detail edit (16.6, 18) is to follow at cool-down.

## 60 Hz only
The iPhone 13 shows 60 frames a second, one every 16.7 ms. **Nothing was tested at 120 Hz.** The 8 ms limit is half of a 60 Hz frame. Whether to cap the game at 60 frames a second is an open question for the plan.

At 120 Hz a frame lasts 8.3 ms. If a phone drew these scenes in the same time (4.4 to 5.6 ms at p95; Release, iPhone 13, iOS 27.2.1), drawing would take about half to two thirds of the frame, leaving 2.7 ms in the worst view for everything else, the render server included. The slowest frames (up to 14.10 ms; same build, phone and iOS) would not fit at all. That is arithmetic, not a result: a 120 Hz phone has a different chip. An iPhone app may also need an Info.plist key to run above 60 Hz *(verify)*; the project does not set it.

## What the stress scene does and does not cover
- **Much heavier than the game in text:** 40 or 80 label places, against at most 12 names on screen (Systems Detail 16.2).
- **Heavier in coast than most play:** D and E are the worst views of the coast.
- **Lighter in routes:** 20 arcs, against about 60 routes in Software Design 8's wording of the Canvas fallback.
- **Not in it:** airport dots, the label layout, reach tones, route fanning (S1.6).

So this result does not cover the finished globe. **At S1.6, measure again with 60 arcs, airport dots and the label layout in the scene.**

## iOS version
G0 was measured on one iOS version only, 27.2.1: the Mac has no simulator runtime, and there is one phone.

**iOS 18 check, 28 Nov 2026:** the app was built and run (**Debug build, Xcode attached**) on an 11-inch iPad Pro (4th generation), iPadOS 18.7.8. It opened and drew the globe, drag and pinch worked, and the switches and labels showed normally. This was a "does it run" check only. **Nothing was timed**, because it was a Debug build and a different chip.

**The deployment target stays at 18.0**, with this check behind it. **iOS 18.0 itself and iPhones on iOS 18 remain untested.** This ADR makes no claim about performance on iOS 18.

## Consequences
- The renderer stays Canvas. No G0 fallback is applied: coastline feature size while moving stays unused.
- The `GlobeRenderer` protocol stays, so the choice can be revisited.
- The stress scene went in the M0 cool-down (29 Nov 2026). FrameStats and the Phone report code stay for S1.6.

## Open items
1. **A 200 ms stall** at 49.97 s of run 1, with a hang mark and no cause tagged (Release, iPhone 13, iOS 27.2.1). **Cause unknown.** It did not recur in 68 s of drag, flick and pinch. **Tripwire:** if a stall over 100 ms is seen again, it becomes a bug to fix at S0.4. S0.4 phone check, 29 Nov 2026: no stall over 100 ms seen (duration and build not recorded). Stays open as a tripwire for S1.6.
2. **No recording was made of the spin alone.** Run 1 probably included some spinning, but that is an inference, not a record.

## S1.6 re-measure (7 Dec 2026)
The finished-globe scene asked for above: 60 arcs, a dot for each of the 61 airports, 61 name candidates through the label layout (up to 12 drawn), coast and ring, G0's five views, 60 s each (Release, iPhone 13 iPhone14,5, iOS 27.2.1, 60 Hz; brightness 1.00, thermal nominal at start and end, Low Power Mode off; PR #65).

| View | Draw p95 (ms) | Max (ms) | Names p95 (ms) | Stalls over 100 ms |
| --- | --- | --- | --- | --- |
| A 1x | 4.95 | 9.24 | 0.27 | 0 |
| B 4x New York | 5.04 | 5.41 | 0.47 | 0 |
| C 10x London | 4.69 | 9.57 | 0.47 | 0 |
| D 5.1x 65N 10E | 4.70 | 7.08 | 0.15 | 0 |
| E 6x 60N 10E | 5.20 | 6.90 | 0.19 | 0 |

- **Canvas holds** with dots and names: p95 at most 5.20 ms against 8 ms. Names cost at most 0.47 ms at p95.
- View A turns at 40 pt/s, above the stillness threshold, so it times the moving path only; B to E cross the threshold and time the layout at rest too.
- A stress figure, not a play figure: the scene names every airport with a made-up mix of states.
- **Open item 1 (the 200 ms stall):** about 10 minutes of S1.6 runs saw no stall over 100 ms. Evidence, not proof; the tripwire stays.
- **Still owed:** the same run on the oldest iPhone on iOS 18 that can be borrowed (XS or XR class). Not yet done.

## S1.6c re-measure (24 Dec 2026)
The same scene and views, now with the halo under every name (Release, iPhone 13 iPhone14,5, iOS 27.2.1, 60 Hz; brightness 0.90 to 1.00, Low Power Mode off, **thermal serious at start and end**; PR #68).

| View | Draw p95 (ms) | Max (ms) | Names p95 (ms) | Stalls over 100 ms |
| --- | --- | --- | --- | --- |
| A 1x | 4.35 | 11.86 | 0.94 | 0 |
| B 4x New York | 4.09 | 7.56 | 1.15 | 0 |
| C 10x London | 5.15 | 8.73 | 1.32 | 0 |
| D 5.1x 65N 10E | 4.42 | 6.73 | 0.72 | 0 |
| E 6x 60N 10E | 4.13 | 5.46 | 0.73 | 0 |

- **Canvas holds**, on a hot phone. The thermal state differs from 7 Dec, so the two runs are not a clean comparison.
- Launch to first globe draw was 0.81 s, against a 2 s budget.
- **Not in it:** the light behind cities in reach, which the stress scene never draws.
