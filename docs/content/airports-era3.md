# Span – Era 3 Airports (1946–57)

Draft 6 · 25 Nov 2026 (27 Nov: coverage checks run against the balance model, not the sheet; 28 Nov: regional towns drawn only where the screen has room; runway ends for the airport view) · Companion to the Era 3 Crossroads Spec. **Every airport needs an open-year check** for 1946–57 civil use before it goes in the data. Known problem cases are marked *(verify)*. Draft 3 applied the airport audit (section 5). Draft 4 deferred the Coral Route and corrected Aden–Bombay. Draft 5 applied the research run (section 6). **Draft 6 records the decisions of 25 Nov evening:** coverage rule 1 is now "2 good first routes" (P5), Reykjavík starts with a Skymaster (P4), and mid-era airport moves are dated runway upgrades on one node (P8 as revised). Full notes and sources are in the Era 3 Research & Model Findings doc. The data schema for the build is in the Software Design doc.

## How the list is built

Three layers, each with a job:

| Layer | Job | Count | Source |
| --- | --- | --- | --- |
| **Home clusters** | Give each of the 7 starts 8–10 short, real hops for the first hour | ~50 | Curated |
| **Ocean roads** | Stepping stones and crossroads candidates on every ocean crossing | ~45 | Curated |
| **World gateways** | Big cities so every continent has demand and a destination | ~75 | Curated |
| **Regional towns** | Fill gaps between curated airports with small airfields, drawn only where the screen has room (Systems Detail 16.2) | As needed | Generated from OurAirports |

Some airports belong to two layers (Cairo is a home cluster and a gateway), so the curated total is **166 unique airports**.

### Keep test (added in Draft 3)

A curated airport must pass at least one:

