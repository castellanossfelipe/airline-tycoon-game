# Later

Loose ends and ideas, grouped by the slice or milestone they wait for. Sonnet may append here (CLAUDE.md); each cool-down goes through it (Development Plan 1.6). Moved verbatim from `NEXT.md` and Development Plan 7 on 1 Dec 2026.

## S1.5c Lines

- `RouteCard` (JBSim) is not shown anywhere in the app; the globe's card is `PlanCard`. Two card types for one card: pick one.

## S1.6a Reach is the map (the next save format)

- S0.4 deferred save backups (Software Design 7 keeps the last 3 versions): only `save.json` is kept.
- S1.3: the v1 save is replaced by v2 at the first write, with no copy kept (save backups were deferred at S0.4). Add backups before the next format change.
- S1.3: the v1 migration builds the current state directly and counts `planeCount` as the fleet's size. At version 3, make it a chain of steps.
- S1.6a: when an edit or pause command for routes exists (S2.8), add `editingOrPausingARouteNeverUnchartsACity`: `reached` and `charted` must not shrink (4.5 items 1 and 3). The never-shrinks golden covers the existing commands.
- S1.6a: `GreatCircle.sampleCount` rounds up at exact multiples of 25 km (`(d / 25).rounded(.up)`), so a leg of exactly 25 km, 50 km and so on depends on floating-point rounding. Decide whether the edge needs a rule.
- S1.6a: add a date input to `Charting` once dated runways exist (S3.1), so a runway that changes with the calendar charts at the right time.
- Charting speed: twins-only stress is at 40 ms [tune]; profile the band check on Linux if a real game gets near it.
- S1.6a: back up `save.json` whenever it exists, even if its version can't be read (`SaveBackups.plan` now needs a readable version).
- S1.6a: `FileSaveStore` sets `wroteSinceLaunch` even when the backup failed, so a failed first backup is not retried until the next launch.
- S1.6a: `FileSaveStore` has no tests until `AppTests` exists (S1.9).
- S1.6a: the DEBUG workshop line runs charting twice per redraw; fine until S1.6 removes it.

## Next save bump

- Freeze copies of `Route`, `Design` and `Plane` inside `Migrations`: `VersionOne` and `VersionTwo` decode with the current types and will break when those change.

## S1.6 Legible globe

- No 60 fps cap, decided 29 Nov 2026; S1.6 re-measures on the iPhone 13.
- S1.6: airports get dots, so review how Wake, Bermuda and the others read at wide zoom.
- S1.6: re-measure G0 with 60 arcs, airport dots and the label layout in the scene (G0 had 20 arcs, no dots, no layout; ADR 0002).
- The label draw time moved between sections at G0 and is not understood (ADR 0002).
- S0.4 pick weights are 1.5 (your cities) and 1.0 only; "in reach and just beyond" (1.5) and "far" (0.6) need range data.
- `FrameRecorder.runSummary` and the report parts of `Phone` are unused until S1.6.
- S1.6b: draw plane icons from simTime at display rate; S0.4 moves the dot once a second.
- S1.3c: the 60-minute band (4.4) and the planning states of 16.2 (reachable, just beyond, far) are not drawn; they need S1.4's rules.
- The 60°/s edge turn at high zoom, if it feels too fast on the phone [tune].
- S1.5: the card's trip time uses the wind (5.2); the plane's dot still moves at cruise speed, without it.
- S1.5: Philadelphia is behind Washington from New York at whole-globe zoom, so there it is reached by an "Also here" chip or a zoom.
- `PlanCard` rounds spare range to the nearest km, so +0.6 km reads as 1 km. Round spares down, like gaps up, so neither reads better than it is.
- Dashed pen and 'range ends' where the range runs out (S1.6).
- Move the camera so the route and its ring sit above the route card.
- A tap that re-aims the card gives no 'Also here' chips; add them if taps in crowded places miss.
- S1.6 built: dots, tones, names by rank, the stillness rule, the fade, the snap name's place, "Also here" chips on `GameCard`, planning sets (JBSim `Engine.planningReach`). Not built: route fanning (16.2 item 4), previews while designing and drawing (dim light for cities not yet charted, 4.5 item 7), regional towns (no data until S3.1: `isTown` is false for every airport), "yours by passengers this year" as the sort key (no figures yet: sortKey is 0, so ID order), the history marker name kind, the airport-selected row (other routes at 40%) and the browsing accents.
- S1.6: while planning, names go to the selected airport, the snap target, up to three just-beyond cities and your cities; gateways, crossroads and the rest only while browsing. The table says other charted cities are never named while planning; whether gateways and crossroads should join is for the phone.
- S1.6: the layout's camera speed is measured between two draws of the Canvas (`NameMemory.speed`), as points per second at the screen middle. After the camera stops, frames run for 0.4 s so the layout can rerun and names can fade in (`GlobeView.settleSeconds`).

