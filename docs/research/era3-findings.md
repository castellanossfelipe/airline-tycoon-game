# Span – Era 3 Research & Model Findings

25 Nov 2026 (27 Nov: the network model's files were lost; the tables here are the targets for its rebuild) · Companion to the Era 3 Crossroads Spec. Collects the airport research run, the network model results and the proposals that needed a decision. **All proposals were settled on 25 Nov 2026 (evening); see section 1.** Confidence: **[V]** checked against a source this session, **[U]** unverified.

---

## 1. Proposals and decisions

| # | Proposal | Decision (25 Nov 2026) | Recorded in |
| --- | --- | --- | --- |
| P1 | **The rival is history's airline, not an opponent** (section 2) | **Approved** | GDD Key decisions; Spec section 11 |
| P2 | **Routes are lines through several cities**, Mini Metro style (section 4) | **Moved to a playtest.** The code treats every route as an ordered list of stops, so pairs and lines cost almost the same to build. The first prototype tests both (Development Plan, gate G1). Recommendation stays lines | GDD Key decisions; Spec section 3 |
| P3 | **Surface link rule:** fares and demand get the "saves days" boost wherever there's no fast surface route (section 5) | **Approved** | GDD; Spec section 9 |
| P4 | **Reykjavík starts with a war-surplus Skymaster** (section 6) | **Approved** | GDD; Spec sections 5 and 9; Airports doc |
| P5 | **Coverage rule 1 becomes "at least 2 good first routes"** ($100+ per flight hour with the starting plane) | **Approved** | Airports doc; Spec section 5 |
| P6 | **Lifetime firsts vs era milestones** (section 8) | **Approved** | Milestones doc Draft 4 |
| P7 | **Runway rule:** short or high runways make a plane take off lighter (section 7) | **Approved** | GDD; Spec section 8; Systems Detail |
| P8 | **Airports that move mid-era are upgrades, not closures** | **Approved in a simpler form.** Felipe's point: city levels already add runway, and a hidden dated upgrade would reward knowing history. So each city is one node with a dated base runway and name; extensions the player buys add on top; every change is shown in advance | GDD; Spec section 7; Airports doc |

---

## 2. The rival (P1)

### What existed before

The design said each start has "a regional rival: an AI airline with a local personality, competing for the same stepping stones". Nothing else was designed. In the balance sheet the rival was only a number: you get 60% of each city pair's passengers and the rival takes 40%. Milestone B16 ("Pooling agreement") assumes a rival exists.

### What the research says

| Game | How the rival competes | Reception |
| --- | --- | --- |
| Offworld Trading Company | Markets, buyouts, sabotage; the whole game | Praised (PC Gamer 88), but "as immediate and competitive as Street Fighter"; laid-back players get "devoured" [V] |
| Sid Meier's Railroads! | Shares, buyouts | Praised; "horrifying to realise that a rival has a 30% stake in your company" [V] |
| Railroad Tycoon II | Stock market | Its AI will "gut you if given the chance" [V] |
| Rise of Industry | Passive AI companies | "Don't seem to add much beyond being a nuisance" (PC Gamer) [V] |
| Airline Tycoon | Three caricature tycoons, sabotage | Liked for charm; IGN 7.9 [V] |
| Aerobiz Supersonic | Airport slots, fares; one winner | Strategy-heavy, mid reviews [V] |
| Pocket Planes | No rival | Metacritic 78; the main complaint is that success doesn't track skill, not a lack of rivals [V] |

- **Competition itself feels controlling**, whatever the result; winners stay more motivated than losers. Positive feedback for meeting a clear standard largely offsets the sting of losing (Vansteenkiste & Deci 2003) [V].
- No offline game found where the rival keeps acting while you're away [V].

### Decision: the rival is history's airline

- **Who:** an invented period airline per region (real names stay out unless licensed), flying the region's **real historical network on its real dates**, the same network as the heritage ghost.
- **How it works:**
  - It opens routes on history's dates, the same calendar that waits for you while you're away. It never reacts to you and never acts faster while you're away.
  - On a city pair you both serve, passengers split by **service**: speed, comfort, frequency and stops. A better design wins more of the pair. Skill shows (Principle 1).
  - **First there keeps the larger share.** If you open a city before history did, you start at about 70%; if the rival was there first, you start at about 40% and win share with better planes. This makes the history race matter.
  - It **never** blocks a route, buys anything of yours, bankrupts you or takes away what you built (Principle 7).
  - Pooling (milestone B16) lets you share a route with it instead of competing.
- **Personality:** front-page lines and morning-edition items ("Southern Cross Airways opens Sydney–Auckland"), not sabotage.
- **Why it isn't generic:** most tycoons make the rival a second player. Here it's history itself, flying beside you, so racing it and racing history are the same thing.

---

## 3. Network model: transfers and city growth

A Python model in the balance folder (`net.py`, `tests.py`, `starts.py`). The sheet keeps point-to-point formulas; transfers live in the model because they need path-finding. **The Swift simulation must reproduce these results** (Software Design, parity tests); the model is the reference until the Swift sim matches it.

**27 Nov 2026:** the model's files lived in a cloud session's scratch folder and were lost with it. The tables below are the surviving record and the **parity targets for the rebuild** in `tools/balance/` (Development Plan, S2.0). Once rebuilt, the model is master for numbers (Systems Detail, How to read the numbers).

**Rules modelled:**
- Passengers between any two cities you serve take: the same line (nonstop, or staying on board through a stop at 90% of demand) or **one transfer** where two of your lines meet (70% of demand, and only if the detour is under 35%).
- Seats are filled nonstop passengers first, then through passengers, then transfers.
- Fare is the through fare for the real distance, split across legs by distance.
- City levels multiply population: level 2 ×1.15 … level 6 ×1.8 (City levels tab).

**Sydney (1946 demand unless noted)**

| Network | Result |
| --- | --- |
| Skymaster Sydney–Auckland alone | 20% full, **−$60/h** |
| + Dakota feeders to Melbourne and Brisbane (transfers on) | Tasman 37% full, **+$205/h**; 22% of passengers transfer |
| Same, transfers off | Tasman −$60/h; feeders lose money too |
| **One line Melbourne–Sydney–Auckland** (one Skymaster) | **+$412/h**; the Melbourne leg fills (85%) and carries the thin Tasman leg |
| + NZ feeders Auckland–Wellington, Auckland–Christchurch | Tasman +$336/h; the NZ feeders lose money (Wellington's airport was closed 1947–59) |
| Same, cities grown (Sydney 4, Auckland 3, Melbourne 2), 1953 | **Tasman +$1,190/h**, 85% full; 23% of passengers transfer |

**Cairo**

| Network | Result |
| --- | --- |
| First hops with a Dakota | Athens $445/h, Lydda $335/h, Beirut $260/h; Alexandria and Luxor lose (the train wins) |
| Kangaroo slice Rome–Athens–Cairo–Bahrain–Karachi (Skymaster) | $733/h |
| London–Rome–Cairo (Skymaster) plus Cairo spokes | $879/h |

**What this shows**
- **Cairo was never really broken:** the earlier loss came from treating the desert and the closed post-1948 borders like a railway. With the surface link rule (P3) it is the easiest start, as designed.
- **Sydney's Tasman crossing needs building**: feeders, a line through Melbourne, or city growth. That is a good Hard-start puzzle, not a bug.
- **Transfers matter most for thin legs:** they turned a losing Tasman route into a profitable one.
- **Lines (P2) beat transfers** for one plane: no 30% transfer penalty, and the busy leg pays for the thin one.

---

## 4. Lines (P2)

- A route is a **line**: an ordered chain of cities that a plane flies end to end and back (Melbourne–Sydney–Auckland).
- Passengers between any two stops on the line stay on board. Changing between lines is the one transfer.
- **The decision:** where to put the stops. A stop adds passengers and a landing fee and costs time.
- **Why it fits:** drawn on the globe like a Mini Metro line; one gesture; matches real 1950s routes (the Kangaroo road was one line with ten stops).
- **Shemya effect:** a longer-range design lets you drop a stop from a line, as Northwest's Stratocruisers did with Shemya around 1951 [V]. The "shrinking stopovers" story of the era becomes a player action (milestone C7).
- **Status:** tested against pairs + transfers at gate G1. If pairs win, small towns need mail contracts (section 6).

---

## 5. Demand and fares: research numbers now in the sheet

| Input | Old | New | Source |
| --- | --- | --- | --- |
| World air travel growth 1946–57 | ×4 | **×5** (multiplier 1.0 in 1946 → 5.0 in 1957) | ICAO, via Iatrou: about 20 bn passenger-km in 1946 to 103.9 bn in 1957; passengers 18.2 M (1946) → 78 M (1956) [V] |
| Fare where there's no fast surface route | ×1.6 | **×1.7** | New York–London first class 6.4–6.7¢/km against US domestic 3.7¢/km; tourist 4.4–4.8¢ against coach 2.5–2.8¢: about 1.7× [V] |
| Surface link | Water only | **Fast rail / Slow / None** per city pair (P3) | No study gives a train-wins distance; 800 km fast rail and 400 km slow are judgement [U] |
| Populations | Estimates | **UN 1950 urban agglomerations** for 127 cities; census for 11; 4 placeholders | UN WUP 2018 File 12 [V] |
| War-surplus prices | 1/3 of new | Kept at 1/3 (real surplus was 1/5–1/10: C-47 $20–42k, C-54 $75–100k in 1946) | Air Force Magazine, Nov 1946 [V] |
| Load factors | Cap 85% | Kept; real world average was 61–64% (1950–57) | ICAO [V] |
| Liners overtaken on the Atlantic | 1957–58 | Matched in 1957, overtaken for the full year in 1958 | [V], counts not found. The game uses a tuned liner curve (Systems Detail) |
| Rival share | 60% you / 40% rival everywhere | **History's airline:** 100% on pairs only you serve; 70/30 or 40/60 by who was first, then moved by service (P1) | Design decision; **rerun the sheet** |

**Why the 1946 multiplier went up:** with the real 1946 level, every start's first routes barely broke even. The multiplier is now 1.0 in 1946 and grows 5× to 1957, keeping the real growth rate while letting a new airline's first route pay.

**Note:** the Demand tab's Year cell is set to 1946 (changed in the sheet since the last session). The First hour tab uses it.

**27 Nov 2026:** the numbers above now live in the Systems Detail, which is master for numbers until the model is rebuilt. Where a slow surface link existed, the sheet counted it as half of "no fast route"; that rule is retired, and only "none" gets the boost.

---

## 6. First hour: does every start work? (P4, P5)

The **First hour** tab tests each start's nearby hops with one Dakota in 1946.

| Start | Good first routes ($100+/h) | Best | Passes "2 good routes"? |
| --- | --- | --- | --- |
| New York | 5 | Montreal $276/h | Yes |
| Cairo | 3 | Athens $445/h | Yes |
| Amsterdam | 2 (+2 break even) | Berlin $460/h (air corridors only) | Yes |
| Buenos Aires | 3 (+2 break even) | Montevideo $497/h | Yes |
| Bangkok | 3 | Rangoon $460/h | Yes |
| Sydney | 1 (+1 break even) | Melbourne $285/h | **Only with lines** (Brisbane–Sydney–Melbourne, $236/h with two Dakotas) |
| Reykjavík | 0 | All lose $178–205/h | **Yes, with the Skymaster start (P4)** |

- **Reykjavík:** Akureyri had about 7,700 people in 1950, so domestic hops can't fill a 21-seat plane. With a Skymaster, a line New York–Gander–Reykjavík–Glasgow earns **$899/h**. Its start is now the surplus Skymaster and the Atlantic through-stop (P4), the strategy Iceland's own postwar airline became known for *(verify: Loftleiðir's DC-4s and low Atlantic fares)*.
- **Sydney:** Melbourne pays well; Brisbane breaks even ($92/h); a line Brisbane–Sydney–Melbourne with two Dakotas earns $236/h. Acceptable for a Hard start if lines exist (P2). If gate G1 picks pairs, rerun Sydney with mail contracts.
- **Small towns lose money point to point everywhere** (Canberra, Luxor, Frankfurt, Vientiane). Their job is to be stops on lines and level up. If pairs win at G1, add an optional **mail contract** for towns under 100,000 people, a small fixed payment per flight, as real governments paid local airlines through mail rates *(verify CAB local-service mail pay)*.
- **These results predate the history-airline share and ×1.7 fares; rerun them in the rebuilt model (Development Plan, S2.0).**

---

## 7. Runways (P7)

**Handled before:** each plane type has a runway need, parts change it (short-field wings ×0.75, long wings ×1.15), and the city level 2→3 choice "Runway +500 m" exists. **Not handled before:** airports had no Era 3 runway lengths and nothing checked them. The **Runways** tab does.

**Rule (approved):**
- Runway needed = plane's runway × (1 + 6% per 1,000 ft of elevation) × (1.15 if hot).
- If the runway is shorter, the plane takes off **lighter**: its range falls to (runway available ÷ needed). Below 70%, it can't use the airport.
- The light-aircraft rule of thumb is 10% per 1,000 ft (MountainFlying.com, constant-speed propellers) [V]. Supercharged airliner engines lose less power with height, so 6% is used, tuned so that Constellations can use 1950 Johannesburg lightly loaded, as they did *(verify)*.

**Period runway data found [V]:** Kai Tak 1,664 m and 1,450 m (by 1957; 2,550 m runway in 1958). Johannesburg Palmietfontein 1,828 m at 1,557 m elevation (until Jan Smuts, operational 1 Sep 1953). Tempelhof 1,800 m runway built in 1948. El Alto elevation 4,062 m.

**Not found:** most period runway lengths, which live in scanned ICAO and CAA directories. Rows marked "Estimate" in the tab use a class guess (wartime base 2,000 m, prewar city airport 1,500–1,800 m). Aircraft takeoff lengths are also unverified except the DC-7C, about 1,940 m [U]. The authoritative period curves are in FAA AC 150/5325-4A Appendix 1, as images, to be read by hand.

**What it produces:** a Seven Seas can't use Kai Tak fully loaded until the 1958 runway (79% range with the sheet's 2,100 m runway need; **about 86% with the 1,940 m need settled on 27 Nov 2026**); Skymasters fly from Mexico City, Bogotá and Nairobi lighter; Addis Ababa and Salisbury (until 1956) are Dakota country. Real geography becomes a design puzzle: short-field wings, power engines, or a lighter load.

---

## 8. Era ownership: are Era 3's roads and milestones its own? (P6)

### Who owns each road's pioneering story

| Era 1 (1919–29) | Era 2 (1930–39) | Era 3 (1946–57) |
| --- | --- | --- |
| North Atlantic first crossings (Alcock & Brown, NC-4, 1919) | South Atlantic mail (Mermoz 1930; Lufthansa catapult mail 1934) | **Polar route** (SAS, 15 Nov 1954 [V]; Tokyo over the Pole, Feb 1957 [V]) |
| London–Australia (Ross and Keith Smith, 1919) | China Clipper, mid-Pacific (1935) | **Indian Ocean "Wallaby" route** (Qantas, 1 Sep 1952 [V]) |
| Trans-Africa first flights (1920) | First scheduled North Atlantic passengers (1939 flying boats) | **Coral Route** (TEAL, 27 Dec 1951 [V], flying boats throughout) |
| Cairo–Baghdad desert mail (1921) | Empire flying boats; Imperial Airways to Cape Town (1932) [U] | **North Pacific by airline** (Northwest, 15 Jul 1947 [V]) |
| Amsterdam–Batavia (first flight 1 Oct 1924 [V]) | | **Berlin Airlift** (1948–49) |
| Andes, Caribbean, central Pacific (Kingsford Smith 1928) | | **First postwar landplane services** on every ocean (AOA Gander–Shannon, 24 Oct 1945 [V]) |

**The rule (approved):** geography is shared by every era, so Era 3 can fly every road. But Era 3's history milestones and stories are only **Era 3 kinds of firsts**: first by landplane, pressurized, with fewer stops, nonstop, over the Pole, by turboprop. Never "first crossing" of a road an earlier era pioneered. Era 3's real arc is **shrinking stopovers**: Gander and Shannon → round the world → turboprop → over the Pole → "No Goose, No Gander".

### Milestones that overlapped Eras 1–2 (all applied in Milestones Draft 4)

| Milestone | Overlaps | Fix applied |
| --- | --- | --- |
| B1 Wheels up, B2 A proper airline, B3 First passenger abroad, B5 Flag on the tail, B7 Named fleet | Era 1 goals | **Lifetime firsts** |
| B4 First ocean crossing | Era 2's goal and signature moment | Lifetime first |
| A2 Scheduled landplane service across the Atlantic | Happened Oct 1945, before the era starts | Replaced with **"Across the Pacific to Australia by landplane"** (BCPA via Canton Island from 15 Sep 1946 [V]) |
| A6 Europe to Australia in one airline's hands | Era 2's Empire route (1935–38) | Reworded: **"Europe to Australia by landplane on one ticket"** (Qantas Constellation through service, Dec 1947 [V]) |
| A19 South Atlantic by landplane | Era 2 owns the mail pioneers | Kept, as "by landplane" |
| A20 Africa north to south by one airline | Imperial Airways, 1932 (Era 2) | Replaced with **"Tokyo via Alaska"** (Northwest, 15 Jul 1947 [V]) |
| C7 Island chain | Era 2's signature puzzle | Replaced with **"Drop a stop"** |
| C6 Kangaroo road | Era 2 flew it by flying boat | Kept, as "by four-engine landplane" |

---

## 9. Airport research results

Added to the Era 3 Airports doc. Headlines:

- **Not a landplane field in Era 3:** Ísafjörður (no airport until 2 Oct 1960 [V]); Papeete, Aitutaki, Apia (Coral Route flying boats 1951–60 [V]); Faa'a opened 1960.
- **No civil service found:** Frobisher Bay (military; civil from 1963) [V]; **Guam** was closed to civilians without clearance until 1962 [V].
- **Opening dates confirmed:** Vestmannaeyjar 13 Nov 1946; Egilsstaðir gravel runway 1951; Akureyri new airport 5 Dec 1954 (Melgerðismelar strip before); Newcastle (Williamtown) civil 1947, scheduled Feb 1948; East-West Airlines at Tamworth from 1947 (Tamworth–Sydney 23 Jun 1947); Idlewild 1 Jul 1948; Ezeiza 30 Apr 1949; Anchorage International 1951 (Elmendorf before); Narsarsuaq civil DC-4s from 1949 (closed Nov 1958); Sal: Alitalia from 1950; Canton Island: BCPA from 15 Sep 1946, Pan Am from Nov 1946; Shemya: Northwest stop 1947 to about 1951; Haneda: Northwest from 1947, JAL 1951, part returned to Japan 1952 [V].
- **Mid-era airport changes:** Johannesburg Jan Smuts (1 Sep 1953), Singapore Paya Lebar (Aug 1955), Salisbury new airport (1 Jul 1956), Nairobi stays at Eastleigh (Embakasi 1958), Wellington Rongotai closed 1947–59 (Paraparaumu, and flying boats at Evans Bay 1950–54) [V].
- **Still unverified:** Mar del Plata, Recife, Natal, Stephenville, Nouméa, Norfolk Island, Vientiane, Phnom Penh, Shanghai's end date for Western airlines, Seoul. These need a timetable check (timetableimages.com).

---

## 10. What goes next

1. ~~Decide P1–P8~~ **Done 25 Nov 2026** (section 1).
2. **Read the FAA runway curves** (AC 150/5325-4A) by hand for real takeoff lengths; replace the estimate rows.
3. **Timetable pass** on the unverified airports, starting with the rule 1 critical hops; also the history-airline networks for all seven starts.
4. **Rebuild the balance model** in the repo and rerun with ×1.7 fares, the 1.0→5.0 multiplier and the history-airline share; export golden values for the Swift tests (Development Plan, S2.0; Software Design).
5. **Era simulation:** now built in Swift as the simulation bots (Software Design), not in Python: typical, fast and slow players over 24+ days.
6. **Mail contracts** for small towns: only if gate G1 picks pairs.
7. **Prototype**, North Atlantic only: the range ring, wind, routes and the first hour (Development Plan, milestones M0–M2).

**Sources (non-web):** research notes in the balance folder, `research_notes/Era 3 airport history data/` (six files with full tables and links). Lost with the session on 27 Nov 2026; the findings above and in the Airports doc are the surviving record.