1. **Demand:** a top city of 1946–57 (roughly the world's ~100 largest metros, or a capital with real air traffic).
2. **Road:** a real stepping stone that makes an ocean, desert or mountain crossing possible.
3. **Start:** needed for a start's first-hour routes (coverage rule 1).
4. **Story:** anchors a milestone, an event charter or a unique terrain puzzle (altitude, short runway, water only).

**Cut test:** within about 350 km of a stronger curated airport that does the same job. A cut airport is **moved to the regional layer, not deleted**: it stays on the map when zoomed in, so real geography stays real.

### Coverage rules

1. **First hour (decided 25 Nov 2026, P5):** every start has **at least 2 good first routes**, meaning a profit of $100+ per flight hour with its starting plane in 1946, checked by the first-hour golden test (Systems Detail 17) against the balance model (Development Plan, S2.0). (Replaces "at least 4 hops under 600 km": hops that exist but lose money don't help a new player.) With Reykjavík's Skymaster start (P4), its Atlantic line passes; Sydney passes if multi-stop lines ship (Brisbane–Sydney–Melbourne), and needs a rerun if gate G1 picks pairs.
2. **First ocean:** every start has a real ocean or desert crossing within its first 2 hours, with a "just beyond" gap.
3. **Two roads:** every ocean has at least 2 competing roads, each with 2 or more crossroads candidates.
4. **No dead continents:** every inhabited continent has at least 3 gateways.
5. **Phone legibility:** no more than about 25 curated airports inside any 2,000 km circle; regional towns fill the rest only where the screen has room. The data build also reports, for information, the smallest spacing between curated airports at zoom 1 and 2 on an iPhone 13; the tap test on the phone (Systems Detail 16.3; Development Plan S1.6 and S3.1) decides whether a region needs a cut.
6. **Roads unfold (decided 30 Nov 2026):** on every road in section 2, each stepping stone is charted or just beyond from the one before it, in the road's direction, for the best stock design (extra tanks allowed) of the longest-range type open on that stone's open date. A player who reaches one stone always sees the next (GDD, Reach is the map). The Coral Route is exempt while deferred.

The build checks rules 3–5 automatically on every data build, rule 1 against the balance fixtures (Software Design, data tests), and rule 6 as a JBCore golden test over the roads, which become data at S3.1 (it needs the wind and range rules).

### Data fields

Each airport row carries: coordinates, elevation, terrain traits, role tags, per-era open and close years, **a dated list of base runway lengths and display names** (one entry for most airports; several where the city got a new airport mid-era, section 4), runway surface, a flag for whether each runway value is period, estimate or modern, water base, **population by era** (UN 1950 urban agglomerations, for demand), the **surface link** to its neighbours (fast rail, slow, none), a **hot** flag for the runway rule, a **successor**: the airport that inherits it if history closes or replaces it at an era change (spec section 7), and **runway ends** for each dated entry (from OurAirports `runways.csv`; the drawn length is the period base length), for the airport view's field plan (Systems Detail 16.5) *(verify coverage)*.

### Role tags

- **S:** flagship start
- **H:** home cluster
- **X:** crossroads candidate (an ocean or desert stepping stone)
- **G:** world gateway (big demand)
- **I:** island
- **B:** wartime base (long runways, few people), which offers Engineering or Ocean control
- **R:** refuel only: a military field with no civil passengers in Era 3; your planes can stop, but it generates no demand
- **W:** water only in Era 3 (flying boats and floatplanes)

---

## 1. Home clusters (the seven starts)

Distances are great-circle values from the audit script, rounded.

### New York (Easy)

| Airport | Tags | Distance from start | Why it's here |
| --- | --- | --- | --- |
| New York (LaGuardia; Idlewild from 1 Jul 1948) | S G | — | Biggest demand on the map |
| Philadelphia | H | 150 km | The first airmail stop; 3rd-largest US city in 1950 |
| Boston | H G | 300 km | Short, busy, and the gateway to the north |
| Washington | H G | 340 km | The other end of the first airmail route |
| Montreal | H G | 540 km | First international hop |
| Toronto | H G | 590 km | Second border hop, into the Great Lakes |
| Cleveland | G | 650 km | 7th-largest US city in 1950; home of the National Air Races |
| Bermuda | X I | 1,250 km | First open-water gap; the southern road begins here. Flying boats until 1948, then landplanes |
| Chicago | G | 1,150 km | The interior's big prize |

### Cairo (Easy)

| Airport | Tags | Distance | Why it's here |
| --- | --- | --- | --- |
| Cairo | S G | — | Three continents meet |
| Alexandria | H | 180 km | First hop (the train wins it: a stop, not a route) |
| Lydda | H G | 390 km | First border crossing; no surface route after 1948 |
| Luxor | H | 510 km | Up the Nile: tourism demand |
| Beirut | H G | 560 km | Levant gateway |
| Aswan | H | 690 km | End of the Nile hop chain |
| Jeddah | X G | 1,240 km | The Hajj: the biggest seasonal demand surge in the region, and the road to Aden |
| Baghdad | X G | 1,300 km | The desert crossing: Era 1's ploughed furrow returns as history |
| Khartoum | X | 1,600 km | The road south to Africa |

### Amsterdam (Medium)

| Airport | Tags | Distance | Why it's here |
| --- | --- | --- | --- |
| Amsterdam | S G | — | Tiny home market, every route international |
| Brussels | H G | 160 km | First border |
| Frankfurt | H G | 370 km | Into the continent |
| London | H G | 370 km | The first route the real airline flew |
| Hamburg | H G | 380 km | North Sea hop |
| Paris | H G | 430 km | Big demand |
| Berlin | H G | 590 km | Through the air corridors; the airlift |
| Copenhagen | H G | 630 km | The way north, and later the polar road |
| Prestwick | X | 820 km | Where the Atlantic begins |

The Netherlands has no domestic hop in Era 3: Rotterdam's airport was destroyed in the war and its replacement only opened in October 1956. That suits a start whose identity is "every route is international". Rotterdam can return as a regional town in 1956.

### Buenos Aires (Medium)

| Airport | Tags | Distance | Why it's here |
| --- | --- | --- | --- |
| Buenos Aires (Ezeiza from 30 Apr 1949) | S G | — | South Atlantic gateway |
| Montevideo | H G | 230 km | Across the river: first border |
| Rosario | H | 300 km | Pampas demand |
| Mar del Plata *(verify)* | H | 360 km | Argentina's summer resort: holiday demand |
| Bahía Blanca | H | 540 km | Start of the Patagonian mail road |
| Córdoba | H | 650 km | Interior hop |
| Porto Alegre | H | 860 km | Into Brazil |
| Mendoza | H | 980 km | At the foot of the Andes |
| Asunción | H | 1,040 km | North up the river |
| Santiago | H G | 1,140 km | Over the Andes: a runway-and-altitude puzzle |
| Comodoro Rivadavia | H | 1,150 km | Patagonia: oil-town demand |
| Rio de Janeiro | G | 1,970 km | The road north to Recife and the ocean |

### Bangkok (Medium)

| Airport | Tags | Distance | Why it's here |
| --- | --- | --- | --- |
| Bangkok (Don Mueang) | S G | — | Crossroads of Asia |
| Vientiane *(verify)* | H | 500 km | Up the Mekong |
| Phnom Penh *(verify)* | H | 530 km | Short international |
| Chiang Mai | H | 570 km | Northern hop |
| Rangoon | H G | 590 km | West toward India |
| Saigon | H G | 750 km | Indochina gateway |
| Penang | H | 920 km | Down the peninsula |
| Singapore (Kallang; Paya Lebar from Aug 1955) | X G | 1,430 km | The gate to the Indies and Australia |
| Calcutta | G | 1,640 km | The road to Europe |
| Hong Kong | G | 1,720 km | Kai Tak's 1,664 m runway: a famous puzzle until 1958 |

Under the new rule 1, Bangkok passes comfortably: Rangoon, Saigon and Phnom Penh all pay. If Vientiane and Phnom Penh both fail their open-year check, Rangoon and Saigon still give 2 good routes.

### Reykjavík (Hard)

| Airport | Tags | Distance | Why it's here |
| --- | --- | --- | --- |
| Reykjavík | S | — | Tiny market, perfect position |
| Keflavík | X B | 40 km | The big wartime base next door; a crossroads waiting to happen |
| Vestmannaeyjar | H | 110 km | Island hop; airport opened 13 Nov 1946 |
| Ísafjörður | H W | 220 km | **Water only in Era 3**: no landplane airport until 2 Oct 1960 |
| Akureyri | H | 250 km | Domestic demand. Wartime strip at Melgerðismelar until the new airport opened 5 Dec 1954 (a dated runway upgrade) |
| Egilsstaðir | H | 380 km | East coast; gravel runway from 1951 |
| Narsarsuaq | X B | 1,250 km | Greenland: the first ocean gap west. Civil DC-4 traffic from 1949; base closed Nov 1958 |
| Søndre Strømfjord | X B | 1,250 km | Later the polar road |
| Prestwick | X | 1,370 km | First gap east |
| Copenhagen | G | 2,100 km | The real Iceland–Scandinavia link |

Reykjavík is the hardest start because its home cluster is thin: Akureyri had about 7,700 people in 1950, so no domestic hop fills even a Dakota. **Decided (P4):** Reykjavík starts with a war-surplus Skymaster instead of a Dakota. A line New York–Gander–Reykjavík–Glasgow earned $899/h on the balance sheet; with pairs only, Reykjavík–Prestwick and Reykjavík–Gander must each be checked against rule 1.

### Sydney (Hard)

| Airport | Tags | Distance | Why it's here |
| --- | --- | --- | --- |
| Sydney (Mascot) | S G | — | End of the Kangaroo road |
| Newcastle (Williamtown) | H | 140 km | Coastal hop; civil from 1947, scheduled flights from Feb 1948 |
| Canberra | H | 240 km | The capital |
| Tamworth | H | 320 km | Home of East-West Airlines, formed 1946; first Tamworth–Sydney service 23 Jun 1947 |
| Albury *(verify)* | H | 450 km | Where KLM's Uiver landed in the 1934 race: a heritage link to the Amsterdam start |
| Melbourne | H G | 710 km | The big domestic route |
| Brisbane | H G | 750 km | North up the coast |
| Hobart | H | 1,040 km | First water crossing (Bass Strait) |
| Adelaide | H | 1,160 km | Long domestic |
| Norfolk Island | X I | 1,700 km | Pacific stepping stone *(verify landplane service)* |
| Auckland | G | 2,160 km | The Tasman crossing |
| Darwin | X | 3,150 km | The top end, where the Kangaroo road leaves Australia |

---

## 2. Ocean roads and crossroads candidates

Each road lists its stepping stones in order. **X** marks the towns that can become a crossroads. Which era owns each road's pioneering story is in the Findings doc (section 8); Era 3's milestones on these roads are landplane, pressurized, fewer-stop or nonstop firsts.

| Road | Stepping stones | Notes |
| --- | --- | --- |
| **North Atlantic, north** | New York / Boston → Gander X / Goose Bay X → Shannon X / Prestwick X → London / Paris / Amsterdam | The classic road; the wind puzzle is sharpest here. First postwar landplane service: an American Overseas Airlines DC-4 via Gander and Shannon, 24 Oct 1945 |
| **North Atlantic, far north** | Montreal → Goose Bay X → Frobisher Bay R → Narsarsuaq X → Keflavík X → Prestwick / Copenhagen | Hops of 1,200–1,300 km: colder, fewer people, no big gap. Frobisher Bay was military only in Era 3, so it's a refuel stop with no passengers |
| **North Atlantic, south** | New York → Bermuda X → Santa Maria X → Lisbon → Madrid / Paris / Rome | Warm, holiday demand. KLM first linked New York via Santa Maria on 21 May 1946 |
| **South Atlantic** | Rio → Recife X → Sal X / Dakar X → Las Palmas X / Casablanca → Lisbon / Madrid | Buenos Aires' road to Europe. Recife–Dakar is about 3,190 km: a stock Skymaster reaches with only about 4% to spare. Alitalia DC-4s used Sal from 1950 |
| **Polar** | Copenhagen / Oslo → Søndre Strømfjord X → Winnipeg X → Los Angeles / Seattle | The 1954 milestone *(verify the exact SAS stops)* |
| **Polar to Asia** | Copenhagen → Anchorage X → Tokyo | The 1957 milestone (SAS, from 24 Feb 1957) |
| **Kangaroo road** | London → Rome → Cairo / Lydda → Bahrain X → Karachi X → Calcutta → Bangkok X / Rangoon → Singapore X → Jakarta → Darwin X → Sydney | Cairo, Bangkok and Sydney all sit on it; the third Era 3 heritage challenge |
| **Red Sea and Arabian Sea** | Cairo → Jeddah X → Aden X → Bombay / Karachi; Addis Ababa and Nairobi feed Aden | The rival to the Gulf leg of the Kangaroo road. Aden–Bombay (about 3,050 km) is *not* a "just beyond" gap: a stock Skymaster clears it both ways with about 10% to spare |
| **Pacific, central** | San Francisco / Los Angeles → Honolulu X → Canton Island X / Wake X → Nadi X → Sydney / Auckland | The long ocean hops. Canton Island: BCPA from 15 Sep 1946 (milestone A2), Pan Am from Nov 1946 |
| **Pacific, mid-north** | Honolulu → Midway X → Wake X → Tokyo | Pan Am's island chain; Midway was a Pan Am Stratocruiser technical stop in the early 1950s. Wake–Tokyo is about 3,190 km: a real "just beyond" gap, since a stock Skymaster falls about 1% short into the wind and extra tanks fix it |
| **Pacific, north** | Seattle / Vancouver / Minneapolis → Edmonton → Anchorage X → Shemya X → Tokyo | Northwest Orient from 15 Jul 1947 (milestone A20). Shemya was a real stop until longer-range planes overflew it around 1951: the "drop a stop" moment (milestone C7) |
| **Coral Route** *(deferred)* | Auckland → Nadi (water base at Suva until 1954) → Apia X W → Aitutaki X W → Papeete X W | Water only: TEAL flew it with Solent flying boats from 27 Dec 1951 to 15 Sep 1960, because Papeete had no airstrip. **Deferred to when Era 2 ships.** In the first edition its islands are on the map but unserved |
| **Indian Ocean** | Perth → Cocos Islands X → Mauritius X → Johannesburg | Qantas "Wallaby" route from 1 Sep 1952 (milestone A11). The Red Sea road is the second Indian Ocean road (rule 3) |
| **Trans-Africa** | Cairo → Khartoum X → Nairobi X → Salisbury X → Johannesburg → Cape Town | Desert and highlands: altitude puzzles (see the Runways tab). Salisbury closes the old Nairobi–Johannesburg gap; at about 1,950 km it is too far for a stock Dakota (24% short) but easy for a Skymaster |
| **Andes** | Lima → La Paz X → Buenos Aires / Santiago | La Paz (4,062 m) is the hardest runway on the map |
| **Caribbean** | Miami → Havana / Nassau → San Juan X / Kingston → Port of Spain X → Caracas | Short island hops |

---

## 3. World gateways (by region)

These give every continent demand and a destination. Airports already listed above aren't repeated.

- **North America:** Detroit, Minneapolis, St. Louis, Houston, Denver, Atlanta, Miami, New Orleans, Los Angeles, San Francisco, Seattle, Vancouver, Edmonton, Winnipeg, Halifax, Whitehorse
- **Mexico, Central America and the Caribbean:** Mexico City, Guatemala City, Panama, Havana, Nassau, Kingston, San Juan, Port of Spain
- **South America:** Caracas, Barranquilla, Bogotá (Techo until 1959), Lima, La Paz, São Paulo, Belém
- **Europe:** Dublin, Oslo, Stockholm, Helsinki, Zurich, Vienna, Milan, Rome, Madrid, Lisbon, Athens, Prague, Warsaw, Moscow (greyed until 1956)
- **Africa:** Casablanca, Algiers, Tripoli, Kano, Lagos, Accra, Léopoldville, Addis Ababa, Nairobi, Salisbury, Johannesburg, Cape Town
- **Middle East:** Istanbul, Tehran, Baghdad, Bahrain, Jeddah, Aden
- **South and East Asia:** Karachi, Delhi, Bombay, Colombo, Jakarta, Manila, Taipei, Tokyo, Okinawa (closed for rebuilding 1952–54), Shanghai and Peking (both open for all of Era 3; see section 4)
- **Oceania and Pacific:** Perth, Wellington (see section 4), Nouméa, Midway. **Guam** is refuel-only (R): civilians needed military clearance until 1962

---

## 4. Known problem cases

| Case | Problem | Decision or proposal |
| --- | --- | --- |
| Shanghai after 1949 | Closed to Western airlines in reality (Northwest suspended Shanghai in 1949) | **Decided:** stays open for all of Era 3, because closures only happen at era changes. At the Era 4 change the player chooses: transfer routes, level and identity to Hong Kong, or close it for a government payout. Real precedent: the airlines moved their fleets and workshops to Hong Kong's Kai Tak in 1949 |
| Peking after 1949 | Same as Shanghai | **Proposal:** same rule as Shanghai. Open question: its successor at the Era 4 change. Hong Kong is already Shanghai's successor; Tokyo or a payout-only close are the alternatives |
| Moscow | No Western airline flew there until Finnair opened the route in 1956 (Convair 440, twice weekly) | Greyed out until 1956, then opens on its date like any dated thing *(verify the exact day)* |
| Seoul | The Korean War (1950–53) is inside Era 3 and conflicts with "No combat" | Not added. Open question in the GDD |
| Berlin | Only reachable via air corridors | Fine for Era 3: surface link "none", so it's one of Amsterdam's best first routes. The airlift challenge uses a separate small map |
| Tokyo before 1952 | Haneda was US-controlled; Northwest flew in from 1947, Japan Air Lines began in 1951, and part of Haneda was returned to Japan in 1952 | Open to the player from 1946 |
| **Airports that move within a city mid-era** | New York Idlewild (1 Jul 1948), Buenos Aires Ezeiza (30 Apr 1949), Anchorage International (1951), Johannesburg Jan Smuts (operational 1 Sep 1953), Akureyri (5 Dec 1954), Singapore Paya Lebar (Aug 1955), Salisbury new airport (1 Jul 1956) | **Decided (P8 as revised, 25 Nov 2026):** one node per city. Its base runway and display name change on the date; routes, level, identity and keepsakes stay. Runway extensions the player bought add on top of the new base. Every change is shown on the airport card and in "Coming next" from the start of the era. Not a closure. In the airport view the new field becomes the plan and the old one stays as a faint outline with its name and years (Systems Detail 16.5) |
| Wellington | Rongotai was closed from 27 Sep 1947 to 25 Oct 1959; Paraparaumu took most flights, and TEAL flying boats used Evans Bay 1950–54 | Wellington's landplane airport is Paraparaumu for most of Era 3 (a dated runway and name entry) |
| Refuel-only fields | Frobisher Bay (military; civil only from 1963), Guam (military clearance until 1962) | Tag R: your planes can refuel there, but they generate no passengers. They count for the 60-minute band |
| Small Icelandic fields | Ísafjörður had no landplane airport until 1960 | Tag W. The others are confirmed landplane fields (section 1) |
| Norfolk Island, Midway, Cocos | Limited civil use | Midway confirmed as a technical stop; Cocos confirmed for the 1952 Wallaby route; Norfolk Island still *(verify)* |
| Coral Route islands | Papeete, Aitutaki and Apia were water only in Era 3 | **Decided:** tag W; the route is deferred until Era 2 ships. Papeete gets a runway at the Era 4 change (Faa'a opened in 1960) |
| Countries and cities changing names | Batavia/Jakarta, Ceylon, Léopoldville, Salisbury, Peking | Use the period name in Era 3; the data file stores both. Use period airport names too: Idlewild, Elmendorf before 1951, Techo |
| Airports replaced in later eras | Croydon → Heathrow, Kai Tak (1998), Don Mueang (2006) | Each gets a successor in the data; same player choice at the era change |

---

## 5. Airport audit (25 Nov 2026)

Ran the keep test and the cut test on all 167 curated airports, then computed real distances to check the coverage rules before and after.

### What the audit found

- **Two starts already broke the old rule 1.** Buenos Aires had only 3 hops under 600 km; Sydney had only 2. Both were fixed below. (Rule 1 has since changed to "2 good first routes".)
- **Rule 5 was not broken** (the densest circle, around Amsterdam, held 22). The cuts are about redundancy, not legibility. After the audit the densest circle holds 16, which leaves room for future additions in Europe.
- **The list was mis-weighted, not bloated.** Western Europe and the US Northeast had near-duplicates; the Middle East, East Africa, Eastern Europe and the south Pacific had real gaps. The total barely moves (167 → 166).

### Cut: moved to the regional layer (23)

| Airport | Reason | Covered by |
| --- | --- | --- |
| Albany | Filler; 235 km from New York | Boston, Montreal |
| Pittsburgh | Cleveland was the bigger city in 1950 and the two are 170 km apart | Cleveland |
| Kansas City | St. Louis was nearly twice its size in 1950 | St. Louis |
| Dallas | Houston was bigger in 1950 and has the Gulf, oil and the road to Mexico | Houston |
| Fairbanks | 420 km from Anchorage, which does the crossroads job | Anchorage |
| Stephenville | Third Newfoundland airport, 295 km from Gander | Gander |
| Rotterdam | No airport until October 1956 | Amsterdam (returns as regional in 1956) |
| Düsseldorf | 180 km from Amsterdam, 190 km from Frankfurt | Frankfurt, Brussels |
| Glasgow | 41 km from Prestwick | Prestwick |
| Manchester | 240 km from London | London |
| Munich | Between Frankfurt, Zurich and Vienna | Zurich, Vienna |
| Geneva | 230 km from Zurich | Zurich |
| Nice | Riviera package holidays are an Era 4 story | Milan, Rome |
| Barcelona | Madrid does Spain's gateway job | Madrid |
| Port Said / Ismailia | No real civil airport | Cairo |
| Amman | Small in Era 3; 100 km from Lydda | Lydda, Beirut |
| Dhahran | 48 km from Bahrain | Bahrain |
| Basra | Bahrain does the Gulf stop; Baghdad does the desert | Bahrain, Baghdad |
| Entebbe | 500 km from Nairobi, the bigger city | Nairobi |
| Quito | Bogotá already gives the altitude puzzle; La Paz now gives the extreme one | Bogotá, La Paz |
| Natal | Recife was the civil stop and is only about 170 km further from Dakar | Recife |
| Lajes | Santa Maria was the Azores' civil airport | Santa Maria |
| Cold Bay | Shemya does the Aleutian job | Shemya |

### Added (22)

| Airport | Test passed | Why it shouldn't have been missing |
| --- | --- | --- |
| Moscow | Demand, Story | One of the world's largest cities; greyed until Finnair's first Western service in 1956 |
| Prague | Demand | Central Europe's crossroads; served by Western airlines |
| Warsaw | Demand | The only big gateway east of Berlin before Moscow opens |
| Tehran | Demand, Road | A major capital, and a start point of the Hajj airlift from 1948 |
| Jeddah | Road, Story | The Hajj: a natural event charter on real geography |
| Aden | Road | Red Sea crossroads; makes the second Indian Ocean road |
| Addis Ababa | Demand, Story | Ethiopian Airlines' first flight, Addis Ababa–Asmara–Cairo in a DC-3, on 8 April 1946: a perfect opening-week history marker for the Cairo start |
| Salisbury | Road | Closes the 1,950 km gap between Nairobi and Johannesburg |
| Cape Town | Demand | The tip of Africa; South Africa's second city |
| La Paz | Road, Story | The highest major airport in the world: the map's hardest runway puzzle |
| Peking | Demand | China's capital; same rule as Shanghai |
| Houston | Demand | Replaces Dallas |
| St. Louis | Demand, Story | Replaces Kansas City; 8th-largest US city in 1950, and the Spirit of St. Louis |
| Papeete | Road, Story | End of the Coral Route (1951); water only; served once Era 2 ships |
| Aitutaki | Road | Coral Route stop; served once Era 2 ships |
| Apia | Road | Coral Route stop (from 1952); served once Era 2 ships |
| Wellington | Demand | New Zealand's capital; flown via Paraparaumu, with TEAL flying boats to Sydney from 1950 |
| Midway | Road | Pan Am's mid-Pacific chain; confirmed technical stop |
| Frobisher Bay | Road | Gives the far-north road an even chain of hops; refuel-only (R) |
| Mar del Plata | Start | Fixed Buenos Aires' old rule 1 breach |
| Tamworth | Start | Fixed Sydney's old rule 1 breach; confirmed |
| Albury | Start, Story | Fixed Sydney's old rule 1 breach; the Uiver link to Amsterdam *(verify Era 3 service)* |

### Considered and not added

These stay in the regional layer unless a later need appears.

- **Ottawa, Baltimore:** within 160 km and 55 km of Montreal and Washington.
- **Cincinnati, Portland, Salt Lake City:** covered by Cleveland/Chicago, Seattle and Denver.
- **Santo Domingo, Port-au-Prince:** the Caribbean road already works without them.
- **Budapest, Belgrade, Bucharest:** Vienna, Prague and Athens cover the region; revisit if an eastern Europe road is wanted.
- **Osaka:** big, but a Japanese domestic hop no start can use in Era 3. Revisit for a later Asian start.
- **Kuala Lumpur:** a modest town in 1946; Penang was the historic stop. Revisit for Era 4 (capital from 1957).
- **Hanoi:** the Indochina War runs through most of Era 3.
- **Dhaka:** 250 km from Calcutta.
- **Madras:** a fair candidate; Colombo and Bombay cover the job for now.
- **Kuwait, Tunis, Mombasa, Monrovia:** each is near a curated airport doing the same job.
- **Ascension, Port Moresby, Christchurch, Madeira:** no road needs them yet; Ascension's civil use in Era 3 is doubtful.

### Coverage after the audit

| Start | Hops under 600 km | Good first routes (balance sheet, 1946) |
| --- | --- | --- |
| New York | 5: Philadelphia, Boston, Washington, Montreal, Toronto | 5 |
| Cairo | 4: Alexandria, Lydda, Luxor, Beirut | 3 (with Athens) |
| Amsterdam | 6: Brussels, Frankfurt, London, Hamburg, Paris, Berlin | 2 |
| Buenos Aires | 4: Montevideo, Rosario, Mar del Plata, Bahía Blanca | 3 (with Córdoba) |
| Bangkok | 4: Vientiane, Phnom Penh, Chiang Mai, Rangoon | 3 (with Saigon) |
| Reykjavík | 4 landplane: Keflavík, Vestmannaeyjar, Akureyri, Egilsstaðir (Ísafjörður is water only) | 0 with a Dakota; passes with the Skymaster start (P4) on its Atlantic line |
| Sydney | 4: Newcastle, Canberra, Tamworth, Albury | 1 point to point (Melbourne); passes with the Brisbane–Sydney–Melbourne line |

### Balance sheet check (25 Nov 2026)

The audit's new legs were tested on the Route tests tab:

| Leg | Plane | Worst-direction margin | Verdict |
| --- | --- | --- | --- |
| Recife–Dakar (replaces Natal–Dakar) | Skymaster | +4% | Just reaches: a good "just beyond" |
| Aden–Bombay | Skymaster | +10% | Comfortable, not "just beyond" |
| Wake–Tokyo | Skymaster | −1% | Short into the wind; extra tanks give +11% |
| Nairobi–Salisbury | Dakota | −24% | Out of range |
| Nairobi–Salisbury | Skymaster | +72% | Easy |

These five legs become golden tests in the code (Software Design, testing).

---

## 6. Research run (25 Nov 2026)

What was checked, and against what. Full tables and links are in the Findings doc; the balance folder's research notes were lost on 27 Nov 2026, so the Findings doc and this doc are the surviving record.

| Area | Result | Confidence |
| --- | --- | --- |
| Open years and civil service | 17 airports confirmed with sources, about 30 from background knowledge only | Mostly medium (Wikipedia plus airline histories) |
| Populations | UN 1950 urban agglomerations for 127 cities; census figures for 11; 4 placeholders (Comodoro Rivadavia, Luxor, Suva, Nouméa) | High for UN values |
| Period runway lengths | Found for Kai Tak, Palmietfontein and Tempelhof only; the rest need scanned period directories | Low coverage |
| Elevations | El Alto confirmed; others need an OurAirports check | Medium |

**Still to verify:** Mar del Plata, Recife, Natal, Stephenville, Nouméa, Norfolk Island, Vientiane, Phnom Penh, Albury, the exact SAS polar stops, Shanghai's end date for Western airlines, Moscow's exact first-service day, and the new-airport runway lengths for the seven mid-era upgrades.

---

## Next steps

1. Timetable pass (timetableimages.com) on everything still *(verify)*, starting with Vientiane, Phnom Penh, Mar del Plata and Albury.
2. Data script: pull coordinates, elevation and runway length from OurAirports for all 166, compute every pairwise distance, flag which runway values are modern, and run the automatic coverage checks (rules 3–5).
3. Add all 166 cities, with populations and surface links, to the airports data (`data/airports_era3.csv`), and rerun the first-hour check in the balance model (Development Plan, S2.0).
4. Add the dated runway entries for the seven mid-era upgrades.
5. Pull runway ends from OurAirports `runways.csv` for the 166 and each dated entry, and list the airports where they're missing (Kai Tak and other closed fields first), before S4.5.

---

## Open items

- [x] ~~Rule 3 breach, Pacific~~: mid-north chain added.
- [x] ~~Rule 3 breach, Indian Ocean~~: Red Sea and Arabian Sea road added.
- [x] ~~Rule 3 breach, Arctic~~: Frobisher Bay added to the far-north road (as refuel-only).
- [x] ~~Trans-Africa gap~~: Salisbury added.
- [x] ~~Rule 4 weak spot~~: Addis Ababa, Cape Town and La Paz added.
- [x] ~~Missing big-demand cities~~: decided in the audit (section 5).
- [x] ~~Coral Route needs a flying boat~~: deferred to when Era 2 ships.
- [x] ~~Aden–Bombay "just beyond" claim~~: corrected.
- [x] ~~Icelandic fields~~: checked; Ísafjörður is water only.
- [x] ~~Reykjavík and Sydney first hour~~: P4 and P5 decided.
- [x] ~~Mid-era airport moves~~: P8 decided as dated runway upgrades.
- [x] ~~Hajj event charter~~: in the Systems Detail event list.
- [ ] **Peking's successor** at the Era 4 change (section 4).
- [ ] **Seoul and the Korean War:** decide whether it appears outside 1950–53.
- [ ] **Red Sea road range puzzle:** if this road should have its own "just beyond" moment, find it on a Dakota-sized leg (for example Jeddah–Aden or Aden–Addis Ababa) in the balance model.
- [ ] **Runway ends** for the airport view: coverage in OurAirports for the 166, including closed fields *(verify)*.
