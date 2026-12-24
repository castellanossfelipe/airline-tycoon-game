# Span – Era 3 "Crossroads" Spec (first edition)

Draft 8 · 25 Nov 2026 · Builds on the Game Design Document. Numbers are starting values for tuning; the live numbers are in the **Era 3 Systems Detail** (27 Nov 2026: master for numbers until the balance model is rebuilt; the Balance Sheet is a tuning view). **Formulas, algorithms and exact behaviours are in the Era 3 Systems Detail**; this spec says *what* each system is and *why*. Items marked *(verify)* need a source check before they ship.

**26 Nov 2026:** the pairs-or-lines test uses one build with a playtest setting (Development Plan, S2.7). **Draft 8 changes:** Findings proposals P1 and P3–P8 applied; P2 (lines) set up as a prototype test; fares ×1.7 and demand ×5 from the research; the 60-minute band applies all era; mid-era airport upgrades defined.

## Decisions so far

| Decision | Status |
| --- | --- |
| Map | **Global**, not North Atlantic only (prototype stays North Atlantic) |
| Story | **Progress, building and history**, told by the world and your network, not by characters |
| Routes | **Scheduled routes fly while you're away**; hand-dispatched **charters** carry the tactile loop |
| Route shape | **A route is an ordered list of stops** in code. Pairs + transfers vs multi-stop lines is **decided by the first playtest** (gate G1) (section 3) |
| Rival | **History's airline**: flies the region's real network on its real dates, never reacts to you (section 11, P1) |
| Morning edition | Yes |
| City growth | **Every city you serve levels up**, Polytopia-style: a choice of two at each level |
| Identities | **Four** (Hospitality, Free port, Engineering, Ocean control), each tier a choice of two |
| Starts | **Seven flagship starts**: New York, Cairo, Amsterdam, Buenos Aires, Bangkok, Reykjavík, Sydney |
| Economy | **One currency, two keys** (section 9) |
| Fares | **Set by what the flight replaces:** where there is no fast surface route, distance pays ×1.7 (section 9, P3) |
| Demand | **Limited per city pair; grows with your cities and ×5 across the era** (section 9) |
| Fresh start | **War surplus:** one Dakota, $280,000, and discounted surplus Skymasters in 1946–47; **Reykjavík starts with a surplus Skymaster** (section 9, P4) |
| First-hour test | **Every start has at least 2 routes earning $100+ per flight hour** with its starting plane (P5) |
| Calendar | **The slower of your growth and the world's pace (~2 real days per game year)**; growth is measured from the network you start the era with; waits for you at the next history date while you're away (section 10) |
| Era end | **Calendar reaches 1957 and 3 of 5 goals are done; then the player chooses when** (section 10) |
| Wind | **Fixed map of real yearly-average winds**, sampled once per route when planning (section 8) |
| Engine rule | **The 60-minute band for twins applies for all of Era 3** (history: from 1953) (section 8) |
| Runways | **Short or high runways cut range** (take off lighter); below 70% the plane can't use the airport (section 8, P7) |
| Plane types | **Unlock on historical date, design with parts, save as your own named type** (section 8) |
| Airport closures | **Only at era changes; the player chooses successor transfer or a government payout** (section 7) |
| Airport upgrades mid-era | **One node per city with a dated runway and name;** your extensions add on top; shown in advance (section 7, P8 as revised) |
| Milestones | **Lifetime firsts vs era firsts** (Milestones doc, P6) |
| Liveries | **Paint any plane individually from the start**; a unified fleet livery is a milestone |
| Look | **The era prints the world; your airline is light** (Design Language doc, decided 30 Nov 2026) |
| Map visibility | **Reach is the map:** you see only cities you can reach and those just beyond; the rest is coastline until your planes reach it (GDD Key decisions, decided 30 Nov 2026) |
| Coral Route | **Deferred to when Era 2 ships:** it needs flying boats (section 6) |
| Era-based structure (two roads, Seven Seas twist, era goals) | Yes |
| 24-hour hub goal | Cut |
| Push notifications | **None in the test build** |

---

## 1. Story: racing history

The story is the history of aviation, and your airline's place in it. It runs entirely on data. There are no characters, and it never tells you where to go.

**The history track.** Each era has 15–25 real milestones, each with its real date. They appear on the globe as faint ghost markers. When your airline achieves one, the game compares the in-game date to the real one: "First polar crossing: you did it 3 years before history." The full list is in the Milestones & Rewards doc.

**The era's arc is shrinking stopovers.** Gander and Shannon, then round the world, the turboprop, over the Pole, and finally the nonstop Atlantic that skips your crossroads. Era 3's history milestones are only Era 3 kinds of firsts (by landplane, pressurized, fewer stops, nonstop, over the Pole, by turboprop), never "first crossing" of a road an earlier era pioneered.

**History flies beside you.** The rival is history's airline for your region (section 11). Every route it opens on its real date is also a history marker you can beat.

**The world changes with the calendar.** New airports open, runways get longer and new plane types appear on their dates (section 10).

**Telling it:** the morning edition (section 4), front pages at big moments, and your airline's timeline next to history's. All of it is generated from game events plus templates.

