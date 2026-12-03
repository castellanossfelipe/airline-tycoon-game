# Span – Software Design (Era 3 test rollout)

Draft 7 · 28 Nov 2026 · For Felipe and Claude Sonnet while coding. Built on a free Apple Account until late M7 (Development Plan 8). **What the game does** is in the GDD, the Era 3 Crossroads Spec and the **Era 3 Systems Detail** (formulas). **What gets built when** is in the Development Plan. This doc is **how it's built**. This repo copy is the master; its change history is in git (decided 28 Nov 2026).

---

## 1. Goals that shape every choice

| Goal | Why | What it forces |
| --- | --- | --- |
| **Deterministic simulation** | Time away must give exactly the same result as watching; leaderboards must be fair | No clock, randomness or I/O inside the simulation |
| **Testable without the app** | TDD, fast feedback, safer AI-written code | The rules live in a plain Swift package with no UI imports |
| **Data, not code, for content** | Eras 1, 2, 4–6 later should be mostly new data | Airports, planes, parts, milestones, events and text templates are JSON |
| **Never destroy what the player built** | Principle 7 | Saves are versioned with migrations; the simulation has no "delete" for player-built things except by player command |
| **Offline, no server** | Cost and simplicity | Everything runs on the phone; saves are local, with a file you can export and import (iCloud after the paid membership) |
| **One person, a few hours at a time** | Real constraint | Few moving parts, no third-party runtime dependencies, every task ≤ 2 hours |

---

## 2. Architecture: functional core, imperative shell

Following Gary Bernhardt's "functional core, imperative shell" pattern: the core is pure functions over plain values; the shell reads the clock, touches files and draws the screen, and has as little logic as possible.

```
┌───────────────────────────── App (imperative shell, SwiftUI) ─────────────────────────────┐
│  Wall clock → target sim time      Files ↔ save bytes      Touches → Commands             │
│  GameStore (@Observable, @MainActor): holds GameState + World, calls the core             │
│  GlobeView · Cards · Workshop · Hangar · MorningEdition · Theme · Sound/Haptics           │
└───────────────────────────────────────────────┬───────────────────────────────────────────┘
                                                │ values only (GameState, Command, Event, Preview)
┌───────────────────────────────────────────────▼───────────────────────────────────────────┐
│  JBCore (Swift package, functional core: no UIKit/SwiftUI, no Date(), no random(), no I/O) │
│   JBGeo     globe projection and camera, great circles, sampling, land mask, oceans, wind  │
│   JBWorld   immutable world data: airports, types, parts, era file; JSON decoding          │
│   JBRules   range, runway, 60-minute band, comfort, share, fares, demand (pure formulas)    │
│   JBSim     GameState, Commands, Engine.apply / advance / preview, economics, calendar,    │
│             cities, charters, history's airline, cash floor                                │
│   JBStory   milestones engine, morning edition builder, templates                          │
│   JBSave    encode/decode save bytes, schema versions, migrations                          │
└────────────────────────────────────────────────────────────────────────────────────────────┘
        ▲ built JSON + grids                                   ▲ fixtures (expected numbers)
┌───────┴────────────────────────────┐            ┌────────────┴─────────────────────────────┐
│ tools/ (Python): data pipeline     │            │ tools/balance: Python network model and   │
│ OurAirports, Natural Earth, NOAA,  │            │ export → test fixtures (master: numbers)  │
│ curated CSV → App/Resources/World  │            └──────────────────────────────────────────┘
└────────────────────────────────────┘
        JBSimBots (command-line tool using JBCore): plays whole eras as bot players
```

**Dependency direction:** JBGeo ← JBWorld ← JBRules ← JBSim ← JBStory; JBSave depends on JBSim. The app depends on everything. Nothing in JBCore depends on the app.

---

## 3. Repository layout

