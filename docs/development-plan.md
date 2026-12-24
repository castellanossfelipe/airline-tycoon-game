# Span – Development Plan (Era 3 test rollout)

Draft 8 · 28 Nov 2026 · Solo developer, working when there's time, coding with Claude Sonnet, designing with Claude Opus, on a free Apple Account until late M7 (section 8). **Replaces Draft 1** (the phase plan), keeping its ground rules and art approach. How the code is built is in the **Software Design** doc; exact behaviours are in the **Era 3 Systems Detail**. This repo copy is the master; its change history is in git (decided 28 Nov 2026).

**Scope of this rollout:** from an empty repo to an **external TestFlight of Era 3 on the whole globe** (gate G3). Weekly challenges with Game Center, the timelapse, the App Store page and launch come after this plan. Everything through M6, and M7's challenges and accessibility work, is built and tested with a free Apple Account; the paid membership is bought after S7.3, before S7.2, S7.4 and gate G3 (section 8).

**The plan is measured in hours, not weeks.** Every slice has an appetite in hours; whenever you have a free hour or two, you pick up the next task. About **320 hours** to gate G3 (M0–M7 add up to about 320).

---

## 1. The framework: shaped slices, test first

Built from four proven practices, cut down for one person:

| Practice | Where it comes from | What we use |
| --- | --- | --- |
| **Walking skeleton** | Alistair Cockburn: a tiny implementation of the whole system that performs a small end-to-end function | Milestone M0 ends with a thin end-to-end game on your phone, then everything grows from it |
| **Shape Up** | Basecamp (Ryan Singer): fixed time, variable scope; shape work before betting on it; a circuit breaker; cool-down between cycles | Every slice has an **appetite** in hours and a short **pitch**. Hit the appetite and you stop, never extend by default. A cool-down after each milestone. Basecamp itself says a tiny team can drop the six-week cycles and formal pitches, but should still cap its downside with a circuit breaker |
| **Canon TDD** | Kent Beck: write a test list, then red, green, refactor, one test at a time | Every task starts from its test list; no production code without a failing test |
| **Functional core, imperative shell** | Gary Bernhardt | The game rules are pure and tested without the app; the app is thin (Software Design) |

### 1.1 Three sizes of work

| Size | What it is | Length | Lives in |
| --- | --- | --- | --- |
| **Milestone** | A playable build that ends at a **gate** (a decision or playtest) or a cool-down | 20–40 h | This doc |
| **Slice** | A shaped bet: one vertical piece of the game, core and screen together where it makes sense | 3–12 h appetite | A GitHub issue with a pitch |
| **Task** | One sitting, one test list, ends green | ≤ 2 h | A checklist item in the slice's issue |

### 1.2 Shaping a slice (before building it)

Each slice issue has a pitch of about ten lines:

- **Problem:** what the player can't do yet.
- **Appetite:** hours. This is a budget, not an estimate.
- **Spec:** the Systems Detail sections it implements.
- **Test list:** the behaviours to prove, one line each. Golden tests named. Felipe's OK on the issue approves it for the whole slice (section 2).
- **No-gos:** what this slice won't do.
- **Done when:** what you'll see on your phone.
- **Builder:** Sonnet; Sonnet with an Opus review (Opus checks the test list and approach before code, and the result before merge); or Opus (section 2).

Shape with Opus in a design session when a slice is new territory; Sonnet builds from the shaped issue. Opus writes every pitch in this format, ready to paste as the issue.

### 1.3 The circuit breaker

When a slice hits its appetite and isn't done, stop and choose one:

1. **Ship it cut down:** finish the part that works, move the rest to a new slice in Later.
2. **Reshape it:** the problem was misunderstood; write a new pitch with a new appetite.
3. **Drop it:** it wasn't worth this much.

Never "just a few more hours". Extending is a decision you make at the board, not by default.

### 1.4 One thing at a time

A GitHub Projects board with four columns: **Later**, **Next** (shaped, ready), **Now** (one slice, never two), **Done**. Bugs found mid-slice go to Later unless they block the current test list.

### 1.5 The session ritual (any free hour)

**Start (5 minutes)**
1. Read `NEXT.md` (one line from last time), then list the unmerged branches (`git branch -r --no-merged origin/main`): a slice in progress keeps its own `NEXT.md` on its branch.
2. Open the current task; read its test list.
3. Run the tests. They should be green, or show exactly the one failing test `NEXT.md` names.

**Work (up to 2 hours)**
4. One test from the list → red → green → refactor. Commit at every green.
5. New behaviours you discover go onto the test list, not into the code.

**End (10 minutes)**
6. Tests green, or one failing test that is the next step.
7. Commit and push.
8. Write one line in `NEXT.md`: where you stopped and the next test to write. Stop with the next step obvious.
9. If the slice is done: run the on-device checklist (section 4) and move the card to Done.

### 1.6 Cool-down after each milestone (1–2 sessions)

No new features. Fix the bugs in Later that matter; refactor what hurt; go through `docs/later.md`; update the docs from what you learned (a behaviour that differs from the Systems Detail is either a bug or a doc change, decided on purpose); write ADRs; regenerate fixtures; reshape the next milestone's slices. There is no snapshot step: the repo's `docs/` is the master copy of every doc (1.10).

### 1.7 Every ~5 sessions: a 15-minute review

Look at the board. Hours spent against appetites. Is the next slice still the right one? Has anything in the design changed that needs a GDD edit?

### 1.8 Git

- `main` always builds and passes its tests. One short branch per task, merged the same day.
- Commit messages start with the slice: `S2.2: transfers respect the 35% detour limit`.
- Tag `pt-<n>` for every build installed for anyone but you (playtests); CI builds it and the playtest journal records it. TestFlight uploads arrive with the membership (section 8).

### 1.9 Definition of done (a slice)

- [ ] Every item on the test list is a passing test; golden tests where the Systems Detail lists them.
- [ ] `scripts/check.sh` passes (core tests, app build and tests) and CI is green; no compiler warnings.
- [ ] For a slice that changes the screen: its check card passed on your iPhone (4.1).
- [ ] The PR's "Decided without you" list is read, and anything you'd change is fixed or in Later.
- [ ] If the behaviour differs from the Systems Detail, the doc is updated or a bug is filed.
- [ ] `NEXT.md` points to the next slice.

### 1.10 Where the docs live

Decided 1 Dec 2026; replaces the split of 28 Nov, when the project kept six docs.