## S1.9 App tests

- S0.4 shell wiring (what may be written, one store for all windows, a stopping touch is no tap) has no automated test: there is no app test target.
- S1.5: drawing, the start ring, the finger chip, the pen and its caption, the ink and the route card's layout have no automated test (no app test target).

## M1 cool-down: tidy-ups and doc gaps

- S1.6: route fanning (Systems Detail 16.2 item 4) is not built and not in S1.6c. Before it is: a route through a middle stop has two legs there, and fanning them apart would break the line at the stop. Decide whether a route counts once at each of its stops, with both legs sharing one offset.
- S1.2: the ring's bisection starts at [0, R x (V + strongest grid wind) / V]; Systems Detail 4.4 does not say. A 2 km scan (60 airports, R 1,500, V 270) found 3 bearings with more than one answer, up to about 4 km apart, and the start picks which.
- S1.2: "a headwind of V or more gives 0" holds for a uniform headwind; on a varying wind the bisection could find a reach further out. The built wind peaks at 79 km/h, so no real design gets there.
- S1.2: `WindGrid.wind(at:)` traps on a huge finite coordinate (1e300), as `LandMask` and `OceanMap` do. Only a corrupt coordinate can reach it; fix all three together.
- S1.2: Software Design 3 and 6 do not yet list `extract_wind_source.py`, `reference_wind.py` or the committed `data/wind_ncep_600hpa.csv`.
- S1.3: `PlanesFile` checks signs only; an absurd value (1e300 seats) would trap in `DesignRules.stats`. Only a typo in our own data could do it.
- S1.3: the price rounding test would also pass rounding up; no real design has a fraction of a dollar.
- S1.3: prices in JBWorld and JBRules are bare `Double` dollars, because `Money` lives in JBSim.
- Docs: Software Design 3 and 6 do not list `data/planes_era3.json`, `tools/build_planes.py` or `planes_era3.json` (6 puts types in `era3.json`).
- S1.3c: in the workshop a double-tap on an airport moves the camera on the first tap, so the second picks whatever is then under the finger (16.1 item 7).
- S1.3c: `RouteID` still sorts as text (route-10 before route-2); only the drawing order uses it.
- `BuyPlaneTests.swift:33` has a `try` with nothing to throw (a compiler warning).
- S1.4: a band stretch's minutes = (farthest sample's distance to its nearest field − band) ÷ cruise × 60, one figure for the leg; Systems Detail 4.3 does not define it. The route card words it that way (S1.5).
- Remove `RouteTap` and its tests: the app no longer calls it (S1.5).
- S1.5: the app shows `PlanCard`; `RouteCard`, `RouteDrawing.move` and the 22 pt initialiser are now used only by tests. Remove them with `RouteTap` (ask first, by test name).
- S1.5: the band fix names a four-engine plane without checking that one can fly the route (runway, range).

## M2

- A route cannot be removed or edited yet. Opening the same pair again is refused (`routeExists`, S1.5).
- A second plane on the same route (S2.4).
- GameStore's write rules have no test; consider moving them into a core GameSession when S2.4 and S2.7 grow the save logic.
- S1.3: fuel cost is read from engines only. A wing or tank fuel cost (Design works) would be ignored.
- S1.3c: a new game has $100,000 and the cheapest plane is $120,000 (placeholders).