```
JustBeyond/                         (git root, GitHub)
├─ CLAUDE.md                        rules for Claude Code (Sonnet)
├─ NEXT.md                          one line: where the last session stopped
├─ .github/workflows/               core.yml (Linux), tools.yml (Linux) and app.yml (macOS), on every push and pull request
├─ scripts/check.sh                 run before every push: core tests, then the app build and tests
├─ JustBeyond.xcodeproj
├─ App/                             the iPhone app target (shell)
│  ├─ JustBeyondApp.swift
│  ├─ Store/GameStore.swift
│  ├─ Globe/                        renderer, gestures, hit testing
│  ├─ Cards/  Workshop/  Hangar/  Edition/  Start/  Challenges/  Settings/
│  ├─ Theme/                        EraTheme (palette, type, line styles)
│  ├─ Feedback/                     sound and haptics
│  └─ Resources/World/              built data (never edited by hand)
├─ AppTests/                        a few shell tests; AppUITests/ for XCUITest flows
├─ Packages/JBCore/
│  ├─ Package.swift
│  ├─ Sources/JBGeo|JBWorld|JBRules|JBSim|JBStory|JBSave/
│  └─ Tests/<module>Tests/ + Tests/Fixtures/
├─ Packages/JBSimBots/              executable: era bots → CSV reports
├─ tools/
│  ├─ build_world.py  build_wind.py  build_landmask.py  build_coastlines.py  build_oceans.py
│  ├─ extract_wind_source.py        reads the NOAA monthly means into data/wind_ncep_600hpa.csv
│  ├─ reference_geography.py        independent Python reference for the leg-geography fixture
│  ├─ reference_wind.py             independent Python reference for the tailwind and ring fixtures
│  ├─ export_fixtures.py            balance model → JSON fixtures
│  ├─ balance/                      net.py, tests.py, starts.py (reference model, master for numbers; S2.0)
│  └─ tests/                        pytest data checks
├─ data/                            hand-curated sources (airports_era3.csv, coast_keep.csv, era3/*.json, text templates)
└─ docs/                            every design doc (README.md says which decides what): design/, content/, research/, adr/, later.md
```

The globe projection and camera live in JBGeo, so Linux CI tests them; `App/Globe/` only draws, reads gestures and hit-tests. (Decided 27 Nov 2026.)

---

## 4. The core's main types (sketch)

Swift 6 language mode, strict concurrency. All core types are value types, `Codable`, `Equatable` and `Sendable`.

```swift
// Units: keep them as distinct types so km never gets added to hours.
public struct FlightHours: Codable, Comparable, Sendable { public var value: Double }
public struct GameYears: Codable, Comparable, Sendable { public var value: Double }   // since 1 Jan 1946
public struct Money: Codable, Comparable, Sendable { public var dollars: Double }

public struct GameState: Codable, Equatable, Sendable {
    public var schemaVersion: Int
    public var era: EraID
    public var simTime: FlightHours
    public var calendar: GameYears
    public var awayAnchor: GameYears?          // set while backgrounded (away cap)
    public var wallClockSeconds: Double?       // wall-clock time at which simTime was true (Systems Detail 1.2)
    public var cash: Money
    public var cities: [AirportID: CityState]   // level, pending choices, options bought, extensions
    public var designs: [DesignID: Design]
    public var fleet: [PlaneID: Plane]
    public var routes: [RouteID: Route]         // stops: [AirportID], planes: [PlaneID], paused
    public var hubs: [Continent: AirportID]
    public var pools: Set<CityPair>
    public var charters: CharterBoard
    public var record: AirlineRecord            // milestones, lifetime firsts, first-there dates, logbooks,
                                                // cities whose first arrival has played (Systems Detail 16.5),
                                                // cities reached and cities charted (Systems Detail 4.5)
    public var liveries: LiveryState
    public var rng: SeededRNG
    public var startNetwork: StartNetworkSnapshot
}

public enum Command: Codable, Sendable {
    case createRoute(stops: [AirportID], planes: [PlaneID])
    case editRoute(RouteID, stops: [AirportID])
    case assignPlane(PlaneID, to: RouteID?)
    case saveDesign(Design)
    case buyPlane(DesignID, name: String)
    case refit(PlaneID, to: DesignID)
    case chooseCityOption(AirportID, OptionID)
    case pauseRoute(RouteID), resumeRoute(RouteID)
    case flyCharter(CharterID, plane: PlaneID)
    case repaint(PlaneID, Livery)
    case designateHub(AirportID)
    case setPooling(CityPair, Bool)
}

public enum Event: Codable, Sendable { /* milestoneEarned, levelReached, routePaused,
    planeTypeAvailable, runwayUpgraded, rivalRouteOpened, charterArrived, yearReached, ... */ }

public enum Engine {
    /// Player actions. Fails with a reason the UI can show; never half-applies.
    public static func apply(_ command: Command, to state: GameState, world: World)
        -> Result<(GameState, [Event]), CommandError>

    /// Moves the world forward. Same code for live play and time away.
    public static func advance(_ state: GameState, by dt: FlightHours, world: World,
                               mode: AdvanceMode /* .foreground or .background */)
        -> (GameState, [TimedEvent])

    /// "Show the consequence before the commitment": what a command would do, without doing it.
    public static func preview(_ command: Command, on state: GameState, world: World) -> Preview
}
```

