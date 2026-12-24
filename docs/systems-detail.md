# Span – Era 3 Systems Detail

Draft 2 · 28 Nov 2026 · Companion to the Era 3 Crossroads Spec. The Spec says *what* each system is and *why*; this doc says **exactly how it behaves**, so it can be coded and tested. The Software Design doc says how it's built. This repo copy is the master; its change history is in git (decided 28 Nov 2026).

**How to read the numbers**

- **[tune]** = a starting value, to be set by the bots.
- **This doc is master for numbers** until the balance model in `tools/balance/` is rebuilt (Development Plan, S2.0). From then on the model is master and this doc is updated from it. The Era 3 Balance Sheet is a tuning view only, never a source. (Decided 27 Nov 2026.)
- **[V]** = checked against a source; **[U]** = unverified; *(verify)* = needs a source before it ships.
- **This doc is also master for formulas and behaviour.** If code and this doc disagree, one of them is a bug: fix it or change the doc on purpose.
- Every rule here should become at least one test. Section 17 lists the golden tests.

---

## 1. Time

### 1.1 Units

| Quantity | Value | Notes |
| --- | --- | --- |
| Flight hour (fh) | 60 real seconds | The simulation's base unit of time |
| Game year at world pace | 2 real days = 2,880 fh | Also a real airliner's yearly utilization, so a plane that flies nonstop logs a realistic year |
| Game day (calendar) | 2,880 / 365 ≈ 7.9 fh ≈ 7.9 real minutes | Used only for per-day counts (flights per day) and dates |
| Day and night on the globe | One day per game day (≈ 7.9 fh) from sim time; the sun's latitude from the calendar date (16.7) | Ambience only; never affects play. Changed 30 Nov 2026 from real UTC time |

Planes fly around the clock. There is no night grounding in Era 3.

### 1.2 Three clocks in code

- **Sim time** `t` (fh since the save began) moves with real time: 1 fh per real minute, foreground or background.
- **Calendar** `c` (fractional game years since 1 Jan 1946) moves at its own rate (section 11). Dated things read `c`.
- **Wall clock** is read only by the app shell, never by the simulation. The shell turns "now" into a target `t` and asks the simulation to advance to it. The save keeps the wall-clock time its sim time was true at; time away is measured from there. A clock set back earns nothing for that step, and time runs on from the new reading. Setting it back and forward again earns the same hours again: accepted, because the game is single-player and offline, and punishing an honest clock mistake would break "no penalty for being away". A clock set forward earns the time (no cap on income while away). (Decided 29 Nov 2026.)

### 1.3 Advancing the world (the same code for live play and time away)

The simulation never steps planes minute by minute. Between **breakpoints**, every rate is constant, so money, passengers and calendar progress are integrated exactly:

1. Compute each route's steady-state economics for the current state (section 6): passengers per fh by city pair, revenue per fh, cost per fh.
2. Find the next breakpoint, the earliest of: the target time; the calendar reaching a dated item (plane type, part, runway upgrade, event, history-airline route, game-year boundary); a city crossing a level threshold; a charter returning or a new charter arriving; cash reaching zero; the away-cap on the calendar (section 11.3).
3. Integrate everything to that breakpoint, apply its effect, emit events (for the morning edition and milestones), and repeat.

**Why:** a month away is a few hundred segments, not 40,000 minutes, so catch-up takes milliseconds; and live play and time away give identical results. Plane positions on the globe are a pure function of `t` and each route's schedule; they're drawn, not simulated.

**Invariant (tested):** advancing 10 h in one call gives the same state as ten 1-h calls, to the cent and the passenger.

### 1.4 Randomness

There is very little. Where needed (which charter arrives, which town it names), a seeded generator stored in the save is used, so the same save always produces the same world. Nothing random ever costs the player anything (Principle 8).

---

## 2. Geography

### 2.1 Distance and paths

- Great-circle distance on a sphere of radius 6,371 km (haversine). Legs are flown along the great circle.
- A leg of d km is sampled at n = ceil(d / 25) points, point i at fraction (i + 0.5) / n along the great circle, for the over-water share, ocean membership and the 60-minute band; every 1/20 of the leg for wind. A zero-length leg has no samples: a leg of 1 mm or less, and one place written two ways (180° east or west, or a pole), count as zero length. (Decided 30 Nov 2026.)

### 2.2 Over-water distance and ocean membership

- A **land mask** at 0.25° says whether a sample point is land or water. It is built by script from Natural Earth 10m land plus 10m minor islands; a cell is land if its centre is land. It is used only by the rules here and in 2.3, never drawn (the globe draws the coastlines, 16.6). (Decided 28 Nov 2026.)
- **Small islands read as water**, and so do most island airports' own cells: checked 28 Nov 2026, 15 of 24 island airports tested read water at 0.25° (Bermuda's cell is 4% land, Wake's 1%), and 9 still did at 0.1°. This is accepted: an island is shorter than one 25 km sample, so it moves over-water km by at most one sample, about $1 on a fare. A finer mask would be false precision. Whether an airport is on an island comes from the data (2.3 rule 2), never from the mask, and the 60-minute band is measured from airports, not the mask (4.3).
- An **ocean map** at 1° says which ocean a water point belongs to: Atlantic, Pacific, Indian, Arctic, Southern, or an inland sea (Mediterranean, Caribbean, etc., which count as their parent ocean except the Mediterranean, Black and Caspian seas, which count as none). Cells: 0 none, 1 Atlantic, 2 Pacific, 3 Indian, 4 Arctic, 5 Southern; a land cell takes its nearest water cell's value. The seas are assigned in `data/ocean_names.csv`: the Norwegian Sea is Atlantic; the Greenland and Barents seas and Hudson Bay are Arctic; the Java and Timor seas are Indian; the Arafura Sea and Bass Strait are Pacific; the Drake Passage is Southern; Gibraltar, Marmara, Azov and the straits that join the three inland seas count as none. Source areas with no name read as land, so their cells take the nearest water cell's value, measured on a flat map scaled by latitude in whole numbers, ties to the lower value. (Decided 30 Nov 2026.)
- **Over-water km** of a leg = 25 km × number of water samples. A leg's ocean = the ocean with the most water samples, counted only if its samples × 25 km exceed 1,000 km, otherwise none; a tie goes to the lower map value. (Decided 29 Nov 2026.)

### 2.3 Surface link (fares and demand)

Each city pair has a surface link: `fastRail`, `slow` or `none`.

1. If the great circle between them has over 50% water samples: `none`.
2. Else if either airport is an island, or the pair is listed in the data's `noSurface` table (closed borders, deserts, mountain barriers, the Berlin corridors): `none`.
3. Else if the pair is listed in `slowSurface` (poor rail or road): `slow`.
4. Else: `fastRail`.

The tables live in the airports data and are curated by hand; rule 1 is automatic.

### 2.4 Wind