## M3

- Tarawa: Hawkins Field on Betio is 9 km from the nearest 10m coast, so the 5 km check will fail at S3.1. Decide then.
- Culling checks all 7,658 coast chunks every frame. G0 needs no grid (ADR 0002); look again at S3.1.
- S0.3 v0 airports carry id, city, name, tags only; populations, traits, dated runways and names, successor, hot flag and runway ends arrive in the full data build. Paris, Rome, Oslo and London use the 1946 field.
- ENFB is also the OurAirports code of an oil platform (Statfjord B); the S3.1 regional-town filter must exclude it so ids never collide.
- S0.3 deferred issue #4's 'dated runway entries in date order' test to S3.1, when dated runways arrive.
- allow_type exists for BGBW only; if S3.1 finds more mistyped real fields, use the same column.
- S0.4 has no away cap (Systems Detail 11.3): the whole gap is earned. Clock set back and forward again earns the same hours again. Accepted for a single-player offline game (decided 29 Nov 2026); revisit only if a global board scores cash (heritage challenges).
- M3: cabin comfort and cargo effects (3.2) are not in the data yet; only multipliers and keys.
- S1.3c: the cabin rule "sleeper only on pressurized types" is in the `Workshop` view-model; `Engine.apply` does not enforce it. Move it to `DesignRules` when M3 opens cabins.
- S1.4: every airport has `base_runway_m` 2000 and `hot` false (placeholders); S3.1 brings dated runways and the hot flag.
- S1.4: the band counts every airport as an open landplane field; dates, flying-boat years and closures arrive at S3.1.
- S1.4: the band is a plain scan, about 2 ms for a 10,000 km leg over 60 airports (release, on the Mac).
- S1.5: Sydney (`YSSY`, Mascot) came early for the far-side route; check its name and tags against the Airports doc. The airports are 61, no longer only the North Atlantic list.
- S1.6a: chart at calendar breakpoints in `advance`, and make `advance` return events (4.5 item 6: a type or part arrives, a dated runway changes). There is no calendar until M3, so `advance` charts nothing; the 10-hour vs ten 1-hour test is the guard.
- S1.6a: charter destinations and city options. Item 1's charter rule (a flown charter destination is reached) and item 6's option rule (a city option that changes range or runway charts) wait for them; neither is built.
- S1.6c (S3.1 timetable pass): OurAirports "closed" fields are excluded from the diversion layer, but many (wartime and early postwar fields) were open in 1946–57. The pass should consider adding dated closed fields, not only removing modern ones.
- S1.6c: `tools/tests` takes about 3 minutes, mostly `test_coastlines.py` (44 s and 19 s tests); not touched by S1.6c. Worth a look when the data job time matters.

## S4.6 Planning without the drag

- A VoiceOver way to plan a route (a list of airports by distance); the drag is not reachable with VoiceOver.

## M6 art and polish

- Lakes are not drawn and read as land: the coastline and land-mask sources have none. Great Lakes: consider ne_10m_lakes in the art pass (M6). Cosmetic only.
- S1.3c: the workshop is built from the issue's grey-box summary; Design Language 7.6 and 5.1 are not in the repo. No planform, only a side view.
- S1.3c: in iPhone landscape or large Dynamic Type the fixed 62% card leaves little room for the slots. Lock orientation or let the whole card scroll (S6.3).

## Watch (no slice yet)

- G0 open item 1: a 200 ms stall at 49.97 s of Instruments run 1, cause unknown, not seen again in 68 s of drag, flick and pinch. Tripwire: a stall over 100 ms seen again is a bug to fix at S0.4 (ADR 0002).
- G0 open item 2: no recording of the spin alone; that run 1 included some is an inference (ADR 0002).
- build_coastlines.py settles near-tie corners by float noise. On Linux chunk 406 differs from the Mac (one corner of a 1.6 km island, 0.01 deg). A fixed tie rule would also change chunks 129, 943, 3262, 4096 and 5241 on the Mac, so it was not applied (decided 29 Nov 2026). CI skips test_a_rebuild_gives_the_committed_chunks for this reason. Revisit only if coastlines are ever rebuilt off the Mac.
- Privacy manifest declares no APIs. Re-check it when UserDefaults (settings), file timestamps or disk-space calls arrive.
- NOAA says NCEP/NCAR Reanalysis 1 updates end in 2026; the committed CSV is all the build needs.