- **The repo is master for every doc**, under `docs/`; `docs/README.md` says which decides what. The project keeps only "Span – Start here".
- **Opus edits the docs** in a Claude Code session with the repo attached: small find-and-replace edits, never a whole-file rewrite. Settled changes go straight to `main` as `docs: <what changed>`. Anything to review goes as a pull request from `docs/<topic>`; the PR description is the proposal and merging is the OK.
- **No changelog in the header.** Git history is the change log. Decisions keep their "Decided <date>" notes in the text.
- **Sonnet doesn't edit design docs** unless you ask, except appending to `docs/later.md`.

---

## 2. Working with Sonnet and Opus

**Sonnet builds** (Claude Code, in the repo, guided by `CLAUDE.md`). Anthropic's own recommended workflow for changes that tests can verify is: write tests from expected inputs and outputs, run them and confirm they fail, commit the tests, then write code until they pass, then commit the code.

**One run per slice** (decided 24 Dec 2026; replaces a stop at every task's test list):
1. **You OK the issue.** Its test list is your main review: wrong tests mean wrong code. That OK covers every task in the slice.
2. **Sonnet builds the whole slice** on one branch with an open PR, task by task: failing tests, commit, code until green, commit, refactor, push. It can add tests; the PR lists them.
3. **Small gaps don't stop it.** Where the docs are silent it takes the smallest choice that fits the principles, marks new numbers [tune], and lists the choice in the PR under "Decided without you".
4. **It looks before you do.** From S1.9 on, it checks its own snapshots before asking for a phone check.
5. **You get one check card** at the end (4.1), then merge.

**Sonnet still stops and asks when:** an existing test, fixture or golden number would have to change; the task and a doc disagree; the save format would change and the issue doesn't say so; it needs a dependency or a paid Apple feature; a principle would break; a performance budget is missed; or the slice reaches its breaker (1.3).

For a slice marked "Sonnet with an Opus review", Opus reviews the issue before you OK it, and the PR before your phone check. While Sonnet builds one slice, Opus can shape the next; the board still holds one slice in Now (1.4).

**Rules for Sonnet** (also in `CLAUDE.md`): never edit a test or fixture to make code pass without asking; nothing in JBCore imports SwiftUI or UIKit, reads the clock, uses `random()` or touches files; no new dependencies; one slice per run, with its state in the PR and `NEXT.md` so a fresh conversation can pick it up.

**Opus designs** (in a Claude Code session with the repo attached, 1.10): shaping new slices, design questions, reviewing a slice's approach before a big build, reading bot reports and tuning, and every doc change. Opus proposes each doc edit and applies it after your OK, as a pull request when you'd want to read it first (1.10).

**Which model builds** (decided 1 Dec 2026). Sonnet builds by default. Opus builds where a wrong first version is subtle, hard to see in tests, or sets the pattern later work stands on:

| Builder | Slices | Why |
| --- | --- | --- |
| **Opus** | S2.0 balance model; S2.4 integrator and time away; S7.2 iCloud saves; S5.5 bots and tuning | Rebuilding a lost model; exact integration; save safety (Principle 7); tuning judgment |
| **Opus** (first version) | The plane portrait renderer (redo S1.5's grey portrait before S5.6); the motion grammar and the first build of each signature animation (the dive in S4.5, charting, the crossing); S6.1 and the first look of S6.2a | Parametric drawing and timing set the pattern every later piece follows |
| **Sonnet with an Opus review** | S2.2 filling seats; S1.6 label layout; S1.6a charting; S4.5's projection handoff; S2.8; S1.5d line handles | Hard, but well specified and test-checked |
| **Sonnet** | Everything else, including tuning passes once a look exists and applying the style bible (S6.3) | |

Opus never builds visual work blind: it looks at the S1.9 snapshots and your phone screenshots. Art waits for its place in the plan (test the fun before the beauty).

---

## 3. The roadmap

Hours are appetites. Each milestone lists its slices, what gets tested, and how it ends.

### M0 — Foundations and the walking skeleton (~31 h)

| Slice | Appetite | What | Key tests |
| --- | --- | --- | --- |
| S0.1 Repo and tooling | 3 h | `Packages/JBCore` with its six targets and test targets, linked to the app; `CLAUDE.md`, `NEXT.md`, `docs/` copies, `docs/adr/0001` and `0007`; `scripts/check.sh`; GitHub Actions on every push and pull request: core tests on Linux, app build on macOS | One trivial test per target; core tests green on Linux; app job green |
| S0.2 Globe spike | 6 h (breaker 8 h) | Natural Earth 110m coastlines → `coastlines.json`; SwiftUI Canvas orthographic globe; drag to rotate, pinch to zoom; one great-circle arc; one range ring; switch between two color themes | Projection math unit tests in JBGeo (Linux CI); the G0 stress scene measured on your iPhone |
| S0.5 Globe feel (built between S0.2b and S0.2c) | 5 h (breaker 6 h) | The place you touch stays under your finger, north up; coast like a scroll view; pinch about the fingers; double-tap and two-finger-tap zoom; Reduce Motion (Systems Detail 16.1). Reshaped out of S0.2 after the S0.2b phone test felt clunky (decided 27 Nov 2026). The one-finger slide zoom (double-tap, hold, slide) was built and cut after the phone test: hard to find and use (decided 28 Nov 2026) | Golden: the grabbed place stays within 0.5 pt of the finger; no jumps near the poles; a vertical drag with room on screen always reaches the pole; coast matches the scroll-view curve; screen point ↔ place round trip |
| S0.6 Coastline detail (built after S0.5, before S0.2c) | 6 h (breaker 8 h) | Natural Earth 10m coastline + minor islands → `coastlines.json` (< 2 MB) with continuous detail by zoom (weighted Visvalingam; each point stores the zoom it appears at; islands appear when about 3 pt across and fade in; all drawn from zoom 6), with `data/coast_keep.csv`; unit vectors computed once at load; chunk culling and detail choice in JBGeo; the projection's axes once per frame; a frame-stats overlay; gesture zoom to 10 (Systems Detail 16.1, 16.6, 2.2). Added 28 Nov 2026: 110m drops the islands with airports (Bermuda, Nassau, Guam, Wake), and G0 should measure the real coastline. Reshaped the same night after the phone test: the three fixed levels popped at zoom 3 and 6 and Douglas-Peucker left hairline spikes, so detail became continuous, and island outlines now appear by size. **Done 28 Nov 2026.** The zoom limit of 10 and its tests were already done in S0.5 | pytest: points drawn only grow with zoom; no island drawn under 6 points; every island drawn by zoom 6; keep-place islands keep every source point and have coast within 5 km; no island of 6 km or more under 70% of its length; Long Island separate from Connecticut; no spikes; worst view ≤ 16,000 over a grid of views and zooms; file < 2 MB; deterministic. JBGeo: pointsOnlyAppearAsZoomGrows; islandAppearsOnlyWhenBigEnough; islandFadeRampsWithZoom; chunkWithNothingToDrawIsSkipped; far-side and off-screen chunks culled; cullingNeverDropsAVisiblePiece; cullingUsesStraightLineRadiusNotArcLength; cullingMatchesThePythonRuleOnTheRealCoast |
| S0.3 Data v0 | 4 h | `build_world.py` for 60 North Atlantic airports; `build_landmask.py` (10m land + minor islands, 0.25°, cell centres; Systems Detail 2.2); JBWorld decodes them | pytest data checks; decode test; New York–Bermuda over 95% water; Gander–Shannon all water more than 100 km from either airport (decided 29 Nov 2026; the end cells read land, Systems Detail 2.2) |
| S0.4 Walking skeleton | 6 h | Tap two airports → `createRoute` → a dot flies the great circle → cash ticks by a placeholder profit through `Engine.advance` → save and reload. **Done 29 Nov 2026.** `advance` is `advance(state, by:)` until S2.4 adds `world`, `mode` and events. Routes open on the second tap with no preview; S1.5 replaces that | `apply(createRoute)`; `advance` raises cash; save round trip; split-advance invariant; `pick` returns the nearest weighted airport (Systems Detail 16.3) |

**Gate G0 (decision):** does the Canvas globe hold 60 fps (≤ 8 ms per frame) on your test iPhone (iPhone 13) with coastlines, 20 arcs and a ring? Measured in a Release build on the phone with a stress scene (the S0.6 coastlines, 20 arcs, ring, 40 labels, auto-spin, at 1x, 4x and 10x zoom, plus the densest views: 65°N 10°E at zoom 5.1 and 60°N 10°E at zoom 6) plus a 30 s Instruments Animation Hitches run, during which you also drag, flick and pinch (S0.5). Pass: p95 draw time ≤ 8 ms and no hitches [tune]. iPhone model, refresh rate and iOS version go in ADR 0002. (Decided 27 Nov 2026; labels added 28 Nov 2026, because text is the Canvas renderer's likeliest weak spot; 10x zoom and the densest view added 28 Nov 2026 with S0.6.) Yes → ADR 0002 accepts Canvas. If only the densest view misses, first raise the coastline feature size while moving (Systems Detail 16.6). Also record the fixed cost per frame with no coast in view (the disc, ring, arc, overlay), and whether the 0.36 ms culling pass over every chunk needs a coarse grid. No → up to 4 h trying Metal, then decide. Also confirm the minimum iOS version. **Result (28 Nov 2026):** accepted by the owner, not every part of the rule met; Canvas stays (ADR 0002). Open: an unexplained 200 ms stall (a bug if it recurs), no recording of the spin alone. Minimum iOS: 18.0 kept as the target; the app opens and runs on iPadOS 18.7.8 (not timed). S1.6 re-measures with 60 arcs, airport dots and label layout.

### M1 — The range puzzle, grey box, North Atlantic (~57 h)

| Slice | Appetite | What | Key tests |
| --- | --- | --- | --- |
| S1.1 Geography | 5 h | Great circles, 25-km sampling, over-water km, ocean map (Systems Detail 2.1–2.2). **Done 30 Nov 2026.** | Known distances; Gander–Shannon is all water more than 100 km from either airport; New York–Montreal is land but for one sample on the Hudson (25 km); Delhi–Nagpur is all land |
| S1.2 Wind | 6 h | `build_wind.py` (NOAA long-term mean, ~600 hPa, 5°); tailwind per leg both ways; wind-shaped ring (2.4, 4.4); the NOAA source is committed as `data/wind_ncep_600hpa.csv`, so the build needs no network. **Done 30 Nov 2026.** | Westbound North Atlantic has a headwind; ring is longer east than west at Gander |
| S1.3 Planes and designs | 7 h | S1.3a core: `data/planes_era3.json` (all six types and every part), design stats, `saveDesign`, `buyPlane`, plane snapshots, save schemaVersion 2 with a migration from S0.4's save. S1.3c workshop v0: the wind-shaped ring drawn on the globe, live numbers. Until the calendar exists, a placeholder year of 1950 opens every wing, engine and tank option; cabin options wait for M3 (3) | Every part multiplier; design save and buy |
| S1.4 Rules | 7 h | Runway factor, 60-minute band, route validation both ways (4.1–4.3) | Golden: Bermuda inside Dakota range but outside the band; Wake–Tokyo −1% / +11% once global data lands (M3) |
| S1.5 Planning on the globe | 8 h | Drag from the selected airport to draw a route (other drags turn the globe; near the edge the globe turns toward the finger; Systems Detail 16.1 item 9); ring, gap in km, worst margin, band drawn red where broken; route card; `Engine.preview` (Software Design 4), so the card shows the consequence before the commitment, replacing S0.4's tap-two-airports stopgap; the route draws as a light pen and turns to ink when opened; a grey plane portrait on the route card (Design Language 7.7) | UI flow test: draw a route, including one to a city on the far side of the globe |
| S1.5b Re-aim | 3 h | Tap another airport or drag the line's end to try another destination without redrawing; the card says so (#48). **Done 1 Dec 2026** | Steering and lifting a line taken up by its end; the start is never grabbed as the tip |
| S1.5c Lines | 5 h | Drawing on through a snapped stop adds it (up to `maxStops`); dragging back off the last stop removes it; no city twice; the card checks every leg both ways; `createRoute` with 3+ stops. Added 1 Dec 2026 (needed by G1 and Systems Detail 4.5 item 7). Built with a 0.35 s pause that pins a stop (#50); the pause is replaced by S1.5d | Golden: New York–Gander–Shannon drawn in one drag; a stop the plane can't reach breaks only its leg; the fourth stop is refused at `maxStops` 3 |
| S1.5d Line handles | 5 h (breaker 6 h) | Hovering never commits; a drag from the airport draws one leg. The drawn line gets handles: the tip moves the last stop (S1.5b), an end bar adds a stop after it, a leg dragged onto a city puts it between, a stop dropped on its neighbour comes out (Systems Detail 16.3 item 5). The 0.35 s pause moves behind a debug launch argument. **Built 1 Dec 2026 (#54).** On the phone the pause was dropped (Felipe, 1 Dec 2026): a cleanup PR deletes it and keeps one stop list; the hallway test now checks only whether new players find the handles (research/line-gestures.md). Phone fixes: stops cleared when the card goes, the chip worded from the legs at the finger, the end bar drawn attached. Removes the S2.8 "extend after lifting" item. Added 1 Dec 2026 | Lifting is the only commit; resting on a city pins nothing; the end bar adds after the tip and isn't drawn at `maxStops`; a leg dropped on a city inserts it between its stops; a stop dropped on its neighbour is removed, and on a two-stop line that cancels; lifting anywhere else springs back; target order stop, end bar, leg. Golden: New York–Gander–Shannon built as draw then end bar, and as New York–Shannon then a leg onto Gander, gives the same route. Hallway test (3–5 people) before G1 |
| S1.6a Reach is the map | 5 h | `reached` and `charted` on `GameState` (they move into `AirlineRecord` when it exists); the pure `Charting` function in JBRules; `charted` events; `Preview.wouldChart`; save schemaVersion bump; the last 3 saves kept as backups (Software Design 7); migrations as a chain of steps v(n) → v(n+1), so the v1 save goes v1 → v2 → v3; golden v1 and v2 saves (Systems Detail 4.5). Added 30 Nov 2026 (GDD, Reach is the map). **Built 2–3 Dec 2026 (#58; PRs #60–#62), about 8 h against 5 h:** the band check's speed took the extra time, and the Opus review changed the migration to a pure step and the backups to a permanent `save.before-v<old>` copy. Phone checks passed on the iPhone 13 | Golden: the New York start with a stock Dakota; a stock Skymaster design charts Gander; charting never shrinks; watched equals away; recompute ≤ 20 ms (Systems Detail 17) |
| S1.6 Legible globe | 7 h (breaker 9 h) | Reach tones over the charted map: uncharted airports not drawn, just-beyond cities as open rings, previews while designing and drawing, the charting draw (Systems Detail 4.5, 16.2, 16.7 item 9); dots by room; names by rank with the stillness rule; "Also here" chips; the snap name above the thumb while drawing (Systems Detail 16.2–16.3). First task: a new stress scene (60 arcs, airport dots, label layout) re-measures G0 on the iPhone 13, and once on the oldest iPhone that runs iOS 18 you can borrow (XS or XR class), recorded in ADR 0002; the S0.2 scene went in the M0 cool-down. Colours as theme roles (ink roles, reach tones, light), not fixed values (Design Language 4.2). Split 3 Dec 2026: card swipe, camera flights, return framing and plane icons moved to S1.6b, because the row held about 11 h. **Built 7 Dec 2026 (#65).** Phone check 14 Dec 2026: names hard to read over coastlines, "band" meaningless beside inland cities, reach colours read backwards, the map grew silently from a saved design. Three parts of this row were not built (previews while designing, the charting draw, the airport-selected row of 16.2); they move to S1.6c with the fixes | Golden: the same view gives the same layout; no name is added while the camera moves; label layout ≤ 1 ms for 250 candidates; the Europe tap test on the phone (≥ 80% right first at zoom 1, ≥ 95% at zoom 2, every miss fixed in 1 tap [tune]) |
| S1.6c Finish the legible globe | 9 h (breaker 11 h) | What S1.6 left and what its phone check found (decided 14 Dec 2026). **Diversion fields:** the never-drawn layer of 4.3 (OurAirports large and medium airports in the built region, pulled forward from S3.1), with a spatial index so the band check keeps 4.5 item 9's budget. **One phrase for the band** on every card and the pen ("1 h 4 min from an airport"); on the map a broken ring, never a word (4.3, 16.2). **Names:** km gaps first, band last; just-beyond names carry a number only while planning; a halo under every name (16.2 item 2). **What S1.6 left:** the workshop's preview of what a design would chart (4.5 item 7), the charting draw (16.7 item 9, haptic and fade; sound waits for S6.4), the airport-selected row (16.2 table). **The look says the meaning:** Design Language 4.2's starting palette replaces the grey box; reach as light while planning (16.2 item 6). **Buying is one action:** Buy saves the design in the same command; types open on their stock design (3.3) | Golden: New York–Toronto, New York–Chicago and Vienna–Zurich pass the band for a stock Dakota; New York–Bermuda, Gander–Shannon and Keflavik–Prestwick still break; recompute ≤ 20 ms with the layer; a bought plane's design is saved once and never twice; no player-facing string says "band" or "from land". **Done 24 Dec 2026 (#68)** |
| S1.6d Where next, with which plane | 7 h (breaker 9 h) | From the S1.6c phone check. **The light follows the line** and counts both ways (Systems Detail 16.2 item 7); **lines built by tapping**, with Undo and "Did you mean" chips, the drags kept (16.3 item 6); **the planning plane always shown** and switched by a tap (16.3 item 7). Sonnet with an Opus review. Added 24 Dec 2026 | Golden: New York–Halifax–Gander for a stock Dakota in three taps, and Gander is lit from Halifax; New York–Gander reads "+511 km", not "+18 km"; a failing last stop is replaced by the next tap; tapping the last stop takes it out |
| S1.6e Every plane is its own | 4 h (breaker 5 h) | No saved designs: Save goes, only buying charts, a new plane can start from one you own, and every plane has a name (Systems Detail 3.3, 4.5 item 2). Save schemaVersion bump. Also: a change that touches only docs skips the app build on CI. Sonnet. Added 24 Dec 2026 | A design alone charts nothing; a v3 save opens with every charted city and plane kept; default names never clash; starting from a plane copies its four parts |
| S1.9 App tests (built after S1.6e, before S1.6b) | 3 h | `AppTests` and `AppUITests` targets; CI runs them; the "draw a route" flow (owed by S1.5); a snapshot harness that renders chosen views (the route card, the workshop, the plane portrait) to PNG on the simulator, so the builder can look at what it drew. From now on each UI flow lands in the slice that builds its screen. A hidden Checks menu in debug builds opens each phone check (4.1) in its own throwaway game, never touching the save. Added 1 Dec 2026; moved up from the cool-down, with the Checks menu and 1 h more, 24 Dec 2026 | The flow passes on CI; snapshots are written and stable across two runs; opening a check leaves the save byte for byte the same |
| S1.6b Getting around | 4 h | Card swipe between your cities (Systems Detail 16.4 item 1); camera flights with van Wijk & Nuij zoom (16.4 item 2); return framing (16.4 item 3); plane icons drawn from simTime at display rate (S0.4 moves them once a second). Split from S1.6, 3 Dec 2026 | A flight's view at fraction 0 and 1 equals its start and end; the same inputs give the same flight; return framing never goes below zoom 1 and fits all your cities with 24 pt padding |
| S1.7 Light spike (M1 cool-down) | 2 h | The sun from sim time and the calendar date, the night tint, 100 glowing points and 20 trails in the Canvas globe (Systems Detail 16.7); measured on the iPhone 13. Added 30 Nov 2026 (Design Language) | The sun's position golden (Systems Detail 17); p95 frame ≤ 8 ms on the phone |

**Ends with:** a cool-down. You can crack Shannon–Gander westbound by fitting extra tanks.

### M2 — Money, time away, and the first fun test (~57 h)

| Slice | Appetite | What | Key tests |
| --- | --- | --- | --- |
| S2.0 Balance model | 6 h | Rebuild `tools/balance/` (`net.py`, `tests.py`, `starts.py`) in Python from Systems Detail 6–7 and the Findings doc's rules; reproduce the Findings tables (Sydney, Cairo, first hour) within 5% before changing anything, then apply ×1.7 fares, 1.0→5.0 and the history-airline share; `export_fixtures.py`; ADR 0009. The original model was lost with the session that made it | pytest: the Findings tables reproduce; fixtures export and load in JBCore tests |
| S2.1 Demand and fares | 7 h | Pair demand, surface links, world multiplier, fares (6.1, 6.2, 6.8) | Golden values from the balance-model fixtures |
| S2.2 Filling seats | 10 h (breaker 14 h) | Nonstop, through and transfer allocation; 85% cap (6.6) | **Parity** with `net.py` on the Sydney and Cairo scenarios |
| S2.3 Costs and the cash floor | 4 h | Running costs, landing fees, pause worst route first, resume (7.1, 7.4) | Cash never below zero; New York–Philadelphia 1 vs 3 Dakotas |
| S2.4 The integrator and time away | 7 h | Breakpoints, exact integration, background mode (1.3) | One big advance = many small ones; 30 days away ≤ 200 ms |
| S2.5 Route card (pairs and lines) | 7 h [tune] (was 5 h) | Profit by color and icon; breakdown by pair and leg (7.2). **The card for a line** (added 1 Dec 2026, from the S1.5d phone check: a five-stop card was eight equal rows, each leg said twice, the weakest leg not shown, the title wrapping): a strip of stops like a metro map; one figure per leg, its worst direction's spare with an arrow for which way; the weakest or failing leg marked; tap a leg for both directions and times; profit per leg on the same strip; title the first and last city plus "{n} stops"; a six-stop card fits without scrolling. Opus mocks the strip before shaping; Sonnet with an Opus review | Snapshot of the numbers shown against the core's; a six-stop card's height in the snapshot harness |
| S2.6 Morning edition v0 | 4 h | Plain text from events: headline, three items, coming next (13) | Priority order |
| S2.8 Routes and planes | 8 h (breaker 10 h) | Edit a route's stops; add a plane to a route or move it; refit (3.3); pause and resume by hand (5.4); designate a hub (6.6 item 4); city flight capacity (5.3), shown before the commitment. Every action previewed on its card. Built before S2.7, so G1 testers can add a second plane. Added 1 Dec 2026 | Editing never removes a plane; a moved plane leaves its old route only when it lands; capacity refuses the extra plane and says so; refit cost and time off the route (3.3) |
| S2.7 Playtest kit | 6 h | One build: a hidden playtest menu sets `maxStops` (2 or 6) for a new game; save export and import through the share sheet; playtest journal (Software Design 7), with MetricKit crash and hang reports saved beside it and exported with it, and `jb-bots replay` | Both settings pass all tests; export → import round trip; a replayed journal reaches the same `GameState` |

**Gate G1 (playtest): is the range puzzle fun, and pairs or lines?**
- 5 or more people, 20 minutes each, grey boxes, no help beyond one sentence.
- Each plays both settings (`maxStops` 2 and 6, from the playtest menu), half starting with each (so order doesn't decide it). They play on your iPhone, in person; export the journal after each session.
- **Fun bar (from Draft 1):** at least 3 of 5 want to keep going and can describe a route they're proud of. If not, rework the puzzle before any art.
- **Engine rule:** ask "why can't the Dakota reach Bermuda?" At least 4 of 5 should answer it without help (GDD open question).
- **Pairs or lines:** which they preferred, whether they built a thin ocean leg that paid, time to their first profitable ocean route, and every moment of confusion. **Decision rule:** lines, unless testers were confused by them or preferred pairs by 2 or more votes. Record it in the GDD and ADR 0004. If pairs win, add mail contracts (Findings doc, section 6) to M3.

### M3 — The world and the era (~35 h)

| Slice | Appetite | What | Key tests |
| --- | --- | --- | --- |
| S3.1 Global data | 8 h | All 166 airports, regional towns, surface tables, dated runways and names, coverage checks; the ocean roads as data and rule 6 (roads unfold) as a JBCore golden; rerun the S1.6 tap test on the full data (Europe and the US Northeast); every curated airport becomes a coastline keep point (Systems Detail 16.6; Tarawa's Betio field needs a decision, because it is 9 km from the nearest 10m coast); each airport's setting (Köppen-Geiger 1 km map plus elevation, with overrides) and, for the biggest cities, a landmark with its from-year (Design Language 7.3a) | pytest rules 3–5; Kai Tak and Johannesburg goldens; every curated airport has a coastline within 5 km from zoom 6 |
| S3.2 Calendar | 7 h | Rate, dated items, away cap, "Coming next" (11) | Away cap holds; dated items wait; growth measured from the start network |
| S3.3 Starts | 7 h | Six types, surplus kit (Skymaster for Reykjavík), seven starts and the start picker | **First-hour golden: every start has 2+ routes at $100+/fh** |
| S3.4 History's airline | 8 h | Dated openings, share formula, pooling, ghost drawing (6.4, 8) | First-there 70/40; clamps; service terms |
| S3.5 Cabins and comfort | 5 h | Fourth slot; sleeper, tourist, freighter, combi; comfort (3.2, 6.5) | Comfort table; seat rounding |

### M4 — Cities and charters (~42 h)

| Slice | Appetite | What | Key tests |
| --- | --- | --- | --- |
| S4.1 City levels | 6 h | Thresholds, pending choices, the level-up card (9.1) | Pending choices never expire |
| S4.2 Identities | 12 h | Offers from traits; four identities × three tiers as modifiers (9.2–9.3) | One test per option (24) |
| S4.3 Charters | 8 h | Board, seeded arrivals, pioneer, special load, event; dispatch in three taps (10) | Same board whether watched or away; nothing expires |
| S4.4 Cargo and mail | 4 h | Light cargo model (6.7) | Free port and Combi effects |
| S4.5 Inside the airport | 7 h (breaker 9 h) | `runways.json`; the "Go to {city}" button; the airport view with runways, buildings, pending outlines and planes; the first-arrival dive, once per city; the 0.2 s fade on later visits and only-what-changed; the Airport arrivals setting; "Back to globe" to the exact view; dated moves; Reduce Motion and VoiceOver (Systems Detail 16.5); ADR 0010. Grey box; the setting and landmark in grey box (Systems Detail 16.5 item 7) | The first arrival plays once per city and is recorded in the save; later visits fade; "Every time" plays the dive on every visit; Reduce Motion always fades; projection handoff within 0.5 pt; the plan built from city state is deterministic; dive frame ≤ 8 ms |
| S4.6 Planning without the drag | 5 h | A list of airports by distance from the selected one, with reach and gap; choosing builds the same preview and route card as the taps (S1.6d already removes the need to drag); works with VoiceOver and Switch Control. Shaped by Opus first. Added 1 Dec 2026 | Every route the drag can make, the list can make; the card reads in order with VoiceOver |

### M5 — The story (~36 h)

| Slice | Appetite | What | Key tests |
| --- | --- | --- | --- |
| S5.1 Milestones engine | 10 h | Conditions for all 87, lifetime firsts, history comparison, next 3 per category (12) | One test per milestone category, plus every era goal |
| S5.2 Era goals and the end | 4 h | Liner curve, the era-end card (11.5, 11.6) | The card needs both conditions |
| S5.3 Morning edition, full | 5 h | Priorities, templates, prompt, sharing (13) | Template slots exist |
| S5.4 Hangar v1 | 5 h | Fleet, generated stamps, airline charter | Keepsake generation is deterministic |
| S5.5 Bots | 6 h | `JBSimBots` and the first tuning pass (Software Design 10) | Bot targets met |
| S5.6 Paint (liveries v1) | 6 h | The paint card: layers (base, cheatline, tail emblem, titles, nose name), the era's swatches plus natural metal, the house livery, price and time off route shown before Paint; portraits in livery in the hangar and on cards (Design Language 7.2; Milestones doc). Added 30 Nov 2026: no slice built liveries | Repaint cost per plane; the house livery is applied to new planes; a locked piece can't be applied |

**Rehearsal R2 (free, 1–2 weeks; replaces the former gate G2):** only after the bots hit their targets. The friends' two-week test needs their own phones, so it moves into G3's first wave (section 8). Here you play the build on your own iPhones as an ordinary player, with the playtest journal on, then replay the journals. Measure: check-ins with nothing worth deciding; crashes and save problems; pacing against the typical bot; anything on screen that contradicts the route card. It can't measure unprompted return, because you're the player. **Decision rule:** if more than 1 check-in in 10 had nothing worth deciding (the fast bot's target), or the calendar stalled, reshape in the cool-down before any art (M6). Then a cool-down.

### M6 — Look, sound and the first session (~33 h)

| Slice | Appetite | What |
| --- | --- | --- |
| S6.1 Style bible and theme | 6 h | The Era 3 style bible: the Design Language's Era 3 values made exact, the pictogram set, plane portrait templates for the six lookalikes; `WorldTheme`, `SignalStyle`, `InstrumentStyle` (Software Design) |
| S6.2a Globe art pass | 6 h | Coastlines, airports as symbols, route lines, the ring, the date stamp; night and lights (Systems Detail 16.7) |
| S6.2b Airports and planes art pass | 5 h | The field plans, the dive's frames, plane silhouettes, setting motifs and landmark silhouettes (Design Language 7.3a); the app icon as vector layers for Icon Composer (Design Language 7.13) |
| S6.3 Card and screen art pass | 6 h | Cards, workshop, hangar, morning edition, front pages |
| S6.4 Sound and haptics | 4 h | One sound and one haptic per event kind; the dive's rising ticks and settling chord |
| S6.5 First session | 6 h | The first session for all seven starts (Systems Detail 14), opening with the first-arrival dive into each start's airport |

### M7 — Challenges, saves and polish (~28 h)

| Slice | Appetite | What |
| --- | --- | --- |
| S7.1 Challenges | 12 h | Challenge mode ("Run a month") and the three Era 3 challenges (15) |
| S7.3 Accessibility and performance | 6 h | Accessibility audit (VoiceOver, Dynamic Type, Reduce Motion, Reduce Transparency); all performance budgets, on the iPhone 13 and the older phone; the app icon built in Icon Composer and checked in all six appearances (default, dark, clear and tinted, each light and dark) |
| **Pay point** | 2 h | Buy the membership (section 8): enrol a week ahead, run the ready-to-pay checklist, set the team, register the App Store bundle ID, first TestFlight upload from a `pt-<n>` tag |
| S7.2 iCloud saves | 5 h | iCloud Documents (needs the membership), conflict card, migration tests; the S2.7 export stays as the manual backup |
| S7.4 External beta prep | 3 h | The five UI flow tests; beta description and review notes; first external build to Beta App Review |

S7.1 and S7.3 come first because they need no membership; S7.2 and S7.4 follow the pay point.

**Gate G3 (TestFlight, a whole era: 4–5 weeks, in two waves; it absorbs the former G2):**
- **Wave A (from day 1):** 5–10 friends, as internal testers or a small external group. Submit the external build for Beta App Review when wave A starts, so wave B can begin on day 7.
- **Circuit breaker on day 7:** no crashes, no broken or lost saves and no blocker in their journals → widen. Otherwise pause, fix in a short cool-down, and widen with the fixed build (testers carry their game across with save export and import if needed).
- **Wave B:** widen to about 20 testers.
- **Measure:** day-7 and day-14 return without prompts; share who reach December 1957; days with nothing to decide (asked, and counted from the journals); whether they describe routes as their own; which systems they talk about; crashes. Read wave A separately too, so the old G2 questions still get their own answer. This is the GDD's playtest goal, and the end of this plan.

### Running alongside the code (not in the hours above)

These are research and design tasks, mostly with Opus in the project. Each must be done before the slice that needs it:

| Track | Needed by |
| --- | --- |
| Shape S2.0 from the Findings doc's tables and the Systems Detail numbers | S2.0 |
| Timetable pass on the *(verify)* airports, and on the diversion fields S1.6c took from OurAirports (drop fields that did not exist in 1946–57) | S3.1 |
| History-airline networks for the seven starts | S3.4 |
| FAA runway curves for real take-off lengths | S3.1 |
| Runway ends for the 166 (OurAirports), checked against period layouts for the seven starts and the seven mid-era airport moves | S4.5 |
| Event charter dates, airlift tonnage, the 1947 Kangaroo stop list | S4.3, S7.1 |
| Era 3 style bible from the Design Language (exact palette, type, plane portrait references) | S6.1 |
| Pictogram set, first 30 symbols (identities, buildings, loads) | S4.1 |
| Landmark list with from-years and rights checks; setting motifs | S3.1, S4.5 |
| Rules for players' own pictures on planes and their recolouring (Design Language 7.2a) | S5.6 |
| Generated art: prompts, generation and curation of front pages, posters and town vignettes, inside the style bible (section 7) | S6.3 |

---

## 4. When to test: the whole picture

| When | What | Who |
| --- | --- | --- |
| Every few minutes | The test you're writing, then all core tests | You and Sonnet |
| Every commit | `swift test` on JBCore | You |
| Every push | Core tests on Linux and the app build on macOS (GitHub Actions); `scripts/check.sh` locally before pushing | Automatic, and you |
| End of every slice that changes the screen | **The slice's check card** (4.1), and the on-device checklist: runs on your iPhone; one-handed; the globe stays under your thumb (Systems Detail 16.1); every action has a sound or visual response; common actions in three taps or fewer; no text cut off at large text size; nothing on screen contradicts the route card | You |
| End of every milestone | Invariants at 5,000 networks; performance budgets; bots (from M5); cool-down | You |
| Before every tester build | The five UI flow tests; a fresh install, an upgrade install from the last build's save, and a save import from the last build | You |
| G0, G1, R2, G3 | Decisions, the rehearsal and playtests (section 3) | You and testers |

### 4.1 The check card

Decided 24 Dec 2026. A slice's PR ends with at most five checks, taken from the issue's "Done when". Each says where to go, what to do and what you should see, so the answer is yes or no; one may ask how something feels. Checks the tests or snapshots already prove are left out. Each no becomes a failing test and a fix on the same branch.

A slice that doesn't change the screen has no card: it merges on green CI and, where the plan says so, an Opus review. S2.0 to S2.3 are checked together on S2.5's route card. Gates and playtests (section 3) don't change.

---

## 5. The first sessions

1. **S0.1a:** add `Packages/JBCore` with six library targets and test targets; one trivial test each; link the package to the app; add `CLAUDE.md`, `NEXT.md` and `docs/`. Push.
2. **S0.1b:** project fixes (iOS 18, Swift 6, `.dev` bundle ID, shared scheme, untrack `xcuserdata`); `scripts/check.sh`; GitHub Actions `core.yml` (Linux) and `app.yml` (macOS) on every push and pull request; ADRs 0001 and 0007; first green runs.
3. **S0.2a:** `build_coastlines.py` (Natural Earth 110m → simplified `coastlines.json`); orthographic projection and camera in JBGeo with unit tests; draw the coastlines in a Canvas.
4. **S0.2b:** drag to rotate, pinch to zoom, one great-circle arc New York–London, one range ring; measure frame time on your iPhone.
5. **S0.5 (three tasks):** the globe feel (Systems Detail 16.1): grab and zoom math in JBGeo; coast and UIKit gestures; an on-phone tuning pass.
6. **S0.6 (three tasks, then a reshape):** coastline detail (Systems Detail 16.6): the 10m build script and pytest checks (2 h); detail choice and culling in JBGeo (2.5 h); the renderer and a phone check (1.5 h). The phone check led to a rebuild of the detail rule as continuous, with island outlines by size, inside the appetite. The zoom limit of 10 was already done in S0.5.
7. **S0.2c:** theme switch between two palettes; 20 arcs and 40 labels; decide gate G0 (or start the Metal fallback).
8. **S0.3:** `build_world.py` for 60 North Atlantic airports, `build_landmask.py`, pytest checks, JBWorld decoding test.

Items 3, 4 and 7 are the three 2 h tasks of S0.2 (6 h, breaker 8 h). (Decided 27 Nov 2026.) S0.5 was reshaped out of S0.2 when the S0.2b phone test showed the drag mapping itself was wrong, which is the circuit breaker's "reshape" (1.3), not an extension. (Decided 27 Nov 2026.) S0.6 replaces S0.2a's 110m coastline before G0, so the gate measures the coastline the game will ship. (Decided 28 Nov 2026.)

---

## 6. Risks and how the plan handles them

| Risk | Handling |
| --- | --- |
| The globe can't hold 60 fps | Found in session 4, not month 4 (gate G0, now with labels and the full coastline at 10x zoom); the renderer sits behind a protocol; continuous detail and culling keep the points drawn per frame bounded (Systems Detail 16.6) |
| The globe gets too crowded to read or tap | Rules decided before the data grows (Systems Detail 16.2–16.4); measured on the phone in S1.6 on the densest region, and again on the full data in S3.1 |
| Passenger allocation balloons | Circuit breaker on S2.2; the Python model is the reference, so the target is known |
| Data research is the long pole | It runs alongside the code, owned in the project, with "needed by" dates |
| Design changes keep arriving | Only during cool-downs; mid-slice ideas go to Later |
| AI-written code drifts from the design | Tests first, reviewed by you; fixtures from the balance model; `CLAUDE.md` rules |
| Motivation dips on long stretches | Every slice ends with something visible on your phone; gates give real people's reactions often |
| Free signing: builds expire after 7 days, 3 apps per device | Reinstall over the app, never delete it; the away cap makes a lapse harmless; export a save before each reinstall |
| The bundle ID stays stuck on the Personal Team after enrolling, so saves start empty | Free builds use `.dev`; the App Store ID is never used before enrolling; save export and import bridges any change |
| Art and polish (M6–M7) built before any outside retention signal, because G2 moved into G3 | The bots and rehearsal R2 gate M6; G3's day-7 circuit breaker on wave A catches the rest before wave B |
| Numbers drift between the sheet, the docs and the code | One master at a time (GDD, Where numbers live); fixtures come only from the balance model |
| The CI runner's Xcode lags your local Xcode | `scripts/check.sh` is the gate; the app job can run manually until the runner image catches up |

---

## 7. Kept from Draft 1

**Ground rules:** ambitious design, disciplined order; test the fun before the beauty; content is data, not code; keep the simulation separate from the screens; draw in code first, illustrate second; every session ends with something running; playtest early.

**AI art without losing the soul**

- Write a style bible per era before generating anything: palette with exact colors, line weight, type, mood references. Start from the era styles table in the GDD.
- Generate inside the style bible and curate hard. Repaint or vectorize the key pieces so everything looks like one artist made it.
- Use AI art for posters, newspaper front pages and town vignettes. Not for the UI, the globe, plane portraits, paint or the app icon: those are drawn in code so they stay sharp, show every part and livery, and can be themed (plane portraits moved to code 30 Nov 2026, Design Language 7.1).
- Keep every prompt in the repo so styles can be reproduced later.
- No real airline logos or manufacturer branding in generated art.
- Before launch, check Apple's current App Review Guidelines on AI-generated content and any disclosure they require.

**After this plan:** weekly challenge and Game Center, timelapse and share card, the App Store page, launch of Era 3 as the first chapter, then eras in order of how much fun they add (Era 4, Era 2, then Eras 1, 5 and 6). Bring in an artist once there's revenue or traction.

**Later:** the ideas once listed here are in `docs/later.md` (moved 1 Dec 2026).

## 8. Working without the paid Apple membership

Decided 26 Nov 2026. Felipe builds with a free Apple Account (Xcode's Personal Team) for as long as the plan allows. Limits checked 26 Nov 2026:

| Free Apple Account | What it means here |
| --- | --- |
| Builds expire 7 days after signing; rebuild and reinstall from Xcode | Reinstall over the app, never delete it (deleting it deletes the save). The away cap means a lapsed week costs nothing |
| 3 apps per device; 3 registered devices per platform; 10 App IDs, each expiring after 7 days | Your own iPhones only. One bundle ID for every playtest variant, so variants are a playtest setting, not separate builds |
| Free provisioning is for personal use | Free builds aren't installed on testers' phones |
| No TestFlight, Xcode Cloud or App Store Connect | CI on GitHub Actions (Software Design 11); playtests on your own iPhones until G3 |
| No iCloud, remote push, In-App Purchase or Sign in with Apple; Game Center needs App Store Connect | Saves are local with export and import; nothing before S7.2 needs these |

**What this changes**
- **CI:** GitHub Actions, not Xcode Cloud (ADR 0007). The repo is public, so GitHub's standard hosted runners are free; the docs in `docs/` are public too, under the PolyForm Strict licence.
- **Tester builds:** `pt-<n>` tags; every playtest journal names its build.
- **One build, a playtest switch:** `maxStops` is chosen in a hidden playtest menu at new game (S2.7, ADR 0004).
- **Save export and import, and the playtest journal,** arrive in S2.7 (Software Design 7).
- **Bundle IDs:** free builds use `com.felipecastellanos.JustBeyond.dev`. The App Store ID is registered only after enrolling. If Apple reports it as taken by the Personal Team, ask Developer Support to release it or choose another; testers carry their saves across with export.
- **G2 moved into G3.** A friends' test over two weeks needs their own phones, so it needs TestFlight. Rather than pay before the art, rehearsal R2 checks the loop for free at the end of M5, and G3 starts with the old G2 group as wave A, with a day-7 circuit breaker.

**The pay point:** once S7.1 and S7.3 are done (about 310 hours in), enrolling about a week before you want S7.2 and G3 to start (enrolment and the first Beta App Review can take days). From then on it's needed for S7.2 (iCloud), S7.4 and G3 (TestFlight), and everything after this plan (Game Center, In-App Purchase, App Store). Buying it then starts the $99 year when it's used: it covers G3 and launch.

**What nothing before G3 can measure:** whether people come back unprompted. Rehearsal R2 and the bots cover pacing, crashes and days with nothing to decide; only G3's wave A answers the return question.

**Ready to pay (by the end of S7.3):** final bundle ID chosen and unused; export and import tested across two bundle IDs; journal replay working; signing team in one build setting; `ITSAppUsesNonExemptEncryption = NO` and a privacy manifest in place; icons at every size; beta and review notes drafted; App Store name checked; enrol a week ahead.

## Sources

- [Shape Up, Ryan Singer (Basecamp)](https://basecamp.com/shapeup/0.3-chapter-01), and its [appendix on adjusting for team size](https://basecamp.com/shapeup/4.1-appendix-02)
- [Walking skeleton, Alistair Cockburn](https://alistaircockburn.com/Bio)
- [Canon TDD, Kent Beck](https://newsletter.kentbeck.com/p/canon-tdd) and [Test Driven Development, Martin Fowler](https://www.martinfowler.com/bliki/TestDrivenDevelopment.html)
- [Functional Core, Imperative Shell, Gary Bernhardt](https://www.destroyallsoftware.com/screencasts/catalog/functional-core-imperative-shell)
- [Claude Code best practices, Anthropic](https://www.anthropic.com/engineering/claude-code-best-practices)
- [Swift Testing, Apple](https://developer.apple.com/xcode/swift-testing)
- [Xcode Cloud, Apple](https://developer.apple.com/xcode-cloud/get-started) and [TestFlight, Apple](https://developer.apple.com/help/app-store-connect/test-a-beta-version/overview-of-testflight/)
- [Choosing a Membership (free Apple Account limits), Apple](https://developer.apple.com/support/compare-memberships)
- [Supported capabilities (iOS), Apple](https://developer.apple.com/help/account/reference/supported-capabilities-ios/)
- [How use of GitHub Actions is measured, GitHub](https://docs.github.com/en/billing/concepts/product-billing/github-actions)