---

## 2. City growth and identities

### 2.1 Every city levels up

Inspired by Polytopia, where each city level-up offers a choice between two rewards. The difference here: **the choices come from the city's real geography, and the best ones bend the core rules** (range, wind, the engine rule) instead of adding stats.

A city levels up from passengers and cargo passing through it (starting or ending, or transferring). Each level-up arrives as one card, usually in the morning edition, with two options. **The level is the key; money builds the choice** (section 9). Level-ups are rare enough to feel like events, never a chore. A reached level waits as a pending choice until you pick; nothing is lost by picking later.

| Level | Choice A | Choice B |
| --- | --- | --- |
| 1 → 2 | **Catchment:** the city's demand radius grows and pulls in nearby towns (Polytopia's border growth) | **Terminal:** +50% flights per day |
| 2 → 3 | **Feeder:** a local partner flies a small route into your city for free, bringing transfer passengers | **Runway:** +500 m on top of the city's current runway, now and after any dated upgrade |
| 3 → 4 | **Identity**, from **two of the four** offered by the city's real geography (2.2) | |
| 4 → 5 → 6 | Identity tiers 1–3, each a choice of two (2.3) | |

Thresholds and effect sizes are in the Systems Detail (section 9). How levels and identities feed passenger demand is in section 9 (Demand).

### 2.2 Which identities a city can choose

Geography decides which two identities a city is offered, so Gander and Paris can't become the same place.

| Real trait (from data) | Identities it offers |
| --- | --- |
| Island or remote coast, over-ocean position | Ocean control, Hospitality |
| Large city, major port | Free port, Hospitality |
| Wartime base with long runways, few people | Engineering, Ocean control |
| Industrial city | Engineering, Free port |
| Tourism tag (coast, mountains, culture) | Hospitality, Free port |

If several traits apply, the strongest two set the offer. The rules live in a table so they can be tuned.

### 2.3 The four identities, tier by tier

**Why four:** they cover the four things an airport can trade in: **people, goods, machines and the sky**. Every tier is a choice of two, so one identity can still play two different ways. Every option also says what it becomes in Era 4.

#### Hospitality: people

| Tier | Choice A | Choice B |
| --- | --- | --- |
| 1 | **Canteen:** stops here cost no comfort | **Lounge:** connections here are twice as fast, so you win more transfer passengers |
| 2 | **Hotel:** routes through here earn a stopover fare | **Holiday trade:** your 3 biggest cities generate tourist demand to here |
| 3 | **Grand hotel:** the city becomes a destination for every city you serve | **Hotel school:** every other Hospitality city you own gains its tier-1 effect from both columns |