## Ideas (from Development Plan 7)

**Later (from the 28 Nov 2026 globe and airport work):** a bearing dial that sets names on the range ring at their bearing, as a one-hour experiment for crowded European hubs; pinching past zoom 10 as a second way into the selected airport; a chalked departures board on the airport card that becomes a split-flap board in 1956 *(verify the date of the first Solari boards)*; OpenStreetMap terminal and apron shapes for the seven starts' airports; a one-thumb zoom out, if zooming out with two fingers (pinch or two-finger tap) feels missing in play (the one-finger slide zoom failed the S0.5 phone test, 28 Nov 2026). **From S0.6 (28 Nov 2026):** at S1.6, when every airport has a dot, look at how Wake, Bermuda and the others read at wide zoom, and whether an island's outline still helps; at S3.1, decide how Tarawa's Hawkins Field on Betio (9 km from the nearest 10m coast) meets the 5 km airport check, without adding an exception; if G0 needs it, a coarse grid so culling doesn't check all 7,658 chunks each frame; measure the fixed cost per frame with no coast in view.

**Later (30 Nov 2026):** a launch screen. Static first: a storyboard image in the first-impressions look (printed globe, light on it), about an hour, built beside the app icon in S6.2. Animated only if measured cold start is over 1 s; it must never delay the player (Principle 4) and must stay quieter than the first-arrival dive. Decide the look in a cool-down after S4.5.

## S2.7 Export and import

- Import save keeps the current save as a backup; make it a permanent copy (a before-import name), not a rotating one.

## S2.8 Edit a route's stops

- Extend a line after lifting (a pause on the tip pins a stop, inside the edit-stops card). In S1.5c a tip grab only re-aims the last stop and never pins.
- S1.6c: once planes stand at airports, "planning" should mean a plane at the selected airport (Systems Detail 16.2 table), and the airport-selected view (its routes, the cities they reach, other routes at 40%) then shows for any airport without one. Today "a plane to plan with" is the oldest idle plane anywhere, so the view shows only when every plane is flying.

## G1 hallway test (after S1.5d)

- Hallway test: do new players find the handles (research/line-gestures.md).

## S1.6d Where next, with which plane

- S1.6d: the light's 0.3 s fade (Systems Detail 16.2 item 7) is not built: the ring, the lights and the names change in one frame. Add it with the renderer's other fades (S1.6e or S6.1).
- S1.6d: an unnamed plane is called by its type on the city card ("Dakota") until every plane has a name (S1.6e).
- S1.6d: a tap goes on from the line's last stop, and replaces it only if the last leg fails; the light is measured from the last good stop, the end of the legs that work from the start. They differ only for a line with a failing leg in the middle, which a drag can make.
- S1.6d: an Undo or a chip is not offered after a leg insert or a middle-stop move, as for chips in 16.3 item 5; Undo is, since it takes back any change. Chips are offered after a tap and after an edit of the line's end.
- S1.6d: the double-tap run is 0.5 s [tune], measured by the shell between taps; UIKit's own double-tap interval is not read.


### S1.6d review fixes (24 Dec 2026)
- Paris is not just beyond from Gander for the Skymaster (more than 25% short, 4.1), so the review's golden lists London and Dublin only. Decide whether the doc's example should change.
- The new-city preview is drawn as the ordinary just-beyond or in-reach light, not a separate dimmer tone; a distinct "dim light" look waits for S6.1.
- The double-tap rule has no app test (no `AppTests` yet): `GlobeMotion.wasDoubleTap` is checked on the phone only.