- **Money** is a `Double` in dollars; tests compare to within $0.01. Integer cents would make the integration step awkward and gains nothing at these sizes.
- **IDs** are small string-backed structs (`AirportID("CYQX")`), stable across versions because saves store them.
- **World** is loaded once at launch and never changes during play.
- **First arrivals** are recorded in the save (a set of airport IDs in `AirlineRecord`), so an exported save doesn't replay them. Marking one is a shell-side update that changes nothing in the simulation. The "Airport arrivals" setting lives with the other settings in the shell, not in the save.
- **The charted map** (Systems Detail 4.5; Development Plan S1.6a): `reached` and `charted` are sets of airport IDs that only grow. They live on `GameState` now and move into `AirlineRecord` when it exists. JBRules has a pure `Charting` function: reached cities, the cities already charted, the reach set and the world in (the date joins when dated runways exist); the charted cities and the just-beyond set with gaps out. `Engine.apply` calls it after every accepted command and emits `charted`; `Engine.advance` will at calendar breakpoints (M3). `Engine.preview` returns `wouldChart`. The just-beyond set is never stored. The migration step to version 3 is pure: reached is the start city plus every route stop, and charted starts equal to reached. `SaveSlot` then charts after every load with `Engine.charting`, so an old save loses nothing and opens with its whole reach charted, and a change to the airport data can never break a migration.

---

## 5. Time and the simulation loop

Exactly as Systems Detail section 1.3:

```swift
static func advance(_ s: GameState, by dt: FlightHours, world: World, mode: AdvanceMode) -> (GameState, [TimedEvent]) {
    var state = s; var events: [TimedEvent] = []; var remaining = dt
    while remaining.value > 0 {
        let rates = Economics.rates(for: state, world: world)            // cached by network revision
        let next  = Breakpoints.next(after: state, rates: rates, world: world, mode: mode, limit: remaining)
        state     = Integrator.integrate(state, rates: rates, for: next.delay)
        let (s2, e) = next.apply(state, world)                           // level-up, date item, cash floor...
        state = s2; events += e; remaining = remaining - next.delay
    }
    return (state, events)
}
```

- **Economics.rates** runs the passenger allocation (Systems Detail 6.6) and is the expensive step. It is cached by a `networkRevision` that changes only when routes, planes, city options, the year or shares change. Target: under 20 ms for 60 routes on the test iPhone (iPhone 13, ADR 0002).
- **The shell** calls `advance` once per second while the app is open (for the cash ticker and the calendar stamp), and once with the whole gap when the app returns to the foreground. Plane icons are drawn from `simTime` and each route's schedule at 60 fps without calling the core.
- Every save carries `wallClockSeconds`, so a force-quit or crash loses no time. **Background mode** applies the away cap (Systems Detail 11.3).

---

## 6. Data pipeline and file formats