- **Real hook:** Shannon opened a hotel management college in 1951. ([O'Regan](https://en.wikipedia.org/wiki/Brendan_O%27Regan))
- **Era 4:** holiday destination.

#### Free port: goods

| Tier | Choice A | Choice B |
| --- | --- | --- |
| 1 | **Duty-free shop:** earns from every transfer passenger | **Customs-free transit:** transfers skip customs, so this city wins ties against the rival's hubs |
| 2 | **Bonded warehouses:** cargo demand starts and ends here | **Mail exchange:** all mail routed through here pays more |
| 3 | **Free zone:** factories arrive and cargo demand grows with every city linked | **Trade fair:** special-load charters appear here far more often |

- **Real hook:** Shannon was made customs-free in 1947. ([Shannon Airport](https://en.wikipedia.org/wiki/Shannon_Airport))
- **Era 4:** industrial zone; cargo jets keep it alive.

#### Engineering: machines

| Tier | Choice A | Choice B |
| --- | --- | --- |
| 1 | **Repair shed:** planes based here cost less to run | **Fuel farm:** fuel is cheaper here, so it's ideal for refuelling stops |
| 2 | **Overhaul base:** a field workshop; swap parts here without flying home | **Conversion line:** rebuild an old plane as a freighter or a new variant (never destroy) |
| 3 | **Design works:** one custom part variant unique to your airline | **Test field:** fly the next plane type before its historical date, to race history |

- **Era 4:** jet maintenance base; custom parts carry into jet designs.

#### Ocean control: the sky

| Tier | Choice A | Choice B |
| --- | --- | --- |
| 1 | **Radio station:** +5% range for your planes within 1,000 km | **Direction finder:** twins' 60-minute band reaches 15 minutes farther around this city |
| 2 | **Weather office:** headwinds on your planes are halved in the region (better return legs) | **Pressure-pattern flying:** tailwinds on your planes grow by half in the region (longer one-way hops) |
| 3 | **Oceanic control:** every flight through the region, including the rival's, pays you a fee | **Ocean weather ship:** places one fixed point at sea that counts as an airport for the 60-minute rule, so twins can cross there *(verify: ICAO ocean station vessels from the late 1940s)* |

- **Real hook:** Santa Maria became the air traffic control centre for the North Atlantic. ([Santa Maria Airport](https://wikipedia.com/wiki/LPAZ))
- **Era 4:** still vital. **Era 6:** these are exactly the diversion airports twin jets need.

**Any city, any identity, Era 4:** may instead become a museum.

---

## 3. Scheduled routes and charters

### 3.1 What a route is

- **In code, a route is always an ordered list of stops** flown end to end and back by the planes assigned to it. A pair (New York–Montreal) is a 2-stop route.
- **Passengers between any two stops on the same route stay on board.** Changing between routes is a transfer (section 8).
- **Drawing one:** tap from city to city; tap the last stop to take it back (decided 24 Dec 2026). Dragging works too, and a segment dragged onto a city adds a stop between (Systems Detail 16.3). Every leg must be in range in both directions, and every stop's runway must work for the plane.
- **The decision a stop adds:** more passengers and a landing fee, against time. A longer-range design lets you drop a stop (the "Shemya effect", milestone C7).

**Pairs or lines (P2): decided by the first playtest.** Testers play the same build with two playtest settings: routes limited to 2 stops (with transfers), or up to 6 stops. Gate G1 in the Development Plan says what we measure. If pairs win, the stop limit stays 2 and small towns get a **mail contract** (a small fixed payment per flight) so they still pay. Recommendation: lines.

### 3.2 Routes and charters compared

| | Scheduled routes | Charters |
| --- | --- | --- |
| What | Standing service you set up once | One-off flights you dispatch by hand |
| While you're away | Keep flying; money arrives | Wait on the board; nothing expires |
| Main payoff | Steady income | **Openings:** new cities, history milestones, parts, prestige |
| Skill | Network design | A one-off puzzle (range, runway, cabin) |
| Taps | Set up once | Dispatch in 3 taps or fewer |

**Charter types:**

- **Pioneer flight.** The first flight to a city you don't serve. It pays you, reveals the city's exact demand and stamps your "first there" date against history's airline. This is the cheap, paid way to explore. You can also open any city directly with a scheduled route, sight unseen, so exploring is never gated behind the charter board's timer (Principle 6; changed 25 Nov 2026).
- **Special load.** An outsized or urgent load needing a specific setup (long range plus a short runway, a freighter cabin). A design puzzle that pays well.
- **Event charter.** Real, non-political world events create a demand surge (the 1948 London Olympics, the 1953 Coronation, the Hajj each year; full list in the Systems Detail). Each appears on its calendar date and then **waits on the board until flown**, like every dated thing.

**How it respects the research:**

- **No energy, no expiry.** The board holds up to 5 charters; a new one arrives every few real hours until it's full. A day or a month away leaves the same full board.
- **Waiting comes from the world** (Pecorella). Charters arrive because the world asks.
- **Optional, not a tax** (autonomy). About 1.5× pay per flight hour but few in number, so skipping them costs little money. Their value is what they open.
- **Every choice costs something** (Meier). A charter needs a plane: keep spares, or pull one off a scheduled route and lose its rotations while it's gone.
- **No Pocket Planes grind.** No filling seats one passenger at a time, no job lists to sort. One card per charter, range ring already drawn.

---

## 4. The morning edition

After a gap of an hour or more, a one-page newspaper in the era's art style opens with:

1. **Headline:** the biggest thing that happened: a milestone, a record, a level-up, or the calendar reaching a history date.
2. **Three short items:** money earned, the busiest route, a move by history's airline, a new charter, any route that paused for lack of cash.
3. **One prompt:** "Gander has grown. Choose: Radio station or Direction finder." Tapping it opens that card.
4. **Coming next:** the next plane type, runway upgrade or history date on the calendar ("The turboprop arrives in 1953"), so there is always something to look forward to.

Generated from the simulation log plus headline templates. Shareable. It replaces Pocket Planes' reason to open the app: you open it to find out what happened, not to keep planes moving. Selection rules are in the Systems Detail.

---

## 5. Starting cities

Seven flagship starts. **They are chosen in Era 1 (1919) and carry through all six eras**, so each must work in 1919 and still be interesting in 1946 and beyond. In the first edition (Era 3 only), the same seven are offered as fresh 1946 starts. Home clusters for each are in the Era 3 Airports doc. **Every start must have at least 2 routes earning $100+ per flight hour with its starting plane** (coverage rule 1).

| Start | Difficulty | Era 1 opening (real) | Era 3 role | Road it pulls you to |
| --- | --- | --- | --- | --- |
| **New York** | Easy | The first regular US airmail flew New York–Washington from 15 May 1918. ([USPS](https://about.usps.com/who/profile/history/pdf/airmail-history-in-pictures.pdf)) | Biggest demand; must pick its crossroads | North or south Atlantic |
| **Cairo** | Easy | From June 1921 the RAF flew desert airmail Cairo–Baghdad, following a track ploughed across the desert. ([RAF Museum](https://rafmuseum.org.uk/research/research-enquiries/history-of-aviation-timeline/british-military-aviation/1921-2)) | Crossroads of three continents from day one | The road to India and Australia |
| **Amsterdam** | Medium | The Dutch national airline was founded in Oct 1919, flew its first service to London in May 1920 and reached Batavia in Nov 1924. ([KLM](https://www.klm.com/information/corporate/history), [Afterburner](https://afterburner.com.pl/24-november-1924-first-flight-from-the-netherlands-to-the-dutch-east-indies/)) | First continental European airline to cross the Atlantic (May 1946) | The Indies road east, the Atlantic west |
| **Buenos Aires** | Medium | Slow start: French airmail arrives in 1927–29, and Saint-Exupéry flies the first Patagonian mail in Nov 1929. ([Aeroposta](https://en.wikipedia.org/wiki/Aeroposta_Argentina)) | South Atlantic gateway; big new international airport | South Atlantic via Recife and Dakar, Andes |
| **Bangkok** | Medium | Don Mueang opened in 1914; commercial flights from 1924, one of the world's oldest working airports. ([Don Mueang](https://en.wikipedia.org/wiki/Don_Mueang_International_Airport)) | Crossroads between India, China, the Indies and Australia | The Kangaroo road |
| **Reykjavík** | Hard | Iceland's first flight, Sept 1919; its first airline folded within a year. ([Reykjavík Airport](https://en.wikipedia.org/wiki/Reykjavik_Airport)) | Tiny market, perfect position. **Starts with a surplus Skymaster** and lives on the Atlantic through-stop | North Atlantic, polar |
| **Sydney** | Hard | Mascot aerodrome opened 1920; the first England–Australia flight landed there in Feb 1920. ([Sydney Airport](https://en.wikipedia.org/wiki/Sydney_Airport)) | End of the Kangaroo road, edge of the Pacific | Kangaroo road, Pacific |

### Why Amsterdam for Europe

Lisbon only had seaplanes until 1942, which made its Era 1 thin. The European candidates compared:

| Candidate | Era 1 hook | Why not / why |
| --- | --- | --- |
| London | World's first daily international scheduled service, to Paris, 25 Aug 1919 ([RAF Museum](https://www.rafmuseum.org.uk/research/research-enquiries/history-of-aviation-timeline/british-civil-aviation/1919-2/)) | A second big-city easy start, too close to New York's role |
| Paris | The other end of that first service | Same problem as London |
| Toulouse | Mail line to Morocco from Sept 1919, later extended to South America ([Air Journal](https://www.air-journal.fr/?p=222408)) | The same real network as Buenos Aires, so the two starts would overlap |
| **Amsterdam** | Airline founded 1919; the Batavia route became the world's longest scheduled route until WWII ([Museums Victoria](https://collections.museumsvictoria.com.au/articles/2181)) | **Chosen.** A tiny home market means every route is international from day one. Unbroken from 1919 to today |
| Lisbon | Seaplanes on the Tagus; clippers from 1939 | Thin Era 1. Moved to later starts |

### Why Buenos Aires for South America

A strong hub from Era 3 onward, with a famous half-known hook in Saint-Exupéry and *Night Flight*. The trade-off is a slow Era 1 until the French mail arrives in 1927–29: a **Medium** start whose challenge is patience. Barranquilla moves to later starts and keeps its Era 1 heritage challenge.

### Why Bangkok for Asia

Continuous from 1914 to today, avoiding the breaks that complicate Shanghai (closed to Western airlines after 1949) and Japan's postwar restart *(verify)*. Hong Kong and Calcutta are strong second choices.

**Each start gets:** a history airline (whose network is also its heritage ghost), a curated home cluster, difficulty tuning, and a starting kit.

**Later starts (after launch):** Chicago, Honolulu, Zurich, Anchorage, Outback Australia, Barranquilla, Lisbon.

---

## 6. The world map

**166 curated airports** in three layers (home clusters, ocean roads, world gateways), plus generated regional towns. The full list, coverage rules and role tags are in the **Era 3 Airports** doc.

**Many roads:** northern and southern Atlantic, polar, Pacific, Kangaroo road, Red Sea, South Atlantic, Indian Ocean, trans-Africa, Andes, Caribbean.

**You discover the map by reaching it (decided 30 Nov 2026).** Only charted and just-beyond cities are drawn (GDD, Reach is the map). Each road unfolds one stone at a time: from any stone, the next is at least just beyond for the best design the era allows by then (Airports doc, coverage rule 6). So choosing a road is choosing with partial knowledge: you see each road's first stone, not where it leads.

**Coral Route deferred (25 Nov 2026).** Auckland–Papeete was water only in Era 3, and none of Era 3's six types can land on water. Rather than add a seventh type for one road, the Coral Route opens **when Era 2 ships**: veterans bring their flying boats into 1946, and those boats are what fly it. In the first edition its islands are on the map but unserved. The Pacific keeps two competing roads without it (central and mid-north), so coverage rule 3 still holds.

---

## 7. Building Era 3 so the other eras fit

### Principle: an era is data plus rule modules

| Piece | What it holds | Format |
| --- | --- | --- |
| **World airports table** | One row per airport for all eras: coordinates, terrain traits, and per-era open year, close year, **dated runway and name changes**, surface, water base, role, **successor airport**, population by era, surface links to neighbours | Spreadsheet → JSON (Python build script) |
| **Wind grid** | Yearly-average wind at propliner cruise height, about 5° cells, from NOAA reanalysis | Python script → small bundled file |
| **Land mask and coastlines** | Which cells are water (for over-water distance), and coastline shapes to draw the globe | Python script from Natural Earth → small bundled files |
| **City growth table** | Level thresholds, the level forks, trait → identity offers, identity tier options and costs, and each option's effect on demand | Spreadsheet → JSON |
| **Era file** | Years, active rules, plane types with unlock dates, parts, milestones, events, goals, calendar pace, air travel multiplier by year, history airline networks, liner curve, art theme | JSON |
| **Rule modules** | One Swift module per rule, with tests: daylight-only (E1), water landings (E2), engine count (E3), wind (all), runways (all), pressurization (E3+), transfers and hubs (E3+), safety circles (E6) | Code, switched on by the era file |
| **Save file** | Era-neutral network: cities served and their levels and identities, routes, planes and liveries, history track, calendar | Versioned |
| **Era transition** | One function per gap (2→3, 3→4) that transforms the save | Code + data mapping |

Technical detail is in the Software Design doc.

### Two ways into Era 3

1. **Fresh start (first edition, always available):** one of the 7 starts in 1946 with the war-surplus kit (section 9).
2. **Continued (from Era 2):** "The world paused", then the network returns transformed: flying boat harbors become seaplane heritage sites, island bases get concrete runways, old planes stay in the hangar with their logbooks and paint. City levels and identities carry over, and identity options gain their new-era versions. Flying boats keep flying, and are the only way onto the Coral Route.

### Airport closures and replacements

History sometimes closes or replaces an airport: Shanghai to Western airlines after 1949, Croydon by Heathrow, Kai Tak in 1998, Don Mueang in 2006.

- **Only at era changes.** Never mid-era, so there are no surprises. Shanghai therefore stays open for all of Era 3, bending history by about 8 years under "fun beats accuracy".
- **The player chooses**, on one card during the era transition:
  - **Transfer** the city's routes, level and identity to its named successor (Shanghai → Hong Kong, which is what really happened: the airlines moved their fleets and workshops to Kai Tak in 1949).
  - **Close** it and take a one-off payout from the local government, sized to the city's level and investment.
- **Either way** the city's keepsakes stay in the hangar, and the era front page reports the choice.
- Every airport that can close has a **successor** in the data.

### Airport upgrades mid-era (P8, as revised 25 Nov 2026)

Some cities got a new airport inside Era 3: New York Idlewild (1 Jul 1948), Buenos Aires Ezeiza (30 Apr 1949), Anchorage International (1951), Johannesburg Jan Smuts (1 Sep 1953), Akureyri (5 Dec 1954), Singapore Paya Lebar (Aug 1955), Salisbury (1 Jul 1956).

- **Each city is one node.** The data holds a dated list of base runway lengths and display names. On the date, the base runway and the name change. Routes, level, identity and keepsakes don't move, because nothing moves.
- **Your runway work is never wasted.** Runway length = the current base + every extension you built. A +500 m you bought in 1950 still counts after the 1953 upgrade.
- **No hidden knowledge.** Every dated change shows on the airport card ("New airport 1953: base runway 3,200 m") and in "Coming next" from the start of the era. Knowing history is a pleasure, not an edge: anyone can decide whether to build a runway now or wait (Principle 4).
- **It makes a real decision.** At Johannesburg in 1950: buy the Runway level choice now and fly Connies fully loaded three years early, or take Feeder and wait for 1953.
- **Two milestones hang on it:** A7 (Idlewild) and A9 (Ezeiza).
- **Closures still happen only at era changes.** This is not a closure.

### Balance for both kinds of player

- Era goals are relative to the era, not lifetime totals.
- Veterans start wider, not stronger: more cities, but 1946 planes and costs.
- Cash carries over; Era 3 prices scale so it's a head start, not a skip.
- The calendar measures growth from the network you start the era with (section 10), so a veteran must grow as much as a fresh start.
- The history track restarts each era. Lifetime firsts are kept (Milestones doc).

---

## 8. Rules, wind and planes

### Wind

- **A fixed map of real yearly-average winds** at propliner cruise height (about 600 hPa), from NOAA's NCEP/NCAR reanalysis, shrunk to a grid of about 5° cells and bundled with the app.
- **When you plan a route**, the game samples the wind at 20 points along each leg's great circle and averages the tailwind in each direction. That happens once; after that the leg simply stores two numbers.
- **Effective range** in each direction = still-air range × (cruise speed + tailwind) ÷ cruise speed. Slow planes feel the wind more than fast ones, as in reality.
- **No randomness and no seasons.** Seasons are possible later because the data has them, but are out of scope.
- **What it produces (the NOAA grid, built 30 Nov 2026):** about 42 km/h of westerly over the North Atlantic (Gander–Shannon +43, New York–London +42, Boston–Halifax +50), 36 km/h against Honolulu–Tokyo westbound, and under 10 km/h in the tropics (Bombay–Nairobi +8, Nadi–Apia +4). It is weaker than the 55–60 km/h stand-in used before; the rebuilt balance model (S2.0) reruns every wind result with it. Values per test route are golden tests in the Systems Detail (section 17).
- **On screen:** faint wind lines on the globe only while planning; the range ring takes the wind's shape; the route card shows the gap in each direction.

### Plane types and designs

- **Each era has its own lineup.** Era 3's six types are the real lineup for the full game, not just for testing.
- **A type unlocks on its historical date** on the calendar. Engineering tier 3 "Test field" lets you fly one early.
- **You buy a type, then design it:** wings, engines, tanks and cabin. **Each plane is its own:** you name it (e.g. "Atlantic Star"), and a new plane can start from the parts of one you own (decided 24 Dec 2026). Part options and their trade-offs are in the Systems Detail.
- **Old types never expire**; they carry into the next era.

| Type | Real reference | Arrives | Engines | Seats | Still-air range | Cruise | Role |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Dakota | DC-3 | 1946 (start) | 2 | 21 | 1,500 km | 270 km/h | Cheap short hops |
| Skymaster | DC-4 | 1946 | 4 | 44 | 3,400 km | 360 km/h | First ocean crosser; unpressurized |
| Connie | Constellation | 1946–47 | 4 | 60 | 3,900 km | 480 km/h | Comfortable flagship |
| Liner | Convair 240 | 1948 | 2 | 40 | 1,200 km | 440 km/h | Feeder routes |
| Whisper | Viscount | 1953 | 4 | 48 | 1,800 km | 510 km/h | Fast, smooth medium routes |
| Seven Seas | DC-7C | 1956 | 4 | 90 | 6,500 km | 550 km/h | Nonstop both ways: the twist |

### Other rules

- **Engine count:** twins stay within 60 minutes of an airport at their cruise speed, **for all of Era 3**; the band is drawn on the globe. Any open airport counts, including regional towns and refuel-only fields.
- **Runways (P7):** each type has a runway need, changed by parts. The need grows with elevation (6% per 1,000 ft) and heat (×1.15). On a shorter runway the plane takes off lighter: its range falls to (runway available ÷ needed). Below 70% it can't use the airport. Formula and the Johannesburg check are in the Systems Detail.
- **Comfort:** pressurization +2, sleeper berths +2 on long flights, −1 per stop (0 with a Canteen).
- **Transfers:** passengers change planes **once** at any city where 2 or more of your routes meet. With a designated **hub** (unlocked by the "Establish a hub" milestone; one per continent), they can change **twice** if one change is at a hub.
- **Flight clock:** 1 flight hour = 1 real minute.

---

## 9. Economy: one currency, two keys

### One currency

Money is the only currency. There is **no second premium currency**, which is where paid skips usually creep in.

### The two-key rule

Every purchase needs **money plus a key earned by playing**. Money alone can't buy progress; progress without money can't build anything.

| Purchase | Key | Money pays for |
| --- | --- | --- |
| City level choice or identity tier | The city's level (traffic) | Building it |
| New plane type | The calendar reaching its date | The plane |
| Part | Calendar date or a milestone | The part |
| Livery piece | A milestone | Applying it (repaint cost per plane) |
| Hub designation | The "Establish a hub" milestone | The hub terminal |
| Pride projects (grand terminal, island base, museum restoration) | A high city level or milestone | Large one-off cost; prestige, no power |

### Where money comes from

- Scheduled route **profit**: fares minus fuel, crew and landing fees.
- Charters.
- Identity income: duty-free, oceanic control fees, stopover fares.
- Airport closure payouts (rare, player's choice).

**Milestones pay keys, keepsakes and titles, not cash.** That keeps money tied to how well your network runs.

### Where money goes

- Planes and parts.
- Running costs (fuel, crew per flight hour, landing fees).
- City choices and identity tiers.
- Runway extensions and hub terminals.
- Repaints: per plane, so painting each plane individually stays cheap and a fleet-wide livery change is a real spend.
- Pride projects for players who have everything.

### Fares: priced by what the flight replaces (25 Nov 2026, updated P3)

- **Every city pair has a surface link**: **fast rail**, **slow** (poor roads or rail), or **none** (ocean, desert, mountains, closed borders, such as Cairo–Lydda after 1948). Over-water pairs are always "none". The link lives in the airports data.
- **Fare = base + per-km rate × distance.** Where the surface link is **none**, the whole distance pays **×1.7**. Where there is a surface link but part of the leg crosses water, the over-water part pays ×1.7. A **slow** link gets no boost; it only lowers the distance at which air wins (decided 27 Nov 2026).
- **Why:** over land, a 1940s plane competes with a train a few hours slower. Over an ocean or a desert it competes with days of travel, so passengers paid far more for the time saved. 1950s New York–London first class cost 6.4–6.7¢/km against 3.7¢/km on US domestic routes, and tourist fares showed the same 1.7× gap (Findings doc, section 5).
- **What it does:** ocean and desert crossings become the best-paying flights per hour, which is the game's whole premise.
- The rule is automatic and visible on the route card ("No fast surface route: fares ×1.7").

### Demand: limited per city pair, growing with your cities and the era (25 Nov 2026, updated)

Each pair of cities has a yearly number of passengers, shared between you and history's airline. Five layers multiply together:

| Layer | What it does | Starting value |
| --- | --- | --- |
| **City size** | Bigger cities make more travellers: the square root of each city's population | UN 1950 urban agglomerations (127 cities), census (11), 4 placeholders |
| **Distance** | Longer routes draw fewer people | Demand falls with distance to the power 0.8 |
| **What you compete with** | Over land, trains win short trips | Fast rail: air share rises from 0 to 100% between 0 and 800 km. Slow: 0 to 100% between 0 and 400 km. None: 100% |
| **Saving days** | Pairs with no fast surface route draw extra travellers | Surface link "none": demand ×2 |
| **Air travel grows over the era** | One world multiplier rises every game year | **1.0 in 1946 to 5.0 in 1957** (ICAO: about 18 M passengers in 1946 to 78 M in 1956) |

**Your cities add to it.** City growth is how *you* grow demand:

- **Catchment** (level 2) adds nearby towns' population to the city.
- **Each level** multiplies the city's population for demand (level 2 ×1.15 up to level 6 ×1.8), so a city you build up generates more travellers on every route it touches.
- **Identities add their own kind:** Hospitality adds tourist demand (the "draw" a city has beyond its size), Free port adds cargo and mail, Engineering lowers costs rather than adding passengers, Ocean control adds route fees.
- **Transfers** at your crossroads let one city pair's passengers fill several legs. This is what makes small stepping stones worth building up.

**Your share against history's airline (P1):** on a pair only you serve, you carry all its air demand. On a pair you both serve, the first there starts with the bigger share (about 70% if you beat history, 40% if history beat you), then speed, comfort, frequency and stops move it, within 15–85%. Standing stars add a little. Formula in the Systems Detail. *This replaces the old flat 60% share; the rebuilt balance model applies it (Development Plan, S2.0).*

**What a full route means.** Load factor is your passengers divided by the seats you fly, capped at 85%. A third plane on a full route flies mostly empty and loses money, so growth means opening new cities.

### A fresh start: war surplus (25 Nov 2026)

- **You start with one war-surplus Dakota and $280,000.** **Reykjavík instead starts with one war-surplus Skymaster** and enough cash to open its first Atlantic line (P4).
- **In 1946–47, surplus Skymasters sell at one third of the new price** ($297,000 instead of $900,000). Real surplus sold for far less (C-47s $20–42k, C-54s $75–100k in 1946); one third keeps the purchase a decision.
- **Result:** a Dakota on its first good route earns about $15,000 per real hour, so the first ocean-capable plane is affordable in **about 1 real hour**, inside the 2-hour target of coverage rule 2.
- **Veterans continuing from Era 2** don't get the kit: they bring their own fleet and cash.

### Rules that keep it fun

- **Profit is the skill signal.** Each route's line shows profit by color; a good design earns, a careless one loses (Principle 1).
- **Competing wants.** There should always be more good things to buy than money for them: the interesting decision is what to buy next (Meier).
- **Demand is limited per city pair** (above), so growth means new cities and new decisions, not more planes on the same route.
- **No cap on income while away.** Capping would penalize being away. Abundance is handled by the keys, limited demand and pride projects.
- **Cash never goes below zero.** If it would, losing routes pause themselves, worst first, and the morning edition says so. Nothing is ever sold or taken away. You resume them with one tap.

### Balance findings (sheet, 25 Nov 2026; to be rerun in the rebuilt balance model, S2.0)

Values from the Route money tab, in 1950. **These were computed before the ×1.7 fare, the 1.0→5.0 multiplier and the history-airline share; the rebuilt balance model reruns them (Development Plan, S2.0) before any tuning.**

- **The ocean pays most.** Skymaster with extra tanks on Gander–Shannon earns **$856 per flight hour**, against $150–250 for Dakota hops.
- **Too many planes lose money.** One Dakota on New York–Philadelphia earns $149/h; three earn −$89/h each.
- **Big planes need big markets.** A Connie or Seven Seas on the Atlantic in 1950 flies under half full, so it pays back in 1.1–1.5 game years. By 1956, when the Seven Seas arrives, demand has grown and it fills.
- **Thin routes need building up.** Sydney–Auckland with a Skymaster is 21% full and loses money. Transfers, a line through Melbourne, or city growth make it pay (Findings doc, section 3).
- **Starter payback is still fast:** a Dakota pays for itself in about 8 real hours (0.17 game years). Watch it in playtests.

### Liveries

- **Every plane can be painted individually from the start**, in any colors from the era palette.
- **Your airline's name and an automatic registration are on every plane from the start** (Design Language 7.2a).
- **Milestones add pieces:** cheatline styles, tail emblem parts (or a picture of your own, optional), title styles, nose names.
- **"One airline, one look"** (milestone): your whole fleet in a single livery. It also unlocks a **house livery template** that new planes wear automatically. You can still paint any plane differently afterwards; the milestone stays earned.
- Old liveries are kept as **heritage schemes** for later eras.

---

## 10. Calendar and era pacing

### Three clocks, kept separate

| Clock | Drives | Pace |
| --- | --- | --- |
| **Flight clock** | Planes in the air | 1 flight hour = 1 real minute |
| **Calendar** | Dated plane types, parts, airports, runway upgrades, events, history's airline; the history race | The slower of your growth and the world's pace |
| **Day and night** | Ambience on the globe (the light layer, Design Language 3.2) | Game time: one day per game day (about 7.9 real minutes); the season follows the calendar date (decided 30 Nov 2026; was real time) |

The flight clock and the calendar agree: a game year of about 2 real days is about 2,900 flight hours, close to what a real 1950s airliner flew in a year.

### How the calendar moves

- **The slower of two speeds:**
  - **Your growth:** each game year needs a number of passengers carried (thresholds and formula in the Systems Detail, section 11).
  - **The world's pace:** at least about **2 real days per game year**, so Era 3's twelve years take at least about 3–4 weeks.
- **Growth counts from the era's start (25 Nov 2026).** Passengers are counted from the moment the era begins, and the thresholds scale with the size of the network you started it with. A fresh start begins with one plane; a veteran from Era 2 begins with their whole fleet and needs proportionally more passengers per year. Either way, the calendar asks you to *grow*, not just to keep flying what you already had.
- A slow player is paced by their own growth and never falls behind the world. A fast player is paced by the world and can't rush history.
- **It creates a strategy choice:** grow fast and new plane types arrive sooner, but history's dates get harder to beat; grow carefully and you can set history records.
- **While you're away**, the calendar moves only up to the next history milestone date, then **waits for you**.
- **Dated things appear on their date and wait.** Nothing expires.
- The date shows as a stamp on the globe; the morning edition says what's coming next.

### How an era ends

- **The "New era" card appears only when both are true:** the calendar has reached **December 1957**, and you have hit **3 of the 5 era goals**.
- **The player then chooses when** to turn the page, and can stay in 1957 as long as they like. The era never ends on its own.
- **Gold era:** all 5 goals. The era-change front page and the hangar mark it.
- **First edition:** with no Era 4 yet, the card offers the era-end front page, the timelapse and "Keep flying in 1957".

### Why this rule (25 Nov 2026 decision)

- **For it:** Civilization VII ends its ages with a progress meter that fills a little each turn plus milestones, which shows a minimum pace can work. What players hated there was the **forced** end, which Firaxis later made optional. This rule keeps a minimum pace but never forces the end. Animal Crossing shows a world pace can feel like anticipation rather than a wall, as long as there is always something to do and something to look forward to.
- **The risk:** a skilled player hits 3 goals early and then feels stuck waiting for 1957. That is exactly the "waiting for the next era" feeling to avoid.
- **What makes it work:** the era must hold more than a fast player can do before 1957: 87 milestones, cities to grow to identity tier 3, the history race, a gold era, three heritage challenges, and new plane types arriving through 1956. The morning edition always shows the next thing coming.
- **Playtest check:** count the days on which a fast player opens the app and finds nothing new to decide. If it happens often, shorten the world's pace. The simulation bots (Software Design) check this before any human does.

---

## 11. History's airline (P1, decided 25 Nov 2026)

- **Who:** an invented period airline per start region (real names stay out unless licensed), flying the region's **real historical network on its real dates**, the same network as the heritage ghost.
- **How it works:**
  - It opens routes on history's dates, on the same calendar that waits for you while you're away. It never reacts to you and never acts faster while you're away.
  - On a city pair you both serve, passengers split by **service**: speed, comfort, frequency and stops. A better design wins more of the pair (Principle 1).
  - **First there keeps the larger share.** Open a pair before history did and you start at about 70%; if history was there first, you start at about 40% and win share with better planes. Racing the rival and racing history are the same race.
  - It **never** blocks a route, buys anything of yours, bankrupts you or takes away what you built (Principle 7).
  - **Pooling** (milestone B16) lets you share a route with it instead of competing.
- **Personality:** front-page lines and morning-edition items ("Southern Cross Airways opens Sydney–Auckland"), not sabotage.
- **Why it isn't generic:** most tycoons make the rival a second player. Here it's history itself, flying beside you.
- **Data per start:** its network as dated route openings (stops, plane type, frequency). One network per start, built from the same timetable research as the ghost.

---

## Open items

- [ ] Final airport list after the open-year check
- [ ] Import the NOAA wind grid and rerun the route tests
- [x] ~~Event charter list~~: first list in the Systems Detail *(verify dates)*
- [ ] Whether the polar and Pacific roads need a seventh type (DC-6B class)
- [ ] Level thresholds, identity tier costs and calendar pace (set by the bots; starting values in the Systems Detail)
- [ ] Add every curated city, with its surface links, to the airports data
- [ ] Rebuild the balance model with ×1.7 fares, the 1.0→5.0 multiplier, the history-airline share, transfers and lines; retest the Sydney and Cairo starts (Development Plan, S2.0)
- [ ] How much demand each city level and identity adds (city growth table)
- [ ] History airline networks for all seven starts (timetable research)
- [ ] Pairs or lines: gate G1
- [ ] Which airports and milestones are must-haves for launch
- [ ] Business model: which era is free once Eras 1–2 exist