- The wind grid gives an average wind vector (east, north components in km/h) at about 600 hPa for each 5° cell.
- **Wind data:** NCEP/NCAR Reanalysis 1 long-term means at 600 hPa, the 12 months averaged (weighted by month length), the 2.5° grid shrunk to 5° cells by weighting the source nodes in each cell ¼, ½, ¼ in each direction (a cell's edge nodes are shared with its neighbours, so no row or column is left out and no side is favoured), m/s × 3.6 = km/h. It is a modern climatology standing in for 1946–57. A point reads the wind of the 5° cell that holds it. The 20 wind points of a leg sit at fractions (i + 0.5) / 20, so the way back uses the same points with the direction reversed: `tailwindBack` = −`tailwindOut`, before any ocean control effect. (Decided 30 Nov 2026.)
- **Tailwind on a leg in one direction** = mean, over 20 points, of the wind vector projected onto the direction of travel at that point. Stored per leg as `tailwindOut` and `tailwindBack`.
- **Ocean control effects** (Weather office, Pressure-pattern flying) apply to samples within 1,500 km of that city: headwind components × 0.5, or tailwind components × 1.5.

---

## 3. Planes, parts and designs

### 3.1 Types (Era 3)

| Type | Engines | Seats | Still-air range | Cruise | Runway need (sea level) | Pressurized | Arrives | Price (new) | Running cost per fh |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Dakota | 2 | 21 | 1,500 km | 270 km/h | 1,000 m [tune] | No | 1946 (start) | $120,000 | $150 |
| Skymaster | 4 | 44 | 3,400 km | 360 km/h | 1,600 m [tune] | No | 1946 | $900,000 | $420 |
| Connie | 4 | 60 | 3,900 km | 480 km/h | 1,800 m [tune] | Yes | 1946–47 | $2,400,000 | $620 |
| Liner | 2 | 40 | 1,200 km | 440 km/h | 1,300 m [tune] | Yes | 1948 | $1,200,000 | $330 |
| Whisper | 4 | 48 | 1,800 km | 510 km/h | 1,500 m [tune] | Yes | Apr 1953 | $1,800,000 | $470 |
| Seven Seas | 4 | 90 | 6,500 km | 550 km/h | 1,940 m [U] | Yes | Jun 1956 | $4,500,000 | $900 |

Prices and running costs (fuel and crew per flight hour) are [tune]. The Seven Seas runway need is 1,940 m, close to the real DC-7C (decided 27 Nov 2026; the sheet's 2,100 m is retired). The exact unlock day of each type is in the era file.

### 3.2 Part slots

Each plane has four slots. Each option is a trade-off; none is strictly better (Principle 3).

| Slot | Option | Effect [tune] | Price × [tune] | Key |
| --- | --- | --- | --- | --- |
| Wings | Standard | — | 1.00 | Start |
| | Long-span | Range ×1.08, runway need ×1.15 | 1.05 | Start |
| | Short-field | Runway need ×0.75, cruise ×0.95, range ×0.95 | 1.05 | 1947 |
| Engines | Standard | — | 1.00 | Start |
| | Power | Cruise ×1.08, runway need ×0.90, fuel cost ×1.15 | 1.10 | 1947 |
| | Economy | Cruise ×0.95, range ×1.06, fuel cost ×0.90 | 1.00 | 1948 |
| Tanks | Standard | — | 1.00 | Start |
| | Extra tanks | Range ×1.12, seats ×0.90 | 1.03 | Start |
| | Ferry tanks | Range ×1.25, seats ×0.75 | 1.05 | 1949 |
| Cabin | Standard | — | 1.00 | Start |
| | Sleeper berths | Seats ×0.6; comfort +2 on legs over 8 fh | 1.05 | Start (pressurized types only) |
| | Tourist class | Seats ×1.2; comfort −1; fares ×0.8 | 1.00 | Milestone A10 |
| | Freighter | No passengers; cargo capacity = base seats × 0.1 t | 1.00 | Engineering "Conversion line", or 1950 |
| | Combi | Half seats, half cargo | 1.00 | 1950 |

A plane's price = type price × the product of its parts' price multipliers. These effects replace the Balance Sheet's Parts tab, which differs on eight values (decided 27 Nov 2026).

- Multipliers stack by multiplying. Seats round down.
- **Extra tanks** gives the +11% on Wake–Tokyo the balance sheet found (−1% stock) [V against sheet].
- **Design works** (Engineering tier 3) unlocks one extra option for one slot, unique to the airline: the player picks one of three generated variants (each moves two numbers by 5–10% in opposite directions).

### 3.3 Designs

- **Every plane is its own** (decided 24 Dec 2026): a type + one option per slot + a name + its history. There are no saved designs. In this document "design" means a plane's type and parts.
- **Buying a plane** = choosing its parts in the workshop and paying the type's price times the product of its parts' price multipliers (3.2).
- **Start from a plane you own:** the workshop can open on the parts of any plane in the fleet, in one tap, so a fleet of alike planes is no chore (Principle 2).
- **A plane always has a name:** one the player types, or a default, "<Type> <n>", n = planes of that type in the fleet + 1, up to a free name, ignoring case.
- **Buying is one action** (decided 14 Dec 2026; saving removed 24 Dec 2026). The workshop's Buy buys a plane built to the parts on screen. Looking is free: the workshop shows what those parts would chart (4.5 item 7). A type opens on its stock design, so a plane can be bought without touching a part. (Section 14 already had buying first: "the workshop opens on purchase".)
- **Refitting** an existing plane to other parts costs the part price difference plus a fee, and takes the plane off its route for 2 fh [tune]. Only at a city with an Overhaul base or at the plane's home city.
- **War surplus (1946–47):** surplus Skymasters cost one third of the new price ($297,000 against $900,000). Surplus planes arrive in olive drab, bare metal or another airline's faded paint.

---

## 4. Range, runways and the engine rule

### 4.1 Range of a leg in one direction

```
designRange = type.range × wings.range × engines.range × tanks.range
designCruise = type.cruise × wings.cruise × engines.cruise
groundSpeed = designCruise + tailwind            (for that direction)
windRange   = designRange × groundSpeed / designCruise
takeoff     = runwayFactor(departure airport)     (4.2)
radio       = 1.05 if a Radio station of yours is within 1,000 km of the departure, else 1
effectiveRange = windRange × takeoff × radio
margin = effectiveRange / legDistance − 1
```

A leg works in that direction if `margin ≥ 0`. A route works only if every leg works in both directions. The route card shows the worst margin and the gap in km.

### 4.2 Runway factor (P7)

```
need = type.runway × wings.runway × engines.runway
       × (1 + 0.06 × elevationFeet / 1000)
       × (1.15 if airport.hot else 1)
available = airport.baseRunway(at calendar date) + playerExtensions
ratio = available / need
runwayFactor = 1            if ratio ≥ 1
             = ratio        if 0.7 ≤ ratio < 1     (takes off lighter)
             = unusable     if ratio < 0.7
```

- Only take-off is checked (landing is a simplification).
- `hot` is a data flag for lowland tropical and desert airports with average summer highs over about 30 °C. Highland airports such as Johannesburg and Nairobi are not hot.
- **Runway +500 m** (city level 2→3) adds 500 m to `playerExtensions`. Dated upgrades change `baseRunway`; extensions stay on top (Spec section 7).

### 4.3 The 60-minute band (twins, all of Era 3)

```
bandKm = designCruise × 1.0 h (+0.25 h near a Direction finder of yours, within 1,500 km of it)
```

For a twin, every 25-km sample along the leg must be within `bandKm` of at least one **usable diversion point**: any open landplane airport on the map (curated, regional or refuel-only) or an Ocean weather ship of yours. A leg that breaks the band is drawn red where it leaves the band, with the gap in minutes. Four-engine types ignore the band.

**Diversion fields** (decided 14 Dec 2026). Diversion points include airports the player never sees: a data layer of landplane fields that are never drawn, named or tappable and serve only this rule. Until S3.1 dates them, it is every OurAirports large and medium airport in the built region [U]; S3.1's timetable pass removes fields that did not exist in 1946–57. With only the curated airports, about 55 city pairs in Dakota range failed the band over land alone (New York–Chicago, New York–Toronto, Vienna–Zurich among them), which DC-3s flew daily; with the layer, they pass and New York–Bermuda, Gander–Shannon and Keflavik–Prestwick still break (Opus check, 14 Dec 2026). The band check uses a spatial index over the fields, so 4.5 item 9's budget holds.

**Words** (decided 14 Dec 2026). The rule is about airports, not land, as the real 1953 rule was ([ETOPS](https://en.wikipedia.org/wiki/ETOPS) [V]). The player never sees "band" or "from land". Cards and the pen say it as one phrase: "More than 1 h from an airport" with the worst figure, which is the flying time from the leg's farthest point to its nearest diversion point, so it is always over 1 h (New York–Bermuda for a stock Dakota: 124.3 min, read as "2 h 5 min from an airport", rounded up like every gap so it never reads better than it is; corrected 15 Dec 2026, the earlier example read "1 h 4 min"). A card gives the figure as its reason ("2 h 5 min from an airport at its farthest") and the rule with the fix in the player's own plane's words, once: "Two-engine planes like your Dakota must stay within 1 h of an airport. A four-engine plane can fly this." (Wording changed 15 Dec 2026, so the card answers G1's question "why can't the Dakota reach Bermuda?" by itself.) Chips and the pen give the figure alone ("Bermuda · 2 h 5 min from an airport"). The map never puts it into words: such a city gets the broken ring of 16.2.

### 4.4 The range ring on the globe

For the selected plane at the selected airport: for each of 72 bearings, compute the distance at which `effectiveRange` (with the wind sampled along that bearing) runs out. Join the points. For twins, also draw the 60-minute band as a shaded corridor around usable diversion points. Recomputed only when the plane, design, airport or date changes. The ring's distance on a bearing is where d = still-air range × (cruise + tailwind of a leg of length d on that bearing) ÷ cruise, found by bisection. Because the wind steps at each cell edge, the equation can have no exact solution on a bearing; the result is then a distance where the range still reaches and has run out 1 m further. Bearings are 0°, 5° … 355° from north. The search runs from 0 to R × (V + the strongest wind in the grid) ÷ V. A bearing can have more than one answer, up to about 4 km apart; the one the search finds is used. A uniform headwind of V or more gives 0. (Decided 30 Nov 2026.)

### 4.5 The charted map

Decided 30 Nov 2026 (GDD, Reach is the map; Development Plan S1.6a). **You see only what your airline can reach, or almost reach.**

1. **Reached cities:** the start city, every stop of every route you've opened, and every charter destination you've flown. A city stays reached even if its route is edited or paused. Stored in the save.
2. **The reach set:** the specs of every plane in the fleet, at today's date. (Saved designs left it 24 Dec 2026: they charted cities for free. Cities already charted stay charted.)
3. **Charted:** an airport (curated or regional town) is charted when, from at least one reached city, at least one spec in the reach set flies the leg outbound with margin ≥ 0 (4.1), the runway factor allows it (4.2) and, for twins, the band is unbroken (4.3). Reached cities are charted. **Charting is permanent:** a later date, a sold plane or an edited route never un-charts a city.
4. **Just beyond:** not charted, and from some reached city the best spec has an outbound margin from −25% to 0 [tune] or is blocked only by the band. Recomputed, never stored. Its gap is the smallest over reached cities and specs (+340 km, or the band). **A km gap beats the band:** if a city is out of range from one reached city and band-blocked from another, it shows the km gap, because a number is something the player can act on; the band shows only when no km gap exists, as the broken ring of 16.2, never as a word (4.3, changed 14 Dec 2026). A twin leg that is both short and out of the band shows the km gap. (Decided 2 Dec 2026, at S1.6a.)
5. **Uncharted:** everything else. Never drawn, named or tappable (16.2), but every rule still uses it: demand, feeders, the band's diversion fields and history's airline see the whole world.
6. **When it grows:** inside `Engine.apply` (buy a plane, open or edit a route, fly a charter, buy a city option that changes range or runway) and at calendar breakpoints in `Engine.advance` (a type or part arrives, a dated runway changes). Each change emits one `charted` event listing the new cities, nearest first: measured from the route's first stop for a route, and from the nearest reached city for a plane. The same state gives the same set, watched or away. After a new game or a load the shell calls `Engine.charting` once, which only adds, so the starting plane's reach is charted before the first command. *Built at S1.6a (2 Dec 2026): save a design, buy a plane, open a route. Calendar breakpoints wait for M3; charters and city options wait for M4 (`later.md`).*
7. **Preview:** `Engine.preview` returns what a command would chart. While planning, the selected airport counts as reached for the preview; while drawing or editing a line (16.3 items 3 and 5), so do its stops and the city the pen last snapped to. So with New York–Gander drawn, Shannon shows from Gander and the end bar can reach it; Shannon is charted when the route opens. (Changed 1 Dec 2026: lines are built by lifting, not in one drag.) The same "counts as reached" input applies to a buy preview, so the workshop shows what the parts on screen would chart from the airport selected on the globe. (Decided 2 Dec 2026, at S1.6a.)
8. **Outside play:** the start picker shows the seven starts and nothing else. A heritage challenge charts its own scenario network when it starts.
9. **Cost:** legs are first filtered by great-circle distance against the longest possible reach (range × (V + the strongest wind in the grid) ÷ V); only survivors get the full check. 30 reached cities × 10 specs × 3,000 airports recompute in ≤ 20 ms [tune] for a mix of specs (release, Linux CI). The stress case of 10 distinct twin specs, where the band check runs for every leg, has ≤ 40 ms [tune]. First Linux CI numbers: 12.4 ms and 23.8 ms. (Decided 2 Dec 2026, at S1.6a.)

---

## 5. Routes

### 5.1 Shape

- A route is an ordered list of 2–6 stops (`maxStops` is a playtest setting chosen when a game starts and stored with it: 2 for the "pairs" test, 6 for the "lines" test; gate G1). A route can't visit the same city twice.
- Planes fly the stops in order and back (A→B→C→B→A), then repeat.
- One or more planes are assigned to a route. Planes on a route can be different designs; the route works only if every assigned plane can fly every leg.

### 5.2 Timing [tune]

```
blockTime(leg, direction) = distance / groundSpeed + 0.3 fh   (taxi, climb, approach)
groundTime(stop) = 0.5 fh at every stop, ends included (0.25 fh with Engineering "Fuel farm" at that stop)
rotation = Σ blockTime over all legs both ways + Σ groundTime over every landing
departuresPerFh(route) = planes / rotation, per direction, per leg
```

Within a block the plane moves evenly along the great circle, taxi and climb included, and waits at each stop for its ground time. Only the picture depends on this. (Decided 29 Nov 2026.)

### 5.3 City flight capacity

Each city allows a number of departures per game day by all your routes: `6 + 3 × level` [tune], ×1.5 with Terminal. If routes through a city need more, the route card says so before you commit and the extra planes can't be added. This is what makes Terminal a real choice.

### 5.4 Pausing

- A route can be paused by the player, or paused automatically by the cash floor (section 7.4). A paused route's planes stay on the ground at their home city, costing nothing.
- Resuming is one tap. Nothing is ever sold or removed.

---

## 6. Demand, passengers and fares

### 6.1 Yearly demand of a city pair

```
D(i,j,year) = K
            × sqrt(P_i × P_j)                       city size (P = demand population, 6.2)
            × distance^-0.8                          distance
            × airShare(surfaceLink, distance)        what you compete with
            × (2 if surfaceLink == none else 1)      saving days
            × world(year)                            1.0 in 1946 → 5.0 in 1957
            + tourism and identity terms (6.3)
```

- `K` = 8,000, with populations in millions [tune].
- `airShare`: fastRail rises linearly from 0 at 0 km to 1 at 800 km; slow from 0 at 0 km to 1 at 400 km; none = 1.
- A `slow` link gets no fare or demand boost; only `none` does. (Decided 27 Nov 2026; the sheet's "slow counts as half of none" is retired.)
- `world(year)` is a table in the era file, interpolated within the year.
- Demand is the same in both directions.
- Refuel-only (R) airports have `P = 0`.

### 6.2 Demand population

```
P = population1950 × levelMultiplier(level) + catchment
levelMultiplier = 1.0, 1.15, 1.3, 1.45, 1.6, 1.8 for levels 1–6   [model value]
catchment (if Catchment chosen) = Σ population of regional towns within 150 km × 0.5   [tune]
```

### 6.3 Extra demand from identities [tune]

- **Holiday trade:** each of your 3 biggest cities gets an extra pair demand to this city equal to 30% of their base pair demand.
- **Grand hotel:** every city you serve gets an extra 20% of its base pair demand to this city.
- **Feeder:** a virtual pair from the nearest unserved regional town (by population) into the city, whose passengers only connect onward (they count as transfer passengers).
- **Free port:** cargo and mail demand (6.7).

### 6.4 Your share of a pair

If history's airline doesn't serve the pair: you get all of it. Otherwise:

```
base  = 0.70 if your first flight on the pair came before the rival's opening date, else 0.40
speed = clamp(0.10 × (rivalTripTime / yourTripTime − 1), −0.10, +0.10)
comfort = clamp(0.03 × (yourComfort − rivalComfort), −0.09, +0.09)
frequency = clamp(0.05 × log2(yourDeparturesPerDay / rivalDeparturesPerDay), −0.10, +0.10)
stops = −0.04 × (yourStops − rivalStops)
standing = +0.02 × standing stars (max +0.10)
share = clamp(base + speed + comfort + frequency + stops + standing, 0.15, 0.85)
```

Trip time includes ground time at intermediate stops and, for transfers, the connection time (1 fh, 0.5 fh with a Lounge).

**Pooling** (after milestone B16, per pair, by choice): share fixed at 0.50, and the pair's total demand ×1.1 because the combined timetable is better [tune].

### 6.5 Comfort

Per trip: +2 if pressurized; +2 with sleeper berths if any leg is over 8 fh; −1 per intermediate stop (0 at a stop with a Canteen); −1 tourist class. Comfort only moves share.

### 6.6 Filling seats

Each fh, for each leg and direction, seats offered = Σ over planes on the route of seats × departuresPerFh. Usable seats = 85% of that (the load factor cap). Passengers from your share of each pair are routed and loaded in this order:

1. **Nonstop** on a route that flies the pair directly.
2. **Same route through stops** (staying on board): at 90% of demand.
3. **One transfer** at a city where two of your routes meet, if the path is under 35% longer than the great circle: at 70% of demand (85% if the transfer city has a Lounge).
4. **Two transfers**, only if one of them is at a designated hub, same detour limit: at 50% of demand.

Within each step, pairs are loaded largest first. A passenger who doesn't fit is lost, not queued. This matches the Python network model (Findings doc, section 3), which is the reference for the parity tests.

### 6.7 Cargo and mail (light)

- Each pair also has a cargo-and-mail demand in tonnes per year: `0.02 t × passenger demand` [tune], ×2 if either end is a Free port with Bonded warehouses.
- Carried only by Freighter or Combi cabins, or in a small belly hold: every passenger plane carries 0.5 t per leg of mail [tune].
- Fare per tonne-km is [tune], set in S2.0; Mail exchange raises mail fares through that city by 30%.
- Cargo exists so Free port, Combi, Freighter and special loads mean something. It is never a separate job list.

### 6.8 Fares

```
fare(pair) = base + rate × (landKm + 1.7 × waterKm)        if surfaceLink != none
           = (base + rate × distance) × 1.7                if surfaceLink == none
```

- `base` = $25, `rate` = $0.07 per km [tune].
- Tourist class ×0.8.
- Through and transfer passengers pay the fare of their own pair (the great-circle distance), split across the legs they fly in proportion to leg distance.
- **Hotel** (Hospitality tier 2): passengers who stop or connect there pay a stopover fare of 5% extra [tune], credited to that city.
- **Duty-free shop:** +$2 per transfer passenger at that city [tune].
- **Oceanic control:** a fee per flight (yours or the rival's) whose leg passes within 1,500 km of the city over water [tune].

---

## 7. Money

### 7.1 Costs

Per route, per fh: Σ planes × (fuel + crew per fh of their design) + Σ landings per fh × landing fee. Landing fee = ($40 + $1 per seat) × (1 + 0.1 × city level) [tune]. Repair shed: −15% running cost for planes based there [tune]. Fuel farm: −20% fuel for legs departing there [tune].

### 7.2 Profit display

Each route line is drawn in one of three ink roles by profit per fh: losing, near zero, earning (Era 3: coral, sand, teal; each era's theme sets its own colours, Design Language 4.2), with a small icon as well as color so it reads without color vision. Tapping shows the breakdown: passengers by pair, load per leg, revenue, costs.

### 7.3 Prices [tune]

| Purchase | Starting price |
| --- | --- |
| Level 1→2 choice | $40,000 |
| Level 2→3 choice | $120,000 |
| Identity (level 3→4) | $250,000 |
| Identity tier 1 / 2 / 3 | $400,000 / $800,000 / $1,600,000 |
| Hub terminal | $500,000 |
| Repaint | $5,000 per plane |
| Pride projects | $2,000,000+ |

### 7.4 The cash floor

- Cash can never go below zero.
- When integration shows cash reaching zero inside a segment, the simulation stops at that moment, pauses the route with the worst profit per fh, and continues. It repeats until total profit per fh is zero or positive.
- The morning edition lists paused routes with a "Resume" button. Resuming when the cash rate is still negative is allowed: the floor simply catches it again.
- Purchases that would take cash below zero are not offered.

---

## 8. History's airline (the rival)

- **Data per start:** a list of dated route openings: stops, plane type, departures per day, and optionally a closing date. The same list draws the heritage ghost.
- **Behaviour:** on each opening date the route starts and the morning edition reports it. It never changes because of anything you do.
- **Its service values** (trip time, comfort, frequency, stops) come from the data, for the share formula (6.4).
- **On the globe:** its routes are thin dashed lines in a muted color; its planes are small silhouettes. It is visible, never in the way.
- **Its name:** an invented period airline per region ("Southern Cross Airways" for Sydney), in the era file.

---

## 9. Cities

### 9.1 Levels [tune]

A city's level rises from passengers passing through it this era (starting, ending, or connecting there; through passengers who stay on board don't count).

| Level | Cumulative passengers through the city |
| --- | --- |
| 2 | 3,000 |
| 3 | 12,000 |
| 4 | 40,000 |
| 5 | 100,000 |
| 6 | 220,000 |

At New York–Montreal with one Dakota (about 6 passengers per fh at each end), level 2 arrives after about 8 real hours: the first level-up shows up in the second or third check-in, not the first session. The bots tune these.

- Reaching a level creates a **pending choice**. Pending choices never expire; the level's passive part (the population multiplier) applies at once, the chosen option applies when bought.
- Choices cost money (7.3). If you can't afford it yet, the card says how long your current profit takes to pay for it.

### 9.2 Which identities a city is offered

Each airport row has trait scores from data: `islandOrRemote`, `bigCityPort`, `wartimeBase`, `industrial`, `tourism` (0–3 each). Each trait adds its score to the two identities it offers (Spec 2.2). The two identities with the highest totals are offered; ties break in the order Ocean control, Hospitality, Free port, Engineering. The offer is shown on the airport card from level 1, so the player can plan.

### 9.3 Effects of every option

All option effects are rule modifiers looked up by the formulas above: Catchment (6.2), Terminal (5.3), Feeder (6.3), Runway (4.2), Canteen (6.5), Lounge (6.4, 6.6), Hotel (6.8), Holiday trade and Grand hotel (6.3), Hotel school (copies tier-1 effects), Duty-free and Customs-free (6.8; Customs-free adds +0.05 share on pairs that connect there), Bonded warehouses, Mail exchange, Free zone, Trade fair (6.7, 10.2), Repair shed and Fuel farm (5.2, 7.1), Overhaul base and Conversion line (3.3), Design works and Test field (3.2, 11.4), Radio station and Direction finder (4.1, 4.3), Weather office and Pressure-pattern flying (2.4), Oceanic control (6.8), Ocean weather ship (4.3). Each modifier has one test.

---

## 10. Charters

### 10.1 The board

- Holds 5 charters (7 after milestone F3). Event charters sit on a separate row and don't use slots.
- A new charter arrives every 4 real hours [tune] while there's a free slot. Arrival times come from the seed, so they're the same whether you're watching or away.
- Nothing on the board expires.

### 10.2 Types

| Type | How it's generated | Pay [tune] | What it opens |
| --- | --- | --- | --- |
| **Pioneer** | An unserved charted curated city (4.5), preferring cities near a history marker | 1.5 × your fleet's median profit per fh × the charter's flight hours | Reveals the city's exact demand; stamps your "first there" date (share 70% if before history's airline); keepsake. You can always open a city directly with a scheduled route without one |
| **Special load** | A load with a constraint your current fleet can't quite meet: a short runway with long range, a freighter cabin, a high airport. 3× more often from a city with Trade fair | 2 × median profit per fh × hours | A design puzzle and money |
| **Event** | Appears on its date (10.4) | 1.5 × median profit per fh × hours, plus a 3-month demand surge on that pair (×1.5) after it's flown | The surge, a keepsake, milestone F8 |

Before a city is served or pioneered, its demand shows as a band (low, medium, high) instead of a number.

### 10.3 Flying a charter

Three taps: the charter, a plane (eligible planes are listed with their margin), Fly. The plane leaves its route, flies out and back, and returns to its route by itself. The route keeps flying with its other planes; if it was the only plane, the route waits at no cost.

### 10.4 Event charter list (first draft, all *(verify)* dates)

| Event | Where | When | Natural start |
| --- | --- | --- | --- |
| Winter Olympics | St. Moritz (via Zurich) | 30 Jan–8 Feb 1948 | Amsterdam |
| Summer Olympics | London | 29 Jul–14 Aug 1948 | Amsterdam, New York |
| British Empire Games | Auckland | Feb 1950 | Sydney |
| Holy Year pilgrimages | Rome | 1950 | Any |
| FIFA World Cup | Rio de Janeiro | 24 Jun–16 Jul 1950 | Buenos Aires |
| Pan American Games | Buenos Aires | Feb–Mar 1951 | Buenos Aires, New York |
| Asian Games | New Delhi | Mar 1951 | Bangkok |
| Festival of Britain | London | May–Sep 1951 | Any |
| Winter Olympics | Oslo | 14–25 Feb 1952 | Amsterdam, Reykjavík |
| Summer Olympics | Helsinki | 19 Jul–3 Aug 1952 | Amsterdam |
| Coronation | London | 2 Jun 1953 | Any |
| Asian Games | Manila | May 1954 | Bangkok |
| FIFA World Cup | Switzerland (via Zurich) | 16 Jun–4 Jul 1954 | Amsterdam |
| British Empire and Commonwealth Games | Vancouver | Jul–Aug 1954 | New York, Sydney |
| Pan American Games | Mexico City | Mar 1955 | New York |
| Winter Olympics | Cortina (via Milan) | 26 Jan–5 Feb 1956 | Amsterdam |
| Equestrian Olympics | Stockholm | Jun 1956 | Amsterdam, Reykjavík |
| Summer Olympics | Melbourne | 22 Nov–8 Dec 1956 | Sydney |
| **Hajj** (every year) | Jeddah | Date from the Islamic calendar, about 11 days earlier each year | Cairo, Tehran, Karachi |

All are sporting, cultural or religious gatherings, none political. Each pair runs from the start's nearest big gateway that the player serves.

---

## 11. Calendar and era pacing

### 11.1 The calendar's speed

```
worldRate  = 1 game year / 2,880 fh
growthRate = (passengers carried per fh) / threshold(year)      game years per fh
rate = min(worldRate, growthRate)
threshold(year) = baseThreshold(year) × startScale
startScale = max(1, startNetworkSeatsPerFh / freshStartSeatsPerFh)
```

- `baseThreshold(year)` is passengers per game year, a table in the era file, set by the bots [tune], rising each year so a player who stops growing slows down.
- `startNetworkSeatsPerFh` is measured once, when the era begins. A fresh start has `startScale = 1`.

### 11.2 Dated content

The era file lists every dated item: plane types, parts, runway upgrades, airport openings (Moscow 1956), history-airline routes, events, history milestones. Each appears when `c` reaches its date and then waits. Everything dated that changes play is listed in "Coming next" and on the relevant card from the start of the era.

### 11.3 While you're away

**Stop dates** are the history milestone dates (section A of the Milestones doc) and the plane-type unlock dates. While the app is in the background, the calendar advances at its normal rate **up to the next stop date** after where it was when you left, then holds there. Routes keep flying and earning; only the calendar waits. When you return, the calendar resumes its normal rate.

### 11.4 Test field

Engineering tier 3 "Test field" lets the player buy the next plane type that hasn't arrived yet, once per type, at 1.5× price [tune].

### 11.5 Era goals and the era-end card

| Goal | Test |
| --- | --- |
| C3 Two continents | A route with stops on two continents carries passengers |
| E2 Identity | Any city has chosen an identity |
| C9 Every ocean | For each of the Atlantic, Pacific and Indian oceans, a four-engine route with a leg having 1,000+ km over that ocean |
| A16 Nonstop Atlantic both ways | A route with exactly two stops, one in North America and one in Europe, whose leg works in both directions |
| A18 Beat the liners | In a completed game year, your passengers on legs crossing the North Atlantic exceed the liner curve (11.6) |

The card appears when `c ≥ December 1957` and 3 goals are done. In the first edition it offers the era front page, the timelapse, and "Keep flying in 1957".

### 11.6 The liner curve

The era file holds the ships' Atlantic passengers per game year, in game units. It's tuned (by the bots) so that a strong player can pass it around 1955–57 and history's airline alone would pass it in 1957, matching the real crossover. Each January the morning edition prints "Air vs sea" with both numbers.

---

## 12. Milestones engine

- Every milestone is a **condition on the state** (a pure function), checked after each breakpoint that could change it.
- When true, it's earned once: its rewards are granted and an event is emitted with the calendar date.
- **History milestones (A)** compare that date with the real date: earlier = gold keepsake and "World first"; later = standard keepsake and "History did it in 1954".
- **Lifetime firsts** check the airline's lifetime record first; if already held, they show as earned and grant nothing new.
- **Display:** the hangar shows the next 3 per category, ranked by a progress fraction each condition reports (0–1).

---

## 13. The morning edition

- **Opens** when the app comes to the foreground after 1 real hour or more since it was last open.
- **Headline:** the highest-priority event since then: era goal > history milestone > city reaches identity tier 3 > new plane type > other milestone > level-up waiting > record month > route paused > history's airline opens a route > calendar reaches a year.
- **Three items:** money earned since last time; the busiest route; then the next two highest events not used as the headline.
- **One prompt:** the single most valuable waiting decision: the oldest pending city choice, else a newly affordable plane type, else a pioneer charter.
- **Coming next:** the nearest future dated item from 11.2.
- **Text** comes from templates with slots ("{city} has grown. Choose: {optionA} or {optionB}."). Templates live in the era file so each era has its own voice.
- Dismissed with one swipe. Shareable as an image.

---

## 14. The first session (Era 3, New York)

What the player does, what the game shows, and what it teaches. Times are real time from launch.

| Time | What happens | It teaches |
| --- | --- | --- |
| 0:00 | Globe in mid-century style, seven start cities glowing and nothing else charted (4.5). One card: pick a start. | The globe is the interface |
| 0:30 | The first-arrival dive (16.5) into LaGuardia, 1946: a surplus Dakota in olive drab, already named, lands on the plan. Then back out to the globe with New York selected. One line on the card: "Tap a lit city to fly there." | Ownership from minute one |
| 0:45 | Player taps Montreal, lit from New York (16.3 item 6; dragging works too). The line draws itself and the route card shows range, trip time and expected profit; "Fly". | Show the consequence before the commitment |
| ~3:00 | The Dakota lands in Montreal (about 2.3 fh); cash ticks up with a sound. | Respond to everything |
| 3:30 | A pioneer charter appears for Bermuda. The Dakota's ring reaches it, but the 60-minute band leaves a red gap over open water. The card shows the surplus Skymaster ($297,000) and a bar filling toward it. | The engine rule, without a tutorial |
| 5:00 | (Lines setting) with a line up, the light moves on to its last stop, and a hint says "Tap a lit city to go on." | Stops are a decision |
| ~60:00 | (Usually a second session) the Skymaster is affordable. The workshop opens on purchase; the Skymaster charts Gander. With New York–Gander drawn, the light moves to Gander and Shannon shows just beyond; tapping it draws the leg (4.5 item 7, 16.3 item 6). Shannon → Gander falls short westbound into the westerlies; the gap shows in km. | Wind shapes range |
| +2 min | Player fits extra tanks; the ring stretches; the route New York–Gander–Shannon–London works both ways. Front page teaser: "Coming next: Idlewild opens, July 1948." | The "aha" and something to look forward to |

Each start has its own data for steps 3–4: its first good route and its first "just beyond" gap (Cairo: Athens, then the desert to Baghdad; Reykjavík: its Skymaster's Atlantic line, then Narsarsuaq; Sydney: Melbourne, then the Tasman).

---

## 15. Heritage challenges

### 15.1 How a challenge plays

- A challenge is a **planning puzzle with a fixed scenario**: a map subset, a frozen date, a budget, a fleet or a shopping list, and a target network.
- The player builds routes and designs, then taps **Run a month**. The simulation computes one game month of operations instantly (the same code as the main game), and the result card shows the stars.
- No waiting: challenges are where the game is fast, because they're puzzles, not your airline. Run as often as you like; the best result counts.
- Results are deterministic, so the global board is fair.

### 15.2 The three Era 3 challenges

| Challenge | Scenario | ★ Coverage | ★ Budget | ★ Beat history |
| --- | --- | --- | --- | --- |
| **The airlift, 1948** | Bases at Frankfurt-area fields and Hamburg-area fields; Berlin's three fields with landing slots per hour; Skymasters and Dakotas; cargo only | Deliver the minimum daily tonnage the city needs *(verify the figure)* | Within the budget | More than 12,900 t on the best day (the real peak, 16 Apr 1949) |
| **Crossroads, 1950** | New York, Gander, Goose Bay, Shannon, Prestwick, London; $3M; Skymasters and Connies | Daily New York–London service both ways | At a profit | One fewer stop at the same cost |
| **The Kangaroo road, 1947** | London to Sydney on the real road's airports; Connies and Skymasters; a fixed budget | One-ticket service London–Sydney both ways | Within the budget | Fewer stops than the real 1947 through service *(verify the stop list)* |

---

## 16. Screens

| Screen | What it is |
| --- | --- |
| **Globe** (home) | The whole interface: charted airports (4.5), routes (colored by profit), planes, range ring and band while planning, history's airline faintly, history markers, the date stamp. What is drawn and named depends on what you're doing (16.2). Night and the light layer (16.7) |
| **Bottom card** | One at a time: airport, route (planning and live), plane, charter board, level-up choice, purchase, paused routes. With nothing selected, a slim airline strip (cash, date). Swipe an airport card or the strip to fly between your cities (16.4). Cards are glass on iOS 26 and a material before (Design Language 5.1); a card about a plane shows its side-on portrait |
| **Airport view** | The globe's deepest zoom: the airport's field plan in the top half, its airport card below. Opened by the card's "Go to {city}" button (16.5) |
| **Workshop** | Design a plane: four slots, the ring and the numbers updating live; start from the stock type or a plane you own. A tall card over the globe; the plane's side-on portrait and planform update with every part (Design Language 7.6) |
| **Hangar** | Fleet, liveries, keepsake wall, airline charter with titles, next 3 milestones per category |
| **Morning edition** | Full screen on return; one swipe to dismiss |
| **Front page** | Big moments and the era end |
| **Start picker** | The seven starts with difficulty and a one-line identity; nothing else is drawn (4.5) |
| **Challenges** | List, scenario map, result card |
| **Settings** | Sound, haptics, reduce motion, airport arrivals (First time / Every time, 16.5), data credits |

**Accessibility:** cards support Dynamic Type; every airport, route and plane has a VoiceOver label and a list fallback for the globe; profit uses icon plus color; Reduce Motion replaces camera flights with fades and turns off the globe's coast (16.1). The list fallback is ordered like the card swipe: what needs you first (16.4). Under Reduce Motion the airport view always fades in, whatever the arrivals setting; inside, VoiceOver reads the field plan as a list of runways, buildings and planes (16.5).

### 16.1 The globe under your finger

Decided 27 Nov 2026 (Development Plan S0.5); phone-tuned 28 Nov 2026. **The place you touch stays under your finger, and north stays up.** The globe should feel like a ball under your thumb, not like a map that slides at its own speed.

| Gesture | What it does |
| --- | --- |
| One-finger drag | Turns the globe so the place under your finger stays under it (1) |
| Lift while moving | The globe coasts and slows like an iOS scroll view (5) |
| Touch while it coasts or zooms | Stops it at once and grabs |
| Pinch | Zooms about the point between your fingers (3); moving both fingers also turns the globe, as a drag does. A finger landing or lifting restarts the pinch scale, so it never jumps (4) |
| Double-tap | Zooms in ×2 about the tap (6) |
| Two-finger tap | Zooms out ×2 about the point between the fingers (6); ignored if those touches already pinched or dragged |
| Twist, tilt | Nothing. North stays up and the globe is never tilted |
| Drag from the selected airport | Draws a route instead of turning the globe (9; from S1.5) |

*Cut 28 Nov 2026:* double-tap, hold and slide (one-finger zoom). It was built and failed the phone test: hard to find and use, even for its designer, and a quick tap followed by a downward drag could zoom out by mistake.

1. **Grab.** Each touch update moves the camera so the place under the previous finger position goes to the new one. Touch steps longer than 2 pt [tune] are split into 2 pt steps. In unit-disc coordinates (offset from the screen middle ÷ (globe radius × zoom), y up), for the place (φ, λ) under the finger and the camera centre (φ0, λ0), with Δ = λ − λ0 and depth d = sin φ sin φ0 + cos φ cos φ0 cos Δ:
   ```
   J = ∂(x, y)/∂(φ0, λ0) = | 0      −cos φ cos Δ          |
                           | −d     −cos φ sin φ0 sin Δ   |
   μ² = max(0, σc² − smallest eigenvalue of JᵀJ)          σc = 0.25 [tune]
   cameraStep = (JᵀJ + μ²·I)⁻¹ · Jᵀ · fingerStep
   ```
   Then clamp φ0 to ±90° and wrap λ0 to [−180°, 180°). Where J is well conditioned (most of the visible globe), μ = 0 and the place stays exactly under the finger. Where it isn't (near the rim, and places near a pole being dragged sideways), the camera turns no faster than 1/σc and the finger slips a little; the globe never jumps or freezes.
   **Second solve.** One solve is only a straight-line estimate, so where a step needs no damping a second solve aims at the same point again (it cut the golden drag error from 0.862 pt to 0.0024 pt). Damped steps get no second solve. A step's whole turn is capped at its finger travel in globe radii (zoom included) ÷ σc radians, in the same direction.
   **A vertical drag never stalls.** Wherever the grab has to slip (damped near the rim and poles, or the finger is past the rim), latitude turns at least as far as the finger moves up or down: one radian per globe radius × zoom of finger travel (on the iPhone 13, 100 pt is about 31° at zoom 1 and 3.1° at zoom 10), in the finger's direction (down brings north into view), stopping at ±90°. It is a minimum, not an extra turn, and it does not apply to zoom corrections (3). So with room on screen, a vertical drag always reaches the pole. (Decided 28 Nov 2026: on the phone the globe locked short of the pole.)
   **Why north stays up:** winds, "westbound", the era maps and the date stamp all read north-up, and map apps change heading only when you twist. **The cost:** with north fixed, a place near a pole can't follow a long sideways drag (its parallel is narrow on screen), so the finger slips there. That is the honest price of north-up, and the damping keeps it smooth. A free trackball (Shoemake's arcball, Bell's) avoids the slip but rolls north away; rejected.
2. **Off the globe.** A touch outside the disc grabs the nearest point of the rim (radius 0.999 of the disc). The same holds for where the finger moves to: moving further out does not move the grab point, and a vertical move off the globe tilts the globe as in item 1. (28 Nov 2026.)
3. **Zoom about a point.** Zoom stays 1–10 [tune] (under gestures; only the first-arrival dive into an airport goes past 10, 16.5). Zoom 10 is 3.4 km per pt on the iPhone 13, about 1,330 km across the screen (16.6). (Raised from 8, decided 28 Nov 2026.) When it changes, the place that was under the pinch midpoint (or the tap) is moved back under it with the grab step. Because the grab works in screen points, a drag turns the globe less per point the closer you zoom in; there is no separate sensitivity setting.
4. **Fingers landing or lifting.** When the number of touches changes, the grab restarts from the new touch point (the midpoint, for two fingers) without moving the globe, so a second finger never makes it jump. A pinch also restarts its scale whenever the number of fingers changes, so a finger landing or lifting never zooms. (28 Nov 2026.)
5. **Coast.** The shell keeps the last camera states with their touch timestamps. On lift (the last sample), the coast's angular velocity ω = camera change over the last 80 ms [tune] ÷ the real time of that stretch. The stretch runs from the newest sample at least 80 ms older than the last one (about 83 ms at 60 Hz), or from the first sample if the gesture was shorter; the divisor is the real time between them. iOS recognises a drag only after the finger has moved some way, so the shell notes when the movement really began: the last moment the finger was within 1 pt [tune] of where it landed. A flick is timed from there, so resting your thumb and then flicking still coasts. Longitude change is added up sample by sample, each the short way round, so crossing the antimeridian, or turning more than 180° in the stretch, keeps its direction. A finger that rested for 80 ms or more gives ω = 0; a shorter rest lowers it. Fewer than two samples, or no time between them: no coast. A gesture that had two fingers does not coast: zooming about the fingers moves the centre, and two fingers rarely lift together (decided 28 Nov 2026). Its speed at the screen middle is s = globe radius × zoom × √(ω_φ² + (cos φ0 · ω_λ)²). No coast if s < 100 pt/s [tune]; s is capped at 4,000 pt/s [tune], scaling both parts of ω together so the direction is kept. ω decays by 0.998 per millisecond, the default deceleration of an iOS scroll view [V], in closed form (`ω(t) = ω₀ · 0.998^t_ms`, turn so far = ω₀ · (1 − 0.998^t_ms) ÷ (1000 · −ln 0.998) s), so one long step equals many short ones; if it never ended, the total turn would be ω₀ × 0.4995 s. The end time is worked out once, at lift, from the speed s₀ and cos φ0 at lift: the coast ends when s falls below 20 pt/s [tune] (raised from 10, decided 28 Nov 2026), so the total turn is ω₀ × 0.4995 s × (1 − 20 ÷ s₀). The end is not rechecked each frame, so a sideways coast at a pole is not cut short. At ±90° the latitude part stops and the longitude part carries on. JBGeo reads no clock: the shell passes elapsed seconds each frame.
6. **Double-tap and two-finger-tap zoom** animate over 0.3 s [tune], zooming about the tap or the point between the fingers (3). The easing is a cubic ease-out applied to the zoom on a log scale, so ×2 is about ×1.83 halfway. A zoom shortened by the limit (6 to 10, say) still takes 0.3 s. Any touch stops it where it is. (Easing details decided 28 Nov 2026.)
7. **Taps never wait.** A single tap (selecting an airport, from S0.4) is not delayed to see whether a double-tap follows; a double-tap on an airport selects it and zooms. A touch that stops a coast or a zoom is not a tap and selects nothing. (Decided 29 Nov 2026.)
8. **Reduce Motion.** Drag and pinch still track the finger exactly: that is direct manipulation, not animation. The globe does not coast: it stops when you lift (Apple's own physics effects track the finger directly under Reduce Motion [V]). Double-tap and two-finger-tap zooms jump instead of animating. Camera flights fade (Accessibility, above).
9. **Routes vs turning (S1.5).** A drag that starts within 30 pt [tune] of the selected airport draws a route (more than Apple's 44 pt minimum target [V], because the thumb hides what it aims at; the code's `thumbStartRadiusPt` since S1.5b, recorded 1 Dec 2026); any other drag turns the globe. Only the selected airport is live, so a crowded coast at zoom 1 never blocks turning. While drawing, when the finger is within 44 pt [tune] of the globe's rim or the screen edge, the globe turns toward it at up to 60° per second [tune], so one thumb can draw New York–London from a whole-globe view. The airport under the finger is found with the same screen point ↔ place functions as the grab. A drag from the selected airport always draws one leg. Stops are added after the lift, with the line's handles (16.3 item 5). (Decided 1 Dec 2026.)

**Camera flights** are specified in 16.4.

**Sources:** grabbing the point under the pointer on an orthographic globe: [Jason Davies, Rotate the World](https://www.jasondavies.com/maps/rotate/), [d3-versor](https://github.com/d3/versor) [V]; trackballs and their rim problem: [Shoemake 1992](https://graphicsinterface.org/wp-content/uploads/gi1992-18.pdf), [Henriksen, Sporring & Hornbæk 2004](https://core.ac.uk/download/269088256.pdf) [V]; scroll-view deceleration 0.998 per ms and projection: [Apple, Designing Fluid Interfaces (WWDC18)](https://developer.apple.com/videos/play/wwdc2018/803/), [Schnorr](https://medium.com/ios-os-x-development/gestures-in-fluid-interfaces-on-intent-and-projection-36d158db7395) [V]; north-only-by-twist in map apps: [Google Earth help](https://developers.google.com/maps/documentation/earth/navigate-the-globe), [Cult of Mac on Apple Maps](https://www.cultofmac.com/how-to/how-to-use-one-handed-maps-mode-ios-11) [V] (those apps also zoom with one finger by double-tap, hold and slide; we built that and cut it, above); Reduce Motion: [App Store Connect, Reduced Motion criteria](https://developer.apple.com/help/app-store-connect/manage-app-accessibility/reduced-motion-evaluation-criteria), [Apple accessibility-dev list](https://lists.apple.com/archives/accessibility-dev/2017/Dec/msg00007.html) [V]; 44 pt targets: [Apple design tips](https://developer.apple.com/design/tips) [V]. The damped grab was checked in a quick simulation (27 Nov 2026): exact within 0.5 pt for grabs at the middle and halfway out to the sides at 0° and ±45° (grabs toward a pole or the rim slip more), no step over 1.7° per 2 pt near the poles. The [tune] values were set in the on-phone pass of S0.5 (28 Nov 2026): coast end 20 pt/s and zoom limit 10 changed; the others (100 and 4,000 pt/s, 80 ms, 0.3 s, σc 0.25, 2 pt steps) stayed.

### 16.2 What the globe draws

Decided 28 Nov 2026 (Development Plan S1.6). **The globe draws what you're doing, not everything that exists.** On an iPhone 13 at zoom 1, Europe's curated airports sit about 22 pt apart, so a 44 pt fingertip covers four and only a few names fit; from zoom 2–3 they are easy to tell apart.

| State | Full ink | Accent, named | Quiet (~25% [tune]) |
| --- | --- | --- | --- |
| Browsing (nothing selected) | Your cities and routes | Cities with a pending choice, paused route or waiting charter | Other charted cities; cities just beyond as open rings, named without a number (the gap depends on which plane flies from which city, so it is shown only while planning; changed 14 Dec 2026); history's airline dashed between cities you can see, hidden below zoom 1.5 unless a pair you serve is shared [tune] |
| Airport selected | It, its routes, the cities they reach | — | Other routes at 40% [tune] |
| Planning (a plane at the selected airport). **Measured from the line's last good stop**, not always the selected airport (item 7) | Cities the plane can fly to **and back** (4.1–4.3; changed 24 Dec 2026) | **Just beyond**: outbound margin from −25% to 0 [tune]; or outbound fine but the way back short; or blocked only by the band (4.3). Named with the km gap of the worse way ("+340 km"); at most 3 names, smallest gap first [tune]. A city blocked only by the band is a **broken ring** (an open ring with a notch), never named for it, and sorts after every km gap; its reason is on the card and the pen (4.3). The cap limits names, not rings: every just-beyond city keeps its ring and dot (decided 14 Dec 2026) | Other charted cities: drawn and tappable, never named. The selected airport's preview (4.5 item 7) may add cities not yet charted, drawn as dim light |

1. **Dots.** Only charted and just-beyond airports are drawn (4.5); uncharted ones have no dot. Every charted or just-beyond curated airport always has a dot: 4 pt from zoom 2, shrinking linearly to 2.5 pt at zoom 1 and below [tune] (ramp decided 4 Dec 2026, S1.6). A charted or just-beyond regional town is drawn only if it is at least 28 pt [tune] from every dot already drawn (curated first, then towns by population), so towns appear sooner over empty oceans than in crowded Europe. At wide zoom an airport's island may be too small to draw (16.6), so the dot is its only mark.
2. **Names.** Only charted and just-beyond airports are candidates (4.5). Candidates in order: the selected airport; the snap target while drawing (16.3); just beyond; your cities by passengers this year; the next history marker in view; gateways (G) by population; crossroads candidates (X); the rest by population; regional towns only from zoom 4 [tune]. Each tries four spots (right, left, above, below) and is placed if it overlaps no placed name, no higher-ranked dot, the card and the screen edge (4 pt padding [tune]). A spot sits 3 pt [tune] from the dot's edge: right and left centred on the dot vertically, above and below horizontally; a name never collides with its own dot (decided 4 Dec 2026, S1.6). At most 12 names on screen [tune]. Points within 15° of the rim get no name [tune]: 75° or more from the view's centre, measured on the globe. **Halo** (decided 14 Dec 2026): every name sits on a thin, soft halo of the colour under it (about 1.5 pt [tune], muted), so it reads over coastlines, routes and rings without the halo being noticed ([Esri, Polishing your halo](https://www.esri.com/arcgis-blog/products/arcgis-living-atlas/mapping/polishing-your-halo) [V]). Names still avoid dots, not lines; the halo is what keeps them legible over lines.
3. **Stillness.** While the camera moves faster than 20 pt/s at the screen middle [tune], names are only removed (when they collide or leave the screen), never added. Below that speed the layout reruns and new names fade in over 0.12 s [tune]. A placed name keeps its spot unless it collides, so names never jitter.
4. **Routes.** Lines that share a city fan apart by 2 pt [tune] over their first 20 pt, so a hub shows how many lines it has. The selected airport's routes draw bold.
5. **Pure.** The layout is a pure function in JBGeo of projected points, ranks, label sizes (measured by the shell) and keep-out rectangles: the same view always gives the same layout.
6. **The look says the meaning** (decided 14 Dec 2026). Until S6.1, the globe uses Design Language 4.2's Era 3 starting palette, not a grey box, and reach is shown the way Design Language 3.1 ranks it: while planning, cities in reach are the brightest lights, just-beyond cities are dimmer lights with the gap, everything else is a printed dot. No warning colour (coral) ever marks a city you can reach; coral is kept for the band's red stretch and losing routes. Found on the phone at S1.6: the grey box drew cities in reach in red and almost-reachable ones in blue, and read backwards.

7. **The light answers one question: where can this plane go next?** Decided 24 Dec 2026, after the S1.6c phone check: with New York–Halifax drawn, the ring and Gander's "+18 km" were still New York's.
   - **From where:** the line's last good stop (16.3 item 6). With no line, the selected airport. While a stop is dragged, the stop before it; while a leg is dragged onto a city, the stop at the leg's start. The ring, the lights and the km gaps all move together, in one 0.3 s fade [tune].
   - **Both ways:** a route needs every leg to work out and back (4.1), so a city lights only if both ways work, and its number is the worse way's gap. Outbound only, 44 of a stock Dakota's 568 lit legs (8%) and 70 of a stock Skymaster's 1,624 (4%) could not fly home, over the 61 built airports. New York–Gander read "+18 km" when the way back is 511 km short. Charting (4.5) still counts outbound only.

### 16.3 Picking

Decided 28 Nov 2026 (Development Plan S0.4, S1.6).

1. **Tap.** Candidates are the drawn airports within 30 pt of the touch [tune]. Score = screen distance ÷ weight, with weight 1.5 for your cities, cities in reach and just beyond, 1.0 for other charted cities [tune]. Uncharted cities are never candidates (4.5). The lowest score wins and is selected at once (16.1 item 7), or joins the line while planning (item 6). A tap with no candidate deselects.
2. **Also here.** If other candidates were within 30 pt, the airport card shows up to 3 of them as chips, best first. A chip selects that airport without moving the camera. A wrong first guess costs one tap.
3. **Drawing a route.** While drawing (16.1 item 9), the pick runs continuously under the finger with a 36 pt radius [tune]. The snapped city rings; a soft haptic marks each change of snap; its name and worst margin float 64 pt above the touch [tune] (below it near the top edge), because the finger hides what it touches. Lifting with no snap cancels. **Hovering never commits:** resting on a city, however long, only shows its chip. Only a lift changes the line. (Decided 1 Dec 2026; replaces S1.5c's 0.35 s pause that pinned a stop, research/line-gestures.md.)
4. **No clusters**, and an ambiguous tap never zooms. A double-tap still zooms (16.1).
5. **Editing a drawn line.** Decided 1 Dec 2026 (Development Plan S1.5d; evidence in research/line-gestures.md). No pause gesture: S1.5c's 0.35 s pin was dropped after the phone check. While the route card is up, each part of the line does one thing, and every change happens on lift:
   - **The tip** (the last stop): drag it to another city to change where the line ends (S1.5b).
   - **The end bar:** a stub that continues the line from the tip for 44 pt [tune] and ends in a crossbar, in the pen's light (Mini Metro's terminus), so its angle visibly comes from the line. It points along the last leg's tangent at the tip on screen. If that spot is off the globe, under the card or within 44 pt of the screen edge, it points from the tip toward the screen middle instead, shortened 2 pt at a time down to 34 pt (the stop radius plus 4) until it is free; failing that, there is no bar. Drag it to a city to add a stop after the tip. The leg from the tip follows the finger with the usual snap and chip. (Changed 1 Dec 2026 after the phone check: a detached bar turning in 45° steps read as a bug.)
   - **A leg:** touch the line within 22 pt [tune] and at least 44 pt [tune] from both of its stops. Drag it onto a city to put that city between the leg's two stops. While dragging, the leg bends through the finger, and the chip shows the worse of the two new legs.
   - **A stop other than the start:** drag it like the tip to move it to another city. Drop it on the stop next to it to take it out. On a two-stop line, the tip dropped on the start changes nothing and the card stays, as in S1.5b; the card's close button is how a line is thrown away. A drag from the start draws a fresh leg; lifted on a city it replaces the line, lifted on nothing it keeps the old line.
   - **Lifting anywhere else** (no snap, or a city already on the line that isn't a neighbour) changes nothing; the line springs back. No city twice (5.1): cities already on the line are never snap candidates, except a neighbour while dragging a stop.
   - **At `maxStops`** the end bar isn't drawn, and dragging a leg shows "A line holds {n} stops" on the chip; lifting changes nothing.
   - **The chip while editing** names the city under the finger and is worded from the legs that touch it, nothing else: the largest range gap among their directions; else an unusable runway on them; else their own largest band stretch; else "In reach" with the smallest spare. A failure on a leg that doesn't touch the city never colours it.
   - **"Also here" chips** are offered only after an edit of the line's end (tip or end bar); after a leg insert or a middle-stop move they would re-aim the wrong stop.
   - **Which target wins:** by kind first, a stop (30 pt [tune]), then the end bar (22 pt [tune]), then a leg; the nearest within that kind's radius. A drag that starts on none of them turns the globe (16.1).
   - **Feedback:** the usual soft haptic on each change of snap; one firmer tick when a lift changes the line [tune].
6. **Building a line by tapping.** Decided 24 Dec 2026 (Development Plan S1.6d; evidence in research/line-gestures.md). The main way; the drags of items 3 and 5 stay as the second way. It replaces S1.5b's tap that re-aimed the line's end.
   - **Tap a lit or just-beyond city:** the line goes there from its last good stop. This holds from the first tap: New York selected, tap Halifax, tap Gander, Open route.
   - **Tap the last stop:** it comes out, and the light steps back to the stop before. On a two-stop line that closes the card and leaves the start selected.
   - **A stop that fails is a question, not a stop.** If the last leg can't be flown both ways (range, runway or band), it is drawn and the card says why, but the light stays at the last good stop and the next tap replaces it. So: tap Gander, read the gap, tap Halifax, tap Gander.
   - **Any other charted city:** with no line, it is selected, as when browsing. With a line up, it is tried as above, so a stray tap never throws the line away.
   - **The start and the middle stops:** a tap changes nothing.
   - **At `maxStops`:** the chip says "A line holds {n} stops" and nothing changes. With `maxStops` 2 the tap replaces the end instead, because there is nothing to go on to.
   - **A wrong city is the normal case, not the rare one.** With the globe centred on them, 57 of the 61 built airports have another within 30 pt at zoom 1, and 38 at zoom 2. The natural next tap, on the right city, would go on from the wrong one, so three things make a slip cheap (added 24 Dec 2026):
     - **Undo**, a button on the route card whenever a line is up: it takes back the last change to the line, tapped or dragged, one step per tap, back to the start alone. Opening the route or closing the card clears the steps.
     - **"Did you mean" chips:** when other cities were within 30 pt of the tap, the card names them, best first (item 2). A chip swaps the stop just tapped, in one tap.
     - **A double-tap never edits the line.** It zooms (16.1 item 6), and the line goes back to what it was before its first tap (16.1 item 7: taps never wait).
     A second tap close to the first is **not** read as a correction: London then Paris at zoom 1 is a real route, and guessing would drop London.
   - **An empty tap** changes nothing while a line is up; with no line it deselects.
   - **Feedback:** the drag's firmer tick when a tap changes the line.
7. **The planning plane.** Decided 24 Dec 2026. Selecting a city with an idle plane shows that plane on the card before any line: portrait, name, range. Tapping it takes the next idle plane in purchase order, and the ring, lights and numbers change with it. A plane just bought becomes the planning plane. With none idle, the card says so and offers the workshop.

### 16.4 Getting around

Decided 28 Nov 2026 (Development Plan S1.6).

1. **Card swipe.** Swiping an airport card left or right flies to the next or previous of your cities and shows its card. Order: cities with a pending choice (oldest first), then a paused route, then a waiting charter, then the rest by passengers this year. With nothing selected, the resting card is the airline strip (cash, date); swiping it starts at the top of the list.
2. **Camera flights.** From one view (centre, zoom) to another, the centre moves along the great circle and the zoom follows van Wijk & Nuij's smooth and efficient path with ρ = 1.4 [tune], so long trips zoom out just enough to keep their bearings. Duration 0.4–0.8 s by path length [tune], easing in and out. Any touch stops the flight where it is. JBGeo returns the view at a fraction of the flight; the shell passes elapsed time. Under Reduce Motion a flight is a 0.2 s fade [tune].
3. **Return framing.** At launch and when the morning edition is dismissed, the camera centres on the edition's prompt city (else your home city) at the largest zoom that fits all your cities with 24 pt padding [tune], never below zoom 1. It never moves the camera while a finger is down.

### 16.5 Inside an airport

Decided 28 Nov 2026 (Development Plan S4.5). **The airport is the globe's deepest zoom.**

1. **Way in.** Selecting an airport never enters it. The airport card has one button, **"Go to {city}"**, for any charted or just-beyond airport, served or not (so you can study an unserved runway before you fly there; 4.5). It opens the airport view: the field plan in the top half, the airport card below.
2. **First arrival.** The first time you press "Go to {city}" after the city becomes yours (your first route or charter landing there; your start city at the start of the game, 14), the full dive plays, about 1.6 s [tune]:
   - 0.00–0.50 s: a camera flight (16.4) to the airport at zoom 10 (about 1,330 km across the screen); other airports fade.
   - 0.50–1.15 s: four nested square frames, labelled 1,000 km, 100 km, 10 km and 1 km, rush outward past the screen edge, each with a soft tick rising in pitch and a light haptic. The coastline fades to nothing by the 100 km frame, because the coastline data is visibly wrong at close range (at that scale even the finest detail, 5 km features, is several points off, 16.6).
   - 1.15–1.60 s: the runways draw themselves at true heading with their lengths; your plane lands on the plan (if none is based there yet, the first plane that served it); buildings, the name and the date stamp ("Gander · 1949") appear; a settling chord and one firmer haptic.
   Each city's first arrival plays once per save; the save records which cities have had theirs.
3. **Every other visit:** no zoom. The airport view fades in over 0.2 s [tune]. Only what changed since your last visit animates: a runway extension draws onto the runway end, a pending choice appears as a dotted building outline, a newly based plane taxis in.
4. **Setting: Airport arrivals.** "First time" (default) or "Every time". With "Every time", every press of "Go to {city}" plays the full dive. Any touch during a dive jumps to its end.
5. **Way out.** "Back to globe" on the card, or pinch out: a 0.2 s fade [tune] back to the exact view you left.
6. **The plan.** A local east-north projection in metres about the airport's reference point, which matches the orthographic globe near the centre, so the dive's handoff has no jump. Runways come from `runways.json` at true heading, drawn at the period base length (4.2) plus your extensions, centred on the modern centreline, widened ×3 for legibility [tune], with their lengths written along them. Terminal size by city level; one small glyph per option bought (hotel, hangar, radio mast, warehouses); a dotted outline for each pending choice. Your planes based here as top-down silhouettes in their liveries on the apron; at most one moves at a time (taxi, or a take-off roll with a separating shadow), placed from sim time and the route schedule. Every item on the plan is a shortcut to the same card the airport card offers; the card stays the control surface.
7. **Setting and landmark** (decided 30 Nov 2026, Design Language 7.3a). Around the plan, a ground tint and a ring of motifs for the airport's setting (rainforest, ice, mountains, desert and others, from the airports data); for the biggest cities, one landmark silhouette on the plan's horizon in the true direction of the city centre, shown only from its from-year. The same setting colours the dive's last frames.
8. **Dated moves.** On the date a city's airport moves (Idlewild and the others, Airports doc section 4), the plan's next entry becomes the field; the previous one stays as a faint outline with its name and years ("LaGuardia, 1946–48").
9. **Reduce Motion:** always the 0.2 s fade, whatever the setting; nothing taxis. **VoiceOver:** "Go to {city}" is a button; inside, the plan reads as a list: runways (heading, length, and what your designs need), buildings (bought and pending), planes (name and route).
10. **Tilt:** none. Gestures keep zoom 1–10 (16.1); only the first-arrival dive passes it.

**Sources (16.2–16.5):** priority and collision hiding: [MapKit clusteringIdentifier](https://developer.apple.com/tutorials/data/documentation/mapkit/mkannotationview/clusteringidentifier.md) [V]; fewer objects at smaller scale: Töpfer & Pillewizer 1966, via [Jiang](https://arxiv.org/pdf/1102.1561) [V]; occlusion and showing the target away from the finger: [Vogel & Baudisch 2007](https://projects.csail.mit.edu/hci-reading/papers/chi2007-vogel.pdf) [V]; nearest-target picking: [Grossman & Balakrishnan 2005](https://www.dgp.toronto.edu/papers/tgrossman_CHI2005.pdf) [V]; zoom-and-pan path: [van Wijk & Nuij 2003](https://typeset.io/pdf/smooth-and-efficient-zooming-and-panning-339ds7zmn1.pdf), [d3 interpolateZoom](https://d3js.org/d3-interpolate/zoom), [Reach & North](https://arxiv.org/pdf/1801.09358) [V]; Powers of Ten: [IDFA](https://www.idfa.nl/en/film/9937e72b-8f4c-476c-b1fb-bc1898bed296/wd), [Cooper Hewitt](https://collection.cooperhewitt.org/objects/35457285) [V]; runway ends: [OurAirports data](https://ourairports.com/data/) *(verify coverage)*. The globe radius at zoom 1 on the iPhone 13 is 187 pt (the 390 pt screen width halved, less 8 pt; from the S0.2 code); the 22 pt spacing uses it (it was 21 pt at an assumed 180 pt).

### 16.6 Coastline detail

Decided 28 Nov 2026 (Development Plan S0.6); **made continuous after the phone test the same night** (three fixed levels popped at zoom 3 and 6; Douglas-Peucker left hairline spikes). **Detail grows smoothly with zoom, an island appears once it is big enough to read, and detail never costs frames.**

**What each zoom shows** (iPhone 13, globe radius 187 pt, 1 pt ≈ 0.166 mm):

| Zoom | km per pt | Screen width | Smallest visible shape (~2 pt) | Scale on screen |
| --- | --- | --- | --- | --- |
| 1 | 34 | the whole globe | ~70 km | 1:206M |
| 4 | 8.5 | 3,300 km | ~17 km | 1:51M |
| 8 | 4.3 | 1,660 km | ~9 km | 1:26M |
| 10 | 3.4 | 1,330 km | ~7 km | 1:21M |

At zoom 10 Long Island (6–9 pt wide) and Long Island Sound (1.5–9 pt) read clearly; Manhattan is a 1 pt sliver and the East River is under 0.3 pt, so anything that small belongs to the airport view (16.5). Picking needs zoom 2–3 (16.2); checking a tight gap against a coast or island needs zoom 6–8 (a 1% Dakota gap of 15 km is 0.4 pt at zoom 1 and 3.5 pt at zoom 8).

1. **Source.** Natural Earth 10m coastline plus 10m minor islands coastline, v5.1.2 (public domain), built by `tools/build_coastlines.py` with the standard library only. 10m suits the screen scale to about zoom 20, so nothing finer is needed on the globe.
2. **Continuous detail.** The build simplifies with weighted Visvalingam (effective area, sharp angles weighted down by 0.7, Mapshaper's setting). Every point gets an effective area, which decides the zoom at which it first appears. A point is drawn when its feature is about 0.88 pt at the current zoom: 30 km at zoom 1, 10 km at zoom 3, 5 km at zoom 6 [tune]. Detail stops growing at zoom 6 (5 km features; about 0.9 pt at zoom 6, 1.5 pt at zoom 10). Because the areas are monotonic, the points drawn only grow as you zoom in: new points appear, none move or vanish, so nothing pops. The file stores each point as [lon, lat, step], where the step is 0 (zoom 6) to 19 (zoom 1), about 10% apart in zoom (a plain zoom number made the file 2.04 MB). Coordinates are stored to 2 decimals (~1.1 km, 0.33 pt at zoom 10).
   *Why not Douglas-Peucker:* it keeps every narrow fjord tip as a hairline spike, which made Greenland and Norway look furry on the phone (28 Nov 2026); Mapshaper's guide says it "tends to introduce visible spikes" at high simplification, and recommends weighted Visvalingam for smoother lines.
3. **Islands appear by size.** An island ring is drawn from the zoom at which it is about 3 pt across (its greatest great-circle distance between two points) and has at least 6 points (counting the closing repeat). Every island is drawn from zoom 6, whatever its size. It fades in over a factor of 1.2 in zoom, ending at that zoom, so it never pops. Built values [tune], zoom where an island starts to show and where it is fully there:

   | Island | Starts | Fully there |
   | --- | --- | --- |
   | Tenerife | 1.01 | 1.21 |
   | Oahu | 1.22 | 1.46 |
   | Guam | 1.77 | 2.13 |
   | Nassau | 2.84 | 3.41 |
   | Malta | 3.43 | 4.11 |
   | Bermuda | 3.77 | 4.52 |
   | Wake | 5.00 | 6.00 |

   Only islands over about 102 km are fully drawn at zoom 1. **Keep places get no exception:** at wide zoom the airport's dot, not the island, marks it (16.2; the dots arrive in S1.6). *(Decided 28 Nov 2026, night, after the phone test: islands under about 3 pt looked like wonky triangles. This replaces "every island with an airport shows at every zoom, as a speck at zoom 1".)*
4. **Small islands keep their shape.** Rings under 50 km use a 2 km feature size, so a 20 km island has a real outline, and keep-place islands up to 200 km keep every source point. Rings so small that rounding to 2 decimals collapses them (about 2,400 of 4,100 islands under 10 km) still draw as specks or lines; accepted.
5. **Pinned points** are never removed: chunk ends (so chunks join), each island ring's two farthest-apart points (so a long thin island keeps its length: New Ireland stays about 100% long; every island of 6 km or more keeps at least 70%), and every source point of a keep-place island.
6. **Keep points.** `data/coast_keep.csv` lists places whose island must be in the data with its real shape: Bermuda, Nassau, Guam, Wake, Midway, Canton, Johnston, Kwajalein, Tarawa, Iwo Jima, Ascension, Santa Maria, Lajes, Cocos and Malta. Each has a coastline within 5 km from zoom 6, where every island is drawn. From S3.1 every curated airport is a keep point too. Tarawa uses Bonriki for now: Hawkins Field on Betio, the Era 3 field, is 9 km from the nearest 10m coast, so it fails the 5 km check (decide at S3.1).
7. **No island is erased.** An island ring never has fewer than 4 points in the file, and is never drawn with fewer than 6.
8. **Culling.** Lines are split into chunks of at most 64 points, each with a bounding circle and the smallest zoom at which any of its points appears. A chunk is projected and drawn only if (a) some of its circle is on the near side of the globe and (b) its projected centre is within the circle's straight-line radius of the screen rectangle (390×844 pt at the view's zoom). A chunk with nothing to draw at this zoom is skipped. Detail choice, fade and culling are pure functions in JBGeo. The projection's axes are computed once per frame.
9. **Budget.** At most 16,000 coastline points stroked in the worst view [tune]; the target is 12,000 [tune], to be settled on the phone and at G0. Checked at build time over a grid of views (every 5°, every 0.5 zoom from 1 to 10, plus finer steps near the worst). Built 28 Nov 2026: worst views 13,873 at zoom 5.1 (65°N 10°E, just after the smallest islands start to fade in), 13,683 at zoom 6 (60°N 10°E), 5,944 at zoom 1, 7,392 at zoom 10; the old 110m coast was about 3,400 at zoom 1. Phone, Release, iPhone 13, 28 Nov 2026: launch 0.17–0.42 s; at zoom 2.43 with 1,335 points, 2.03 ms average and 3.16 ms at the 95th percentile (not the G0 verdict; points were not the main cost). JBGeo's choosing and projecting took 0.36–0.75 ms on a Mac in release; all 7,658 chunks are checked every frame, and a coarse grid could cut that if G0 needs it. If G0 misses, the globe raises the feature size while the camera moves (about 1.5 pt of change). G0 (28 Nov 2026, ADR 0002): views of up to 14,032 points passed on an iPhone 13; 16,000 is unmeasured, so the target stays 12,000 [tune].
10. **The coastline is drawn only.** The rules use the land mask (2.2), never the coastlines.

**Measured 28 Nov 2026 (Natural Earth v5.1.2):** 110m has none of Bermuda, Guam, Wake, Midway, Canton, the Azores, Malta, Mauritius, Ascension or Tarawa, and the Bahamas only as one crude shape. 50m adds Bermuda, Guam, the Azores, Nassau, Midway and Canton but still misses Wake, Iwo Jima, Kwajalein, Johnston and Cocos. 10m plus minor islands has them all, and has Long Island and Manhattan as their own islands. The built file is 1.93 MB (limit 2 MB; about 16 KB to spare, so anything that adds points needs a trade). Sources: [Natural Earth](https://www.naturalearthdata.com/) [V], [natural-earth-vector v5.1.2](https://github.com/nvkelso/natural-earth-vector) [V], [Mapshaper, simplification guide](https://mapshaper.org/docs/guides/simplification.html) [V], [Visvalingam & Whyatt 1993](https://doi.org/10.1179/000870493786962263) [V].

### 16.7 Night and light

Decided 30 Nov 2026 (Design Language 3). **The era prints the world; your airline is light.** Display only: nothing here changes play.

1. **The sun.** The time of day comes from sim time: `dayFraction = frac(t ÷ (2,880 ÷ 365))`, with `dayFraction = 0` at midnight on the prime meridian [tune: the phase at t = 0]. The sun is overhead at longitude `180° − 360° × dayFraction`, and at latitude `23.44° × sin(2π × (dayOfYear − 80) ÷ 365)` from the calendar date (about 1° of error, fine for display). A pure function in JBGeo; nothing reads the clock.
2. **Night.** Where the sun is below the horizon, the globe is tinted with the theme's night colour (Era 3 about 58% [tune]), with a twilight ramp from 0° to −6° of sun elevation [tune]. Coastlines, dots, names and routes stay above the tint. Names on the night side switch to the theme's night label colour, with contrast of at least 4.5:1.
3. **What glows**, brightest first: the route being drawn; cities in reach (while planning); the range ring; just-beyond cities, lit but dimmer than in reach, named with the gap (16.2); your cities at night, radius by log of passengers this year (3–9 pt [tune]); your planes in flight, a spark with a trail of the last 0.15 fh [tune], placed from sim time; history's airline's cities at night, faint, while browsing from zoom 1.5, uncharted ones too (unnamed, never tappable: the only marks beyond your charts, 4.5). Nothing else glows.
4. **Light becomes ink.** A route is drawn in light while planned and turns to route ink over 0.3 s [tune] when it opens.
5. **The crossing.** In the workshop or while planning, when a change moves a just-beyond city into reach, its light brightens over 0.3 s with a rising tone and a firm haptic, once per city per editing session [tune].
6. **One light** in every era: core #FFF8E6, light #FFD27A, halo #FFB340 [tune] (Design Language 3.4). Only the ink changes with the theme.
7. **Reduce Motion:** no trails; the night redraws only when the camera rests or the app returns; light to ink is a fade.
8. **Budget:** glow is pre-drawn sprites with additive blending, never a live blur. The night tint, 100 lights and 20 trails must fit the 8 ms p95 frame on the iPhone 13 (Development Plan S1.7).
9. **Charting.** When cities are charted (4.5), the pen draws each dot and its name fades in over 0.3 s [tune], with a soft printing sound and one light haptic for the whole batch (changed 16 Dec 2026: once per city was too much when a design charts many at once; S6.4 may tie the sound to each city); several at once are drawn nearest first within 0.6 s in all [tune]. Cities in a preview (4.5 item 7) are dim light until the change is committed. Under Reduce Motion they fade, all together, with no stagger (16 Dec 2026).

---

## 17. Golden tests

These come straight from the research and must pass in the Swift code. Expected values are exported by the balance model (`tools/balance/`, Development Plan S2.0) into test fixtures, so when the model changes, the fixtures are regenerated, not hand-edited. Until the model exists, the values below are the targets. Wind-dependent values (Recife–Dakar, Aden–Bombay, Wake–Tokyo, Nairobi–Salisbury) come from the stand-in wind and are replaced when S2.0 reruns them with the NOAA grid.

| Test | Expected (current values) |
| --- | --- |
| Recife–Dakar, stock Skymaster, worst direction | +4% margin |
| Aden–Bombay, stock Skymaster, worst direction | +10% |
| Wake–Tokyo, stock Skymaster, into the wind | −1%; with extra tanks +11% |
| Nairobi–Salisbury, Dakota / Skymaster | −24% / +72% |
| Seven Seas at Kai Tak (1,664 m), before 1958 | About 86% range (1,664 ÷ 1,940) |
| Connie at Johannesburg Palmietfontein, 1950 | Usable, lighter (between 70% and 100%) |
| Bermuda from New York, Dakota | Inside range, outside the 60-minute band |
| New York–Philadelphia: 1 Dakota vs 3 Dakotas | Profit falls to a loss per plane (sheet: $149/h vs −$89/h before the new rules; refresh) |
| Sydney: Skymaster Sydney–Auckland alone vs Melbourne–Sydney–Auckland line | Loss vs profit (model: −$60/h vs +$412/h; Findings doc section 3, the parity target until the model is rebuilt; refresh) |
| Every start, 1946, starting plane | At least 2 routes earning $100+ per fh |
| Advancing 10 h at once vs ten 1-h steps | Identical state |
| 30 days away | Calendar holds at the next stop date; cash ≥ 0; nothing sold |
| The sun at dayFraction 0.5 on 21 March (16.7) | Overhead within 1° of 0° N, 0° E |
| New York start, stock Dakota only (4.5) | Montreal charted; Gander just beyond; Bermuda just beyond (band); Shannon uncharted |
| Saving a stock Skymaster design at the New York start | Gander charted |
| Save, buy, open and edit routes, advance a year (4.5) | The charted set never shrinks |
| Charting: advancing 10 h at once vs ten 1-h steps | Identical charted set |
| Every road (Airports doc rule 6), from S3.1 | Each stone charted or just beyond from the one before |
| Charted recompute: 30 reached cities × 10 specs × 3,000 airports | ≤ 20 ms for a mix of specs; ≤ 40 ms for 10 distinct twins only (release, Linux CI) [tune] |

---

## 18. Open items

- [ ] Fuel share of running cost: Power and Economy engines change fuel cost, and 7.1 gives no split. Needed at S2.1
- [ ] Rebuild the balance model (Development Plan, S2.0), apply ×1.7 fares, 1.0→5.0 and the history-airline share, and export fixtures
- [ ] Level thresholds, flight capacity, charter pay and the liner curve: tune with the bots
- [ ] Airlift minimum daily tonnage and the 1947 Kangaroo stop list *(verify)*
- [ ] Hot-airport flags for all 166 airports
- [ ] `noSurface` and `slowSurface` tables for the curated pairs
- [ ] Event charter dates *(verify)*
- [ ] History-airline networks for the seven starts
- [ ] Runway-end coverage in OurAirports for the 166, including closed fields such as Kai Tak *(verify)*
- [x] The globe radius at zoom 1 on the iPhone 13: 187 pt, from the S0.2 code (closed 28 Nov 2026; 16.2 and 16.5 updated)
- [x] Coastline point target (12,000, ceiling 16,000), the 0.88 pt feature size and the fixed cost per frame: confirmed at G0, 28 Nov 2026 (ADR 0002): 12,000 stays [tune] (views of up to 14,032 points passed; 16,000 unmeasured); fixed cost per frame 0.26 ms; the feature size was not changed (16.6)
- [ ] Tarawa's Era 3 field (Hawkins Field, Betio) is 9 km from the nearest 10m coast: decide at S3.1 how curated airports meet the 5 km check
- [ ] Editing a route and moving planes: when an edit takes effect for planes in the air, what an edit costs, a plane's home city after a move. Write as 5.5 when shaping S2.8