Python 3 scripts in `tools/`, run by hand when data changes; outputs are committed to `App/Resources/World/`.

| Output | Built from | Format | Size target |
| --- | --- | --- | --- |
| `airports.json` | OurAirports + `data/airports_era3.csv` (curated: tags, traits, dated runways and names, populations, successor, hot flag) + regional towns | JSON array | < 1 MB |
| `pairs.json` | Curated `noSurface` and `slowSurface` tables | JSON | small |
| `era3.json` | `data/era3/*.json`: years, rules switched on, types, parts and keys, world multiplier, thresholds, liner curve, milestones, events, history-airline networks, starts and their kits, text templates, theme ID | JSON | < 500 KB |
| `runways.json` | OurAirports `runways.csv` (runway ends and headings) + the curated dated runway entries, for the airport view (Systems Detail 16.5) | JSON: per airport, per dated entry, a list of runways as two end points | ~20 KB |
| `wind.bin` | NOAA NCEP/NCAR long-term mean, ~600 hPa, 5° cells, from the committed `data/wind_ncep_600hpa.csv` | Little-endian Float32 u,v grid with a small header | < 50 KB |
| `landmask.bin` | Natural Earth 10m land + 10m minor islands, 0.25°; a cell is land if its centre is land (Systems Detail 2.2). Used by the rules only, never drawn | Bitset with header | ~130 KB |
| `oceans.bin` | Natural Earth marine areas, 1° | UInt8 grid with header | ~65 KB |
| `coastlines.json` | Natural Earth 10m coastline + 10m minor islands coastline (v5.1.2), simplified with weighted Visvalingam so each point carries the zoom at which it appears, plus `data/coast_keep.csv` (Systems Detail 16.6). Decided 28 Nov 2026, replacing 110m; made continuous the same night | {source, scale, the detail rule's constants, lines}; each line is a chunk of ≤ 64 points with the smallest zoom step at which any point appears and, for an island ring, the zoom it appears at; each point [lon, lat, step] (step 0 = zoom 6 to 19 = zoom 1, about 10% apart), 2 decimals | < 2 MB (built 1.93 MB) |
| `manifest.json` | All of the above | Versions and SHA-256 per file | — |

**Why JSON, not a database:** 166 curated airports plus a few thousand regional towns fit in memory; JSON is diffable in git, readable by Sonnet, and decodes with `Codable` in a few lines. Revisit only if load time passes 300 ms.

**Data checks (pytest, run on every build):** every curated airport has every field; dated runway entries are in order; every airport that can close has a successor; every start passes rules 3–5 of the Airports doc (two roads per ocean, three gateways per continent, ≤ 25 curated airports in any 2,000 km circle); every milestone references things that exist; every text template's slots exist; every curated airport has at least one runway in `runways.json` for each dated entry (regional towns may fall back to one generic strip); every keep point in `coast_keep.csv` (and, from S3.1, every curated airport) has a coastline within 5 km from zoom 6; the points drawn only grow with zoom; no island is drawn with fewer than 6 points; every island is drawn by zoom 6; no island of 6 km or more keeps under 70% of its length; no view's stroked coastline points pass the budget at any zoom on the grid (Systems Detail 16.6).

---

## 7. Saves

- One JSON file `save.json` in Application Support, written atomically (write to a temp file, then replace), after every command and when the app goes to the background. **Backups:** `save.backup-1` to `-3` rotate at the first write after each launch (the pure plan is `SaveBackups.plan` in JBSave; the shell carries it out, and a failed backup never blocks the save). On any write that changes `schemaVersion`, the old file is also copied to `save.before-v<old>.json`, which is never rotated, overwritten or deleted, so the save from before a format change always survives. (Decided 2 Dec 2026, at S1.6a: rotating copies alone lose the pre-migration save after a few launches.)
- **`schemaVersion`** in every save. Each version bump comes with a migration step `v(n) → v(n+1)` in JBSave, a pure function of the old save (no world, no clock), chained so a v1 save goes v1 → v2 → v3, and a **golden save file** of the old version in the test fixtures. A test loads every old golden save and checks it migrates and runs. No save is ever discarded because it's old (Principle 7).
- **Export and import** (S2.7): Settings has "Export save", which shares `save.json` through the share sheet (Files, AirDrop, Mail), and "Import save", which validates and migrates a save, keeps the current one as a backup, then loads it. This is the backup before iCloud and the bridge between installs with different bundle IDs or signing teams, so a signing change never costs a player their airline.
- **Playtest journal** (off by default; switched on in the hidden playtest menu, S2.7): the shell appends one JSON line per applied `Command`, per foreground/background change and per launch to `journal.jsonl`, each with sim time, wall time and the build (`pt-<n>` tag and commit). The format lives in JBSave; writing the file lives in the shell. It never leaves the phone unless the tester exports it, so the app still collects no data. Because the core is deterministic, `jb-bots replay journal.jsonl` advances to each entry's sim time and applies it, rebuilding the tester's game exactly; playtest measures (time to first profitable ocean route, check-ins with nothing to decide) are computed from it.
- **Save I/O behind a small `SaveStore` protocol** in the shell (local file now, iCloud Documents later), so adding iCloud doesn't touch JBSave.
- **iCloud:** needs the paid membership, bought before S7.2 (Development Plan 8); uses the iCloud Documents container with last-writer-wins plus a "choose which save" card on conflict.

---

## 8. The app shell

- **SwiftUI**, one window: the globe fills the screen and one bottom card sits over it. Navigation is by card, never by stacked screens.
- **GameStore** (`@Observable`, `@MainActor`) holds `GameState` and `World`, turns gestures into `Command`s, calls `Engine.apply`, plays the feedback for each `Event`, and saves.
- **Globe renderer behind a protocol** (`GlobeRenderer`) so the drawing technology can change without touching the rest:
  - **First candidate (spike in M0): 2D orthographic projection (JBGeo) drawn with SwiftUI `Canvas`.** Coastlines, routes as projected great-circle polylines, range ring and band as polygons, airports as symbols. Gestures follow Systems Detail 16.1 (the place under your finger stays under it, north up, coast like a scroll view, double-tap and two-finger-tap zoom). Every era style is flat illustration, so a flat drawn globe suits the art and keeps line widths crisp.
  - **Fallback: Metal (`MTKView`) or RealityKit** if Canvas can't hold 60 fps with the full coastline and 60 routes on the test iPhone (iPhone 13; model, refresh rate and iOS version in ADR 0002). It is not the oldest iPhone that runs iOS 18, so G0 doesn't prove older phones. (Decided 27 Nov 2026.)
  - Decision recorded as ADR 0002 at gate G0.
- **Globe gestures** (decided 27 Nov 2026, phone-tuned 28 Nov 2026, Development Plan S0.5): the math is in JBGeo and tested on Linux: a `GlobeViewport` (view size and globe radius, in points, y down, no CoreGraphics types), screen point ↔ place, the damped grab step, zoom about a point, and `GlobeCoast`, a closed-form coast built from timestamped camera samples and advanced by elapsed seconds the shell passes in. `App/Globe/` only reads touches: UIKit recognizers attached through `UIGestureRecognizerRepresentable` (iOS 18), because SwiftUI's `DragGesture` and `MagnifyGesture` don't report the touch midpoint or the number of touches, and running them together made a pinch drag the globe. As built: one pan recognizer (1–2 touches, a small subclass that keeps `event.timestamp`) drives the grab from its midpoint; a pinch recognizer drives zoom about the same midpoint and restarts its scale whenever the number of fingers changes, so a finger landing or lifting never zooms; a zero-delay touch-down recognizer stops a coast or zoom at once (a pan only starts after the finger has moved) and records where the grab really began, so the place doesn't slip by the first movement and a flick is timed from the last moment the finger was within 1 pt of where it landed; double-tap zooms in and two-finger tap zooms out (the two-finger tap is ignored if those touches already pinched or dragged). There is no one-finger slide zoom: it was built and cut after the phone test (28 Nov 2026). The coast and the tap zooms run frame by frame (`TimelineView(.animation)`) only while moving. Reduce Motion is read from `accessibilityReduceMotion`. The recognizers have no automated tests (no app test target for touch yet); each change is checked on the phone against the S0.5 list.
- **Globe legibility** (decided 28 Nov 2026, Development Plan S1.6): the reach tones, the dot and name layout, picking and camera flights are pure functions in JBGeo, tested on Linux (Systems Detail 16.2–16.4). They take the charted and just-beyond sets from JBSim as input and never draw an uncharted airport (4.5). The shell measures each label's size once per theme and passes sizes in; the Canvas resolves each label's `Text` once and reuses it *(verify the cost on the iPhone 13)*. The layout reruns only when the camera rests, so frames while moving only cull.
- **Coastline detail** (decided 28 Nov 2026, made continuous the same night, Development Plan S0.6): `CoastlineFile` in JBGeo decodes `coastlines.json` once at launch into chunks, each holding its points as unit vectors (computed once, never per frame), a bounding circle and its smallest appearance zoom. Each frame, JBGeo returns the points to draw for the zoom (a point is drawn when its appearance zoom is at or below the current zoom, and an island only from its own appearance zoom, with a fade alpha) for the chunks that can touch the screen, by the rectangle rule in Systems Detail 16.6. The projection's axes are computed once per frame and reused for every line. The shell strokes the visible points of each chunk, and the fading islands in one extra pass with their alpha. Pure functions, tested on Linux; the culling rule exists in Python (the pytest budget) and Swift, and a fixture of 14 views exported by pytest (`EXPORT_FIXTURES=1`) must match in JBGeo, so the two can't drift. A frame-stats overlay (build type, launch time, average and 95th percentile draw time of the last 120 frames, points, fading points, zoom, centre) sits behind one constant, `GlobeView.showsFrameStats`, off by default, for G0 and the phone checks. The fallback if G0 misses: raise the feature size while the camera moves.
- **The airport view** (decided 28 Nov 2026, Development Plan S4.5): the same `GlobeRenderer` at its deepest zoom, not a new screen. JBGeo gives a local east-north projection in metres about the airport, matched to the orthographic view at the handoff; the shell draws runway polygons, a few glyphs and plane silhouettes. The first-arrival dive and the 0.2 s fade run frame by frame (`TimelineView(.animation)`) only while playing. No 3D and no tilt, so ADR 0002 is unaffected. SwiftUI's `navigationTransition(.zoom)` is not used: it is a navigation-stack transition (a stacked screen), and developers report open regressions in it on iOS 26.
- **Theme** (decided 30 Nov 2026, Design Language): three parts. An era `WorldTheme` (paper, sea, land, ink roles including the three profit roles, coast and graticule styles, the era's fonts, paper grain); a constant `SignalStyle` (the light colours, glow sprites, trails, night tint; Systems Detail 16.7); a constant `InstrumentStyle` (system type with Dynamic Type; cards use `glassEffect` on iOS 26 behind `#available`, a material on iOS 18–25, opaque paper under Reduce Transparency). The mid-century world theme is the only one for this rollout; a grey-box theme for prototypes. The sun position is a pure function in JBGeo. Plane portraits and planforms are drawn in code from per-type vector templates (close to the real types), part overlays and livery layers (airline name, automatic registration, optional player picture), rendered once per design and livery and cached. A player's picture is stored once, small, in the app container; the save keeps only its ID. Era fonts (Era 3: Jost, SIL Open Font License *(verify licence text)*) are bundled resources, not dependencies.
- **Feedback:** short sounds via `AVAudioEngine` and haptics via SwiftUI's sensory feedback, one per `Event` kind, so "respond to everything" is a table, not scattered code.
- **Accessibility:** Dynamic Type in cards, VoiceOver labels, a list view of airports and routes as the accessible alternative to the globe, Reduce Motion.
- **Minimum iOS:** 18, confirmed in M0 (raise it if the globe spike needs a newer API); kept 30 Nov 2026, with Liquid Glass gated to iOS 26.
- **No third-party runtime dependencies.** Test-only dependencies are allowed with a reason in an ADR.
- **Signing and Apple services:** free builds are signed with the Personal Team under the bundle ID `com.felipecastellanos.JustBeyond.dev`. No capability that needs the paid membership (iCloud, Game Center, push, In-App Purchase, Sign in with Apple) is added before the membership exists, and each one arrives with an ADR. Game Center, when it comes, mirrors the local `AirlineRecord`; it is never the source of truth and never gates play.

---

## 9. Testing strategy

Testing is how the work moves forward, not a phase at the end. Kent Beck's canon TDD: write a **test list**, turn one item into a failing test, make it pass, refactor, repeat.

| Layer | Tool | What it covers | When it runs |
| --- | --- | --- | --- |
| **Unit** | Swift Testing (`@Test`, `#expect`) | Every formula and rule in the Systems Detail | Every TDD cycle (seconds) |
| **Golden** | Swift Testing, parameterized over fixtures | Research numbers (Systems Detail 17): route margins, runway factors, first-hour routes | Every test run |
| **Parity** | Fixtures exported from the Python model | Passenger allocation and route economics match `net.py` | Every test run |
| **Invariants** | Swift Testing over 200 seeded random networks (fast mode) | Cash never below 0; same input gives same output; one big advance = many small ones; nothing the player built disappears without a command; the away cap holds | Every test run; 5,000 networks before every tester build |
| **Save compatibility** | Golden old saves | Every old schema loads and runs | Every test run |
| **Data** | pytest | Data validity and coverage rules | Every data build |
| **Portability** | `swift test` on Linux (GitHub Actions) | JBCore uses no Apple-only API, which also guards determinism | Every push |
| **Simulation bots** | `JBSimBots` | Pacing over a whole era for slow, typical and fast players (section 10) | End of each milestone and after any tuning change |
| **Journal replay** | `jb-bots replay` | A tester's exported journal rebuilds the same `GameState` | Every playtest, and one golden journal in the fixtures |
| **UI flows** | XCUITest | 5 flows: pick a start; draw a route; buy and design a plane; choose a level-up; fly a charter | Each lands with the slice that builds its screen; all five run before each tester build |
| **Snapshots** | Simulator PNGs | The views a slice draws, for review by eye (Opus or you), not pixel-compared | When a slice touches the look |
| **Snapshots** (optional) | swift-snapshot-testing | Cards at large text sizes | Once cards stop changing (M6+) |
| **Performance** | XCTest `measure`, Instruments | Globe frame time; `advance` for 30 days away; launch time | End of each milestone |
| **On-device check** | A checklist on your iPhone | Feel, sound, one-handed reach, the three-tap rule | End of every slice |
| **Playtests** | People | Is it fun? (Development Plan gates and rehearsal) | G1, R2, G3 |

**Rules for tests**

- The core is tested through its public functions with real values. No mocks inside JBCore: there is nothing to mock, which is the point of the functional core.
- **Expected numbers come from fixtures, not from the code.** When the balance model changes, run `tools/export_fixtures.py`; never edit a fixture to make a failing test pass.
- Test names say the rule: `twinCannotCrossBermudaGap`, `extensionsStayAfterRunwayUpgrade`.
- A bug is fixed only after a failing test reproduces it. (Touch handling in `App/Globe/` has no test target yet; there the phone test is the check, and any fix to it that can be expressed in JBGeo gets a JBGeo test first.)

**Performance budgets**

| Thing | Budget |
| --- | --- |
| Globe frame time | ≤ 8 ms (60 fps with headroom) |
| Coastline points stroked per frame, worst view | ≤ 16,000 [tune]; target ≤ 12,000 (checked by pytest over a grid of views and zooms; Systems Detail 16.6) |
| Label layout, 250 candidates | ≤ 1 ms |
| Globe frame during the first-arrival dive | ≤ 8 ms |
| `Economics.rates`, 60 routes | ≤ 20 ms |
| `advance` over 30 days away | ≤ 200 ms |
| Launch to interactive globe | ≤ 2 s |
| Save write | ≤ 50 ms |

---

## 10. Simulation bots

A command-line tool (`swift run jb-bots --start NYC --player fast --days 40`) that plays the real core against a simulated wall clock and writes CSV.

- **Players:** *slow* (one check-in a day, one decision), *typical* (three check-ins a day), *fast* (hourly while awake, best decision each time), *greedy* (always buys the most profitable next thing).
- **Decisions** come from a simple strategy: try candidate commands with `Engine.preview` and pick by a score. The bots don't need to be clever, only consistent.
- **Report:** calendar date against real day; cash; cities by level; goals done; and **"dead check-ins"**: check-ins where no decision was worth taking.
- **Targets (they gate rehearsal R2 at the end of M5):** every start reaches its first ocean-capable plane within 2 real hours (typical bot); a typical bot reaches December 1957 in 24–35 real days; the fast bot has under 10% dead check-ins; nobody's cash curve flattens for more than a game year with nothing to buy.

---

## 11. CI and builds

- **Locally, always:** `swift test --package-path Packages/JBCore` before every commit (seconds), and `scripts/check.sh` (core tests, then the app build and tests on a simulator, unsigned) before every push. It can be installed as the git pre-push hook.
- **GitHub Actions** (the repo is public, so GitHub's standard hosted runners are free; checked 26 Nov 2026):
  - `core.yml`: every push to `main` and every pull request, on Ubuntu in the official Swift container matching local Xcode (Swift 6.4 with Xcode 27.2): `swift test --package-path Packages/JBCore`.
  - `tools.yml`: every push and pull request, on Ubuntu: rebuilds the world and landmask from the pinned sources, fails if `App/Resources/World` differs from the committed files, and runs `python3 -m pytest tools/tests` (one coastline rebuild test is skipped on Linux because of a float tie, see NEXT.md).
  - `app.yml`: every push to `main`, every pull request and every `pt-*` tag, and on demand, on the standard `xcode-27` runner (not `xcode-27-xlarge`, which is billed even on public repos): builds the app for the simulator with signing off (and runs the app tests once `AppTests` exists).
  - Workflows have read-only permissions and no secrets; GitHub's default asks for your approval before a first-time contributor's pull request runs them.
- **Tester builds before the membership:** built from a `pt-<n>` tag and installed from Xcode on your own devices.
- **After the membership** (pay point, Development Plan 8): TestFlight uploads, either through Xcode Cloud (25 compute hours a month included) or a GitHub job with an App Store Connect API key stored as a secret, decided then in an ADR. Internal testers (up to 100 App Store Connect users) first; external testers (up to 10,000) need the first build of each version to pass Beta App Review, so allow a few days.

---

## 12. Decision records (ADRs)

Short files in `docs/adr/`, one per architectural decision: context, decision, consequences. Written when the decision is made, never rewritten (a new ADR supersedes an old one).

| # | Decision | Status |
| --- | --- | --- |
| 0001 | Functional core in a Swift package, imperative shell in SwiftUI | Accepted |
| 0002 | Globe drawn in 2D with Canvas (fallback Metal/RealityKit) | Decided at gate G0 |
| 0003 | World data as JSON built by Python scripts | Accepted |
| 0004 | A route is an ordered list of stops; `maxStops` is a playtest setting chosen at new game | Accepted |
| 0005 | Time advances by integrating between breakpoints | Accepted |
| 0006 | No third-party runtime dependencies | Accepted |
| 0007 | CI on GitHub Actions (Linux core, macOS app); no paid Apple services before the membership | Accepted |
| 0008 | Save export and import, and a deterministic playtest journal | Accepted |
| 0009 | The balance model in `tools/balance/` is master for numbers; fixtures come only from it | Written in S2.0 |
| 0010 | The airport view is the globe's deepest zoom, drawn in the same Canvas | Written in S4.5 |
