# Span – Design Language

Decided 30 Nov 2026 (Felipe, after the direction studies). This doc holds the principles and the plan for how Span looks, moves, sounds and responds, in every era. It sets **rules and intent, not finished artwork**: the Era 3 style bible (Development Plan S6.1) turns it into exact values. Numbers still to tune are marked [tune]; sources [V] verified, [U] unverified, *(verify)* to check.

**Where things live.** This doc is master for the look and feel. The GDD keeps the summary and the dated decision (Art direction and UI). Exact behaviour and numbers go to the Systems Detail (16.7 for night and light); the slices are in the Development Plan (S1.7 light spike, S5.6 paint). The exploration behind it is in the Design Thread Directions doc and the [studies canvas](https://claude.ai/artifact/DvXBJskXZdxsTgEbU3wm8k).

---

## 1. The idea

> **The era prints the world. Your airline is light.**

Every era before screens could only print a map. Nothing on a 1950 atlas plate moves, glows or answers your touch. So the art splits cleanly into three layers:

| Layer | What's in it | Changes by era? |
| --- | --- | --- |
| **World (ink)** | Paper, sea, land, coastlines, graticule, place names, committed routes, history's ghost network, front pages, keepsakes | **Yes.** Each era is drawn the way that era drew the world |
| **Signal (light)** | Whatever is alive now: night and day, your cities' lights, planes in flight, the ring while planning, what you can just reach, a route being drawn | **No.** The thread: the same light in every era, with its own history |
| **Instrument (glass)** | What your hand touches: cards, buttons, numbers, gestures, sound, haptics | **No.** Today's iPhone, in every era |

What players should feel: history is a beautiful printed object, and their airline is alive on top of it. The modern parts never look like a 2026 app pasted onto 1950 paper. They are the things print could never do: move, glow and respond.

**Why this and not the alternatives.** The genre's look is taken: Fly Corp sells on a clean minimalist map and a new Steam airline game uses a cozy hand-drawn world (Directions doc, section 2). The subject is ours: the air age, navigation and light. Aviation's own history is a history of light: lit airways from 1923, night airmail from 1 July 1924, and a peak of 2,112 beacons in 1946 [V] (Directions doc, section 2).

---

## 2. The charter (eight rules)

Every screen, asset and slice is checked against these, the way features are checked against the ten principles.

1. **The era prints; the thread lights.** Anything static is ink in the era's style. Anything live is light.
2. **What you built becomes ink.** A route is light while you draw it and ink once it opens. Era changes re-ink your network; they never erase it (Principle 7).
3. **One light.** One warm light colour in every era, used only for live things that are yours or that you can act on. Light differs from ink by brightness and motion, never by hue alone.
4. **Night is real, on the game's clock.** The day–night line follows game time (section 3.2). Night is a tint over the ink, never black; geography always stays readable (Principle 1).
5. **Nothing pops.** Things arrive by being drawn or lit, in 0.3 s or less outside ceremonies [tune]. Any touch completes an animation. Reduce Motion fades instead.
6. **The instrument is today's iPhone.** Cards are glass (material before iOS 26), numbers are in system type with Dynamic Type, and gestures are the ones already decided. Era type never carries a number the player must read.
7. **Same rhythm, new instrument.** Each event kind keeps one sound rhythm and one haptic for the whole game; only the timbre changes per era.
8. **Every choice is visible.** A part you fit, a paint you choose or a building you buy shows up on the plane, the plan or the globe, at once.

---

## 3. Light (the Signal layer)

### 3.1 What glows, brightest first

| Rank | What | How [tune] | When |
| --- | --- | --- | --- |
| 1 | The route you're drawing | A bright pen line with a glowing head, drawn under your thumb | While drawing |
| 2 | Cities **in reach** | The brightest city lights: everything this plane can fly to | While planning |
| 3 | The range ring | A thin lit arc with a soft halo | While planning |
| 4 | **Just beyond** cities | Lit, but dimmer than in reach, and named with the gap (+100 km): the light says "almost", the label says how far | While planning |
| 5 | Your cities | A point of light sized by passengers this year (log scale), at night only; a ringed ink dot by day | Always |
| 6 | Your planes in flight | A spark with a short fading trail, positions from sim time | Always |
| 7 | History's airline | Faint lights at its cities, at night only | Browsing, zoom ≥ 1.5 (16.2) |
| 8 | Every other charted airport | Its printed dot only. Never lit | — |

Nothing else glows: no decorative arcs, sparkles, bloom on buttons or glowing UI chrome. This keeps the light meaningful, and keeps it away from the generic "global network" stock look.

**Beyond the light (decided 30 Nov 2026).** A city just beyond your whole network, while you're not planning, is ink, not light: an open ring, named with its gap. Uncharted cities aren't drawn at all; the era's coastlines are (GDD, Reach is the map).

### 3.2 Night and day

- **The clock (decided 30 Nov 2026, replacing "real UTC time").** The time of day comes from **sim time**: one full day every game day, 2,880 ÷ 365 ≈ 7.9 fh (about 7.9 real minutes). The season (the sun's latitude) comes from the **calendar date**, so the Arctic gets midnight sun in June. Both are pure functions, so the sun lives in JBGeo and is tested on Linux.
- **It's ambience only.** Night never changes play: planes fly around the clock in Era 3 (Systems Detail 1.1). Era 1, where night flying is the puzzle, will reuse the same sun.
- **The look.** Night is a tint of the era's night colour over the ink (Era 3: about 58% [tune]), with a soft twilight band about 6° wide [tune]. Coastlines, names and routes stay readable at night; names on the night side switch to a light ink.
- **Calm.** At about 7.9 minutes a day, the line moves about 0.8° a second. The phone test decides if that's calm or distracting [tune]; if needed, only the twilight's softness changes, not the clock.
- **Reduce Motion.** The night is drawn where it is, and updates only when the camera rests or the app returns.

### 3.3 The light across six eras (ideas, to choose later)

The light has its own history, so the thread tells a story too. **Only Era 3 is decided.** The other rows are ideas from the 30 Nov 2026 research, to be chosen when each era is designed (decided 30 Nov 2026).

| Era | What the light is | Basis |
| --- | --- | --- |
| 1919–29 | Rotating beacons along your lit airways (the beacon chains are Era 1's puzzle); city glow barely exists | Lit airways from 1923; night airmail from 1924 [V] |
| 1930–39 | Beacons, plus faint radio-range beams around your hubs | Radio ranges overlaid the airways [V] |
| 1946–57 | City glow. Old beacons fade during the era as radio takes over | Beacon peak in 1946 [V]; fading dates *(verify)* |
| 1958–69 | Jet speed: longer, brighter trails | Style choice [U] |
| 1970–89 | The globe seen from orbit: the first satellite view of night lights | Military satellites from the 1970s *(verify)* |
| 1990–today | The fully lit planet, close to NASA's Black Marble | NASA [V] |

### 3.4 One light colour

Era 3 studies: core #FFF8E6, light #FFD27A, halo #FFB340 [tune]. Light labels on the night side use #FFE7B0. The same values hold in every era; only the ink around them changes. If an era's palette clashes with the light, the era's palette moves, never the light.

### 3.5 Build notes

- Glow is a few pre-drawn sprites with additive blending, never a live blur per frame.
- **A 2-hour light spike** before any light ships: night tint, 100 glowing points and 20 trails in the Canvas globe on the iPhone 13, against the 8 ms p95 budget (Development Plan S1.7). Exact rules: Systems Detail 16.7.

---

## 4. Ink (the World layer)

### 4.1 Each era is drawn the way that era drew the world

**Only the Era 3 row is decided.** The principle (each era drawn the way that era drew the world) holds for all; the other rows are ideas to choose when each era is designed. Their palettes are the GDD's era styles.

| Era | The world is drawn like… | Palette (GDD) | Type for names and headlines |
| --- | --- | --- | --- |
| 1919–29 | An engraved postal and survey map | Sepia paper, red and navy ink | Hand-lettered serif |
| 1930–39 | An Art Deco airline route map and travel poster | Cream, teal, gold | Geometric display caps |
| **1946–57** | **An air-age atlas plate:** Richard Edes Harrison's orthographic views (Fortune, 1940s) in the palette and grid of Herbert Bayer's *World Geo-Graphic Atlas* (1953) | Mustard, teal, coral | Geometric sans caps, letterspaced; script only for titles on keepsakes |
| 1958–69 | A Swiss-modernist airline map on a strict grid | White, bold primaries | Clean grotesque |
| 1970–89 | A supergraphic route map | Orange, brown, rainbow stripes | Heavy rounded sans |
| 1990–today | A satellite night view | Night navy, glowing amber | Modern sans |

Sources: Harrison's maps showed the world "as if hovering" above Botwood airport on the northern air route [V]; Bayer's atlas was a landmark of graphic design and data visualization, built on a grid [V] (Directions doc, sources).

### 4.2 Era 3 starting palette (from the studies) [tune]

| Role | Value | Use |
| --- | --- | --- |
| Paper | #E9DFC7 | Off the globe, cards' paper fallback, the morning edition |
| Sea | #D5DDD2, with coastal water #BFD0C9 | Ocean, darker near coasts (Harrison's coastal tint) |
| Land | #E4C56C | Land fill |
| Ink | #2E2B25 | Coastlines, names, text on paper |
| Route ink | #2B4D4B | Your committed routes |
| Graticule | #2F6F6B at about 45% | Lines of latitude and longitude |
| Coral | #C2533A / #9E3B26 | Losing routes, warnings, the 60-minute band's red gap |
| Night | #141C33 at about 58% | The night tint |
| Grain | ±3 levels of noise | Paper grain, printed once into the base |

**Profit as ink roles.** Routes keep Systems Detail 7.2's three states (losing, near zero, earning), now as **ink roles** each era colours its own way. Era 3: coral, sand, teal, always with the icon as well.

### 4.3 Type

- **World type (per era).** Era 3: **Jost**, a geometric sans in the Futura tradition, set in letterspaced caps for names and headlines (SIL Open Font License, bundled, *(verify licence text)*). Script only on keepsake titles and front-page mastheads.
- **Instrument type (constant).** SF Pro, with Dynamic Type and tabular figures for every number.
- **The rule:** era type for *names*, system type for *numbers*. A player never has to read a number set in a period face.

### 4.4 What is ink

Coastlines, land, sea, graticule, airport dots, place names, **committed routes**, history's ghost network (faint dashed ink), history markers (printed symbols with their dates), the airport field plans, front pages, the morning edition, keepsakes, and the paint on your planes.

---

## 5. Instrument (the UI layer)

### 5.1 The card

- **One card at a time, at the bottom, three taps** (unchanged principles).
- **Glass.** On iOS 26, Liquid Glass, so the card refracts the printed map under it. On iOS 18–25, a frosted material with the same shape and spacing. With Reduce Transparency, opaque paper. The app stays on iOS 18 (decided 30 Nov 2026).
- **Anatomy, top to bottom:** handle; **the plane's portrait** (or the city's or charter's header); title and one line of context; the numbers that matter for this decision; the consequence (what changes on the globe); at most two buttons, one primary (ink-black pill) and one secondary.
- **Numbers.** Distance and spare range, never a bearing ("3,179 km · 121 km spare"; gaps as "+100 km"). Times in hours and minutes. Money in whole dollars.
- **Consequence first.** Every card that spends money shows what changes before the button: the ring, the gap, the trip time or the profit (Principle 4).

### 5.2 Symbols

One pictogram set for the whole game, in the Isotype tradition: simple, geometric, solid shapes that read without words. The Isotype team built pictograms "intended to be signs that spoke for themselves" [V], and Neurath's line, "to remember simplified pictures is better than to forget accurate figures" [V], fits a light game. The set covers the four identities (people, goods, machines, sky), every building option, cargo and mail, charters and milestones. The **shapes stay constant across eras**; only their ink colour changes. Counts can be shown Isotype-style: one figure per unit (for example, a row of figures for passengers per day on a city card) [tune].

### 5.3 Gestures and feedback

Unchanged from Systems Detail 16.1–16.5. Every event kind has one sound and one haptic (Software Design: a table, not scattered code).

---

## 6. Motion and sound

- **Drawn, not popped.** A route draws itself along its great circle; the ring sweeps round from the selected airport; a card's content settles in; new names fade (16.2).
- **Ceremonies** may be longer and always skippable with a touch: the first-arrival dive (16.5), a city's level-up being built on the plan, a front page, the era change (7.11).
- **Celebrate the crossing.** When a design change makes the ring reach a city that was just beyond, that city's light brightens, a short rising tone plays and a firm haptic lands. This is the game's "aha" made physical.
- **Charting.** When a city is charted, the pen draws its dot and its name fades in over 0.3 s [tune], with a soft printing sound and a light haptic, once per city. Several at once are drawn nearest first, within 0.6 s in all [tune]. Cities a change would chart show first as dim light, and become ink when the change is committed. The crossing is the "aha"; charting is the map growing.
- **Sound.** One rhythm per event kind (take-off, landing, route opened, charted, cash, level-up, milestone, crossing). The timbre follows the era (Era 3: vibraphone and brushed snare [U]). Music is generative and responds to the network, as in Mini Metro (GDD).
- **Haptics.** Light for selection and snaps, medium for commits, firm for crossings and milestones. Never for ambient things like night or planes.

---

## 7. The things in the world

### 7.1 Planes

**Four views of one plane, all drawn in code from one model:**

| View | Where | Rule |
| --- | --- | --- |
| **Light** | The globe | A spark with a trail. No silhouettes on the globe at any zoom: the globe shows what's live, not hardware |
| **Portrait** | Cards (route, plane, purchase, charter), workshop, hangar, logbook, keepsakes | A **strictly side-on profile**, the classic aviation profile drawing with no perspective [V], in the plane's livery |
| **Planform** | The workshop only | A small top view, so wing and tank choices are visible |
| **Top-down** | The airport view | A silhouette in livery on the apron (16.5) |

**Principles.**
- **Every part is visible.** Long-span wings are longer in the planform; power engines get bigger cowls and a four-blade prop; extra tanks show as tip tanks or belly tanks; cabin choices change the windows (sleepers: fewer, larger windows; freighter: a cargo door and no windows). If a part can't be seen, it isn't designed yet.
- **Close to the real thing (decided 30 Nov 2026, replacing "lookalikes, never copies").** Each type should plainly resemble the real plane it's based on: proportions, tail, engines, nose and windows as the real type, so anyone who knows planes recognizes it at once. Changes are small and not obvious to someone who doesn't know the plane by heart. The game names stay invented (Dakota, Skymaster, Connie, Liner, Whisper, Seven Seas); no manufacturer names, marks or badges; and a plane's shape is never used as the app icon or logo, where it would act as our trademark. A lawyer checks this before launch (GDD, Data and legal). Context: a US court found that depicting a Humvee in Call of Duty was not trademark or trade dress infringement (2020), but manufacturers do assert these rights (Textron against EA over Battlefield 3), and some publishers license aircraft when the maker requires it [V].
- **Drawn in code, not generated.** Portraits are parametric vectors per type, with part overlays and livery layers, so any design in any livery renders sharp and themed. This replaces "plane side portraits" in the Development Plan's AI-art list (section 7).
- **Grey box first.** Until S6.2, portraits are flat grey silhouettes per type, so cards and the workshop have their final layout from the start.

### 7.2 Liveries and paint

The pieces and their unlocks are in the Milestones & Rewards doc; this sets how painting looks and works.

- **History, used as design.** In the late 1940s fuselages were often natural metal with a cheatline along the windows; the cheatline was one of the earliest livery elements, and uniform fleet liveries became the norm in the 1950s–60s [V]. So Era 3's paint starts with natural metal as a colour, the cheatline as the first piece you earn, and a unified fleet as a milestone.
- **The era's swatches only.** Each era offers a fixed set of about 8–10 paint colours [tune] plus natural metal. Era 3's come from the palette above. Old schemes carry forward as heritage schemes.
- **The flow (three taps for the common case).** Plane card → **Paint** → apply the house livery (once you have one). For a custom job: the portrait fills the top of the card, layer chips sit below (Base, Cheatline, Tail, Titles, Nose name), and one row of swatches or styles for the chosen layer. The portrait updates on every tap. The price and the time off the route show before **Paint** (Principle 4).
- **Locked pieces** show as silhouettes with the milestone that unlocks them.
- **Emblems are built from pictogram parts** (shape + symbol + colour), or from your own picture (7.2a).
- **Where paint shows:** portraits, the airport plan, keepsakes and front pages. Not on the globe, where planes are light.

### 7.2a Your airline on the plane: name, registration and an optional picture

Decided 30 Nov 2026.

- **Your airline's name, from the start.** You type it once on the airline charter (hangar). It appears on every plane's fuselage above the windows in the era's title type, fitted to the fuselage length. Milestones unlock title *styles* (other typefaces, sizes, placements), not the name itself (Milestones doc).
- **The registration is automatic.** Every plane carries its registration on the rear fuselage in the era's placement: the home country's period prefix (US N, UK G, Canada CF, Netherlands PH, Egypt SU, Argentina LV, Thailand HS, Iceland TF, Australia VH *(verify each for 1946–57)*) plus a sequence from the plane's purchase order, so no randomness is needed and it never changes. It also appears in the plane's logbook.
- **An optional picture.** Never required, and the game looks complete without it. A player can put one of their own pictures on the tail or as a roundel. Principles:
  - **Lightweight:** picked with the system photo picker (no permission prompt), cropped once, stored once as a small image (about 256 px) in the app's own folder; the save keeps only its ID. Portraits are drawn once per design and livery and cached, so a picture costs nothing per frame.
  - **Beautiful:** it should look painted on, not pasted. How it is recoloured (fitted to the era's paint colours, or kept as is) is **open**.
  - **What pictures are allowed is open:** to be designed before S5.6 (simple logos and drawings vs any photo; size and shape limits; what happens in shared images).
  - **Unlocked with the tail emblem** ("Flag on the tail", serving 3 countries; decided 30 Nov 2026): the tail is where it goes, it usually arrives in the first or second session, and it keeps the first session on the range puzzle. Built emblems and the picture sit side by side once unlocked.
  - **Private:** pictures stay on the phone. If liveries are ever shown to other players, moderation is needed first.

### 7.3 Airports (the airport view)

- The field plan is **ink in the era's style**: Era 3 draws it like a period airport diagram, with runway numbers and lengths.
- **At night (game time) the runway edge lights come on**, so the plan carries the light thread too.
- Buildings are pictograms from the shared set, sized by city level. Pending choices are dotted outlines (16.5).
- Changes are drawn by the pen: a runway extension draws onto the runway end; a new building draws its outline, then fills.
- The collected plan card is the plan printed as a keepsake, with the city's name and the date.

### 7.3a Each place looks like itself: settings and landmarks

Decided 30 Nov 2026. Applies to the airport view and the last frames of the first-arrival dive (16.5), and to city cards and keepsakes.

- **Settings.** Every airport has a setting: rainforest (Manaus), ice (Nuuk), bare mountains (La Paz), desert, savanna, steppe, temperate, boreal, plus a coast or island modifier [tune]. A build script derives it from the Köppen-Geiger climate map (Beck et al. 2018, 1 km, CC BY, credit required [V]) and the airport's elevation, with hand overrides in the airports data.
- **How a setting shows.** A ground tint around the field plan and a ring of simple era-style motifs at its edges (palms, pines, dunes, ice floes, bare peaks). Drawn in code from a small set of shapes per setting, recoloured by the era's ink. Optionally a winter snow tint from the calendar date [tune].
- **Landmarks.** About 20 of the most important cities [tune] get one simplified landmark silhouette in era ink, to be expanded later: for example the Colosseum in Rome, the Brandenburg Gate in Berlin, the Eiffel Tower in Paris. Each sits on the plan's horizon in the true direction of the city centre, and appears on the city card and keepsakes.
- **Era-true.** Each landmark has a from-year, so it only appears once it exists (no Sydney Opera House before 1973).
- **Rights.** No landmark whose image is a registered trademark or licensed by its owner: the Empire State Building's owners license its name and image [V], so New York gets a generic skyline. Each landmark is checked before it ships *(verify)*.

### 7.4 Cities

- **Dot grammar (constant, recoloured per era):** a charted airport is a small ink dot; a city just beyond is an open ink ring, named with its gap; an uncharted airport isn't drawn; your city is a ringed dot whose rings count its level [tune]; a city with an identity gets that identity's pictogram as a tiny badge; regional towns are smaller hollow dots (16.2 rules unchanged).
- **At night your city is a light** sized by passengers, so your network is readable at a glance as a map of lights.
- **The city card:** name in era type; level and identity; passengers this year, optionally as an Isotype row [tune]; the waiting choice, if any, first; **Go to {city}** (16.5).
- **No per-city illustration on cards** (the 80 Days cost, GDD). Town vignettes appear only on front pages and keepsakes.

### 7.5 Upgrades: levels, identities, runways and buildings

The rules are in the Crossroads Spec (section 2) and Systems Detail 9. The flow:

1. **A choice arrives** as a waiting accent on the globe (16.2), a prompt in the morning edition, and the first item on the city card. It never expires.
2. **The choice card shows two options side by side** (Polytopia's fork): pictogram, name, one line of effect, price, and the key it needs.
3. **Tapping an option previews it on the world**: Radio station shows the new +5% ring for your planes nearby; Runway shows the longer runway on the plan; Catchment shows the wider demand radius. Consequence before commitment.
4. **Build** (the third tap). The change is drawn by the pen on the plan or globe, the city's light brightens, and the level-up sound plays.
5. **What comes next is visible:** the next tier's two options show as silhouettes.

### 7.6 The workshop

- **The globe stays visible.** The workshop is a tall card over the globe, framed on the selected airport, because the ring is the payoff.
- **Top of the card:** the portrait and planform, updating on every tap.
- **The four slots** as rows of segmented choices. Each option shows its trade-off inline before you tap ("range +8% · runway +15%").
- **The numbers strip:** range, cruise, seats, runway need, price, each showing its change.
- **The ring reshapes live**, and a city crossing from just beyond to in reach gets the crossing moment (section 6).
- **Cities the design would chart** appear as dim light as the ring grows; buying the plane charts them (Systems Detail 4.5).
- **Start from:** the stock type, or any plane you own, one tap each (Systems Detail 3.3).
- **Buy is one action**, and the plane gets its name there. There is no saving (decided 24 Dec 2026). The price is shown before Buy, and a buy you can't afford says why.
- S1.3c builds this layout in grey box (portrait as a grey silhouette).

### 7.7 Routes, planning and charters

- **The planning plane is always in sight** (decided 24 Dec 2026): selecting a city shows its portrait, name and range on the card. Tapping it takes the next idle plane, and the ring and lights change with it (Systems Detail 16.3 item 7).
- **Drawing:** the light pen under your thumb, the snapped city's name and gap above it (16.3), the ring and just-beyond lights around it.
- **The route card:** the portrait of the plane assigned; distance and spare range for each leg in both directions; trip time; expected profit per flight hour; **Undo** and **Open route** (Systems Detail 16.3 item 6).
- **On opening, light becomes ink:** the pen line settles into route ink with a soft printing sound, and the plane's spark takes off.
- **Charters:** one card, the plane's portrait, the ring already drawn, three taps (Systems Detail 10). Event charters carry a pictogram for their load.

### 7.8 The morning edition and front pages

- **Pure print.** No glass and no light. This is history's voice: a newspaper in the era's type, layout and paper.
- One generated picture slot: a plane portrait over a printed city vignette, built from templates.
- Shareable as an image. Front pages get hand-finished art (AI-assisted, curated), as planned.

### 7.9 Hangar, logbooks and keepsakes

- **The hangar is your archive:** fleet (portraits in livery), liveries, keepsakes, the airline charter.
- **Each plane has a logbook page** (hours, routes, firsts, its name), in the spirit of the Logbook direction, kept only here.
- **Keepsakes are generated in code from templates:** stamp frame + plane portrait + city + date (Milestones doc). Gold keepsakes for beating history get a metallic ink.

### 7.10 History on the globe

- History's ghost network is faint dashed ink, drawn only between cities you can see; its cities glow faintly at night (rank 7), uncharted ones too: unnamed, never tappable, the only marks beyond your charts.
- History markers are printed symbols with their real dates, in era ink. When you beat one, it stamps "Before history · 3 years" in your light colour, the only time light touches a printed symbol.

### 7.11 The era change

**Open, not planned yet (decided 30 Nov 2026).** The era change deserves a beautiful animation, perhaps even a short film like the airport dive. It is not designed or scheduled until Era 4 is in sight. Fixed today: whatever it is, it must show that nothing you built is lost (Principle 7), and it must be skippable.

### 7.12 First impressions

- **Start picker:** the globe at night, the seven start cities as the only lights. Choosing one is lighting it; the rest of the world stays uncharted until your planes reach it.
- **First session:** the first-arrival dive into your start (Systems Detail 14), then your first route drawn as light and printed as ink: the whole language taught in two minutes without a word.

### 7.13 App icon

**Direction chosen 30 Nov 2026: "Over the horizon"** (concept 4 on the studies canvas; current drawing **4d**, which combines 4a's several lit cities, 4c's bold low trail and 4b's side-on plane). The printed globe's curve under night, cities in reach glowing on it, and a plane's light crossing the horizon toward a dimmer city just beyond: the game's core idea as a picture, and a plane spanning the world. **It must read as a plane, not a spaceship:** the trail follows the globe's curve at a steady, low height and never climbs into the sky; a small generic side-on airliner leads it, never the shape of a real type (7.1). It must hold in all six iOS 26 appearances (default, dark, clear light and dark, tinted light and dark), so its main shapes are built as layers for Icon Composer and tested in mono [V]. Final drawing in S6.2.

---

## 8. Accessibility

- **Light reads by brightness and motion as well as hue;** profit uses an icon plus colour (unchanged).
- **Night never drops contrast** below 4.5:1 for names [tune]; names on the night side switch to light ink.
- **Reduce Transparency:** opaque cards. **Reduce Motion:** no trails, no coast, fades instead of draws, night updates only at rest.
- **Dynamic Type** on every card; numbers never in era type.
- **VoiceOver:** the list fallback (16) reads cities in light order: what needs you first.

---

## 9. What we don't do

- No generic glow: no neon network lines, no bloom, no sparkles.
- No glass on the globe or the world; glass is only for the instrument.
- No fake leather, rivets or skeuomorphic chrome on the UI. The period lives in the world, not in the controls.
- No real airline or manufacturer names, logos or exact shapes.
- No era type for numbers, and no decorative motion.
- Never hide geography, at night or anywhere else. Uncharted cities are hidden; coastlines never are.
- No AI art for the globe, the UI, planes or paint. AI-assisted art is for front pages and city vignettes only, curated hard (Development Plan section 7).

---

## 10. The plan: what gets built when

| When | What this doc asks for | Slice |
| --- | --- | --- |
| Now (M1) | Workshop layout from 7.6 in grey box, portrait as a grey silhouette | S1.3c |
| M1 | Route drawn as a light pen, committed as ink; plane portrait placeholder on the route card | S1.5 |
| M1 | Theme roles (ink roles, reach tones, light) instead of fixed colours; the label switch on the night side | S1.6 |
| M1 | The Era 3 starting palette (4.2) as the working theme, replacing the grey box; reach as light while planning (3.1 ranks 2 and 4); a thin halo under every name on the globe. Not the art pass (S6.2): values from 4.2 as they stand, World type still the system font. Decided 14 Dec 2026, after the S1.6 phone check (Systems Detail 16.2 item 6) | S1.6c |
| M1 cool-down | **Light spike, 2 h:** night tint, 100 lights, 20 trails, measured on the iPhone 13 | S1.7 |
| M2 | Profit as ink roles with icons | S2.5 |
| M4 | Level-up card and preview (7.5); airport runway lights at night (7.3) | S4.1, S4.5 |
| M5 | Airline name and registration on every plane; the optional picture (7.2a) | S5.4, S5.6 |
| M5 | Morning edition as print (7.8); hangar with portraits, logbooks and keepsakes (7.9) | S5.3, S5.4 |
| M5 | **Paint: liveries v1** (7.2): layers, swatches, house livery, cost and preview | S5.6 |
| M6 | Style bible: this doc's Era 3 values made exact; plane portrait templates for six types | S6.1 |
| M3 | Airport settings and landmarks in the airports data (7.3a) | S3.1 |
| M4 | Settings and landmarks on the field plan in grey box (7.3a) | S4.5 |
| M6 | Globe art pass, including night and lights; settings' motifs and landmark silhouettes; the app icon | S6.2 |
| M6 | Card and screen art pass, including glass and the pictogram set | S6.3 |
| M6 | Sound and haptics per section 6 | S6.4 |

**Running alongside the code (research and design):** the Era 3 style bible (needed by S6.1); the pictogram set's first 30 symbols (needed by S4.1); plane portrait references for the six types, close to the real planes (needed by S6.1); the landmark list with from-years and rights checks (needed by S4.5); the rules for allowed pictures and their recolouring (needed by S5.6).

---

## 11. Open questions

- Is a day every 7.9 real minutes calm on the phone? (Light spike and S1.6 phone test.)
- How many level rings can a city dot carry before it's noise? [tune]
- Isotype rows on city cards: helpful or clutter? (Try in S4.1.)
- The exact Era 3 sound palette [U].
- When jets arrive (Era 4), do trails get longer only, or does the plane light change shape?
- The era-change animation (7.11): not designed or planned yet.
- Which pictures players may put on planes, and how they're recoloured (7.2a).
- Plane likeness: a lawyer's check before launch (7.1).

---

## Sources

- Directions doc (all sources for the thread, light history, the genre baseline, Harrison and Bayer).
- Aircraft livery and the cheatline: [Wikipedia, Aircraft livery](https://en.wikipedia.org/wiki/Aircraft_livery); natural metal and cheatline schemes of 1945–49: [Yesterday's Airlines, BOAC liveries](https://yesterdaysairlines.com/boac-liveries-1939-1974/) [V].
- Profile drawings, strictly side-on with no perspective: [Grubby Fingers, Profile drawings](https://www.grubby-fingers-aircraft-illustration.com/profile_drawings.html) [V].
- Isotype: [Eye Magazine, Talking pictures](https://eyemagazine.com/feature/article/talking-pictures1), [CORE, Isotype paper](https://core.ac.uk/download/107434.pdf), Neurath quoted in the Journal of Design History [V].
- Liquid Glass and `glassEffect` (iOS 26): [Apple Newsroom](https://www.apple.com/newsroom/2025/06/apple-introduces-a-delightful-and-elegant-new-software-design/), [Apple docs](https://developer.apple.com/documentation/swiftui/view/glasseffect(_:in:).md) [V].
- Jost: Google Fonts, SIL Open Font License *(verify licence text before bundling)*.
- Vehicles in games: [WSGR on AM General v. Activision (2020)](https://www.wsgr.com/en/insights/ny-district-court-rules-on-depictions-of-products-and-works-in-video-games.html), [AIN on EA v. Textron](https://ainonline.com/aviation-news/2012-01-20/ain-blog-video-game-maker-lawsuit-targets-textron-trademark-claims) [V].
- Köppen-Geiger 1 km maps: [Beck et al. 2018, Scientific Data](https://pmc.ncbi.nlm.nih.gov/articles/PMC6207062), CC BY ([NOAA repository](https://repository.library.noaa.gov/view/noaa/24183)) [V].
- Empire State Building image licensing: [ESB licensing](https://www.esbnyc.com/licensing-application) [V].
- iOS 26 icon appearances and Icon Composer: [WWDC25, Create icons with Icon Composer](https://developer.apple.com/videos/play/wwdc2025/361), [HIG, App icons](https://developer.apple.com/design/human-interface-guidelines/app-icons) [V].
