# Span – Design Thread: Directions

30 Nov 2026 · Exploration record. **Decided 30 Nov 2026:** Ink and Light is the thread, with B's notation reduced to distance and spare range (no bearings), C's glass card and D's pen. Night follows game time. **Changed after this doc:** cities in reach glow brightest (just-beyond cities are lit, dimmer), and the app icon is "Over the horizon". The rules and the plan are in the **Design Language** doc; the studies are on the [canvas](https://claude.ai/artifact/DvXBJskXZdxsTgEbU3wm8k).

The question: each era gets its own look (the GDD's era styles, and the air-age maps of Harrison and Bayer for Era 3). What stays the same across all six eras? That constant should be the game's identity, and it should be the part that feels new, intuitive and of today, even in 1919.

---

## 1. What a thread has to do

A direction is only worth taking if it passes all seven tests.

1. **Ours.** Nobody in the genre does it. "Minimal lines on a flat map" is already taken (section 2).
2. **Spans six eras.** It works in a 1919 engraving and in a 2020s night map, and ideally it has its own arc across them.
3. **Feels modern without parody.** It reads as "now" without pasting a 2026 app on top of 1950 paper.
4. **Serves play.** It carries information the player acts on (reach, money, time), not decoration.
5. **Buildable.** One person, a few hours a week, SwiftUI Canvas at 60 fps on an iPhone 13, iOS 18 target.
6. **Accessible.** Survives Reduce Motion, Reduce Transparency, Dynamic Type, VoiceOver and colour blindness.
7. **Tells history through data.** It fits the game's story, which has no characters.

---

## 2. What the research says

| Finding | Source | What it means here |
| --- | --- | --- |
| Mini Metro keeps one grammar (lines, stations, motion) and gives each city its own palette. Crossover maps came "each with a unique colour palette". | [Dinosaur Polo Club press kit](https://dinopoloclub.com/press/index.php) [V] | Constant grammar plus variable palette is proven. Our eras are that pattern stretched across time. |
| Monument Valley printed every screen onto a wall and tuned colour as a "colour script" for the whole game. | [Creative Bloq, Ken Wong](https://creativebloq.com/computer-arts/making-monument-valley-71412213) [V] | Era palettes should be tuned together as one script, not era by era. |
| Beck's 1933 Tube diagram kept its principles while the network and the printing changed for 90 years. Every map now credits it as "an evolution of" his design. | [London Transport Museum](https://ltmuseum.co.uk/collections/stories/design/transforming-tube-map-harry-becks-iconic-design) [V] | A grammar can outlive every style around it. That's what the thread should be. |
| Assassin's Creed set a minimal, futuristic interface against ancient settings, and the contrast added to immersion rather than breaking it. | [80.lv, history of game UI](https://80.lv/articles/a-look-into-games-ui-from-1960s-to-the-present/) [V] | A modern layer over a historical world can work if the two are kept clearly apart. |
| Evoland changes its graphics as you progress. Reviewers liked it but wanted more time in the early styles. | [Gamereactor](https://www.gamereactor.eu/?p=15216) [V] | Style change as progress is memorable. Each era must be a full place, not a quick costume. |
| Pentiment's fonts carry meaning (class, background), but only as redundant information, so the easy-reading mode loses nothing. | [PC Gamer](https://www.pcgamer.com/how-pentiments-hand-crafted-fonts-give-pen-and-ink-a-voice) [V] | Era type can carry mood, never information the player needs. Numbers stay in system type. |
| Civilization VII's age transitions were criticised for wiping progress. | [Defector](https://defector.com/civilization-vii-takes-a-bumpy-road-toward-immortality) [V] | The thread must carry the player's work across an era change visibly (principle 7). |
| The genre's baseline look is already minimal: Fly Corp sells on a clean, minimalist visual language, and a new cozy airline game on Steam uses a hand-drawn world and a paper plane. | [SourceForge on Fly Corp](https://sourceforge.net/app/fly-corp/), [LadiesGamers](https://ladiesgamers.com/fly-corp-review/), [Steam app 4998200](https://store.steampowered.com/app/4998200) [V] | "Mini Metro for planes" and "hand-drawn cozy map" are taken. We need something else. |
| People rate attractive interfaces as easier to use (Kurosu & Kashimura, 26 ATM layouts, 252 people), but beauty forgives only small problems, not large ones. | [NN/g](https://www.nngroup.com/articles/aesthetic-usability-effect/), [Laws of UX](https://lawsofux.com/aesthetic-usability-effect/) [V] | Beauty buys patience; it doesn't replace legibility. Information rules come first. |
| Aviation has its own long-lived constants: Jeppesen charts since 1934; Frutiger's Roissy type, based on legibility tests, became the standard for airport signs; Solari's flap board won the Compasso d'Oro in 1956. | [Jeppesen](https://www.Wikipedia.org/wiki/Jeppesen), [eGuide](https://eguide.ch/en/objekt/1879/?pdf=1879), [Solari di Udine](https://en.wikipedia.com/wiki/Solari_di_Udine) [V] | There's a real, non-nostalgic visual language of flight to borrow from. |
| Light at night is a record of people. NASA: "Nothing tells us more about the spread of humans across the Earth than city lights." Satellites have watched it for over four decades. | [NASA Black Marble](https://www.nasa.gov/black-marble), [NASA SVS](https://svs.gsfc.nasa.gov/Gallery/EarthatNightImagery.html) [V] | Light is data-as-history. It fits "history told through data". |
| Aviation's own history is a history of light: lit airways from 1923, night airmail from 1 July 1924, and a peak of 2,112 beacons on 124 airways in 1946, before radio ranges made them obsolete. | [Transcontinental Airway System](https://en.wikipedia.com/wiki/Lighted_airway), [Smithsonian NASM](https://www.airandspace.si.edu/stories/editorial/guiding-light-airway-beacon-tower) [V] | The lights peak in the year Era 3 starts. The thread has a real story. |
| Koblin's Flight Patterns drew 24 hours of FAA data as coloured arcs and is now in the Cooper Hewitt and Art Institute collections. | [Cooper Hewitt](https://www.cooperhewitt.org/2015/08/05/flight-patterns/) [V] | Live flight drawn as light is recognised as art, not just a dashboard. |
| iOS 26's Liquid Glass "reflects and refracts its surroundings". `glassEffect` is iOS 26 only; our target is iOS 18. | [Apple Newsroom](https://www.apple.com/newsroom/2025/06/apple-introduces-a-delightful-and-elegant-new-software-design/), [Apple docs](https://developer.apple.com/documentation/swiftui/view/glasseffect(_:in:).md) [V] | Usable, but gated behind iOS 26 with a material fallback. Not distinctive: every iOS 26 app has it. |
| Apple's haptics guidance: the best haptic is often one people don't notice but miss when it's off. | [HIG, Playing haptics](https://developer-mdn.apple.com/design/human-interface-guidelines/patterns/playing-haptics) [V] | Touch and sound can be a constant that never fights the era's look. |

**Three takeaways.**
1. The successful precedents keep **behaviour** constant and change **appearance**.
2. Our genre's look is taken; our *subject* (the air age, light, navigation) isn't.
3. A frame narrative (Assassin's Creed) works when the modern layer is clearly separate. We have no characters, so the separation has to come from how things are drawn, not from a story.

---

## 3. A frame for every direction: what is printed, what is alive

Every era before screens could only **print** a map. Nothing on a 1950 atlas plate moves, glows, sounds or answers your touch. So:

> **The era owns what is printed. The thread owns what moves, glows, sounds and responds.**

That one rule gives three layers:

| Layer | What's in it | Constant or per era |
| --- | --- | --- |
| **World** | Paper, coastlines, relief, the era's type for names and headlines, front pages, keepsakes | Per era |
| **Signal** | Whatever is happening now: planes in flight, the ring while planning, what you can reach, night and day | **Constant: the thread** |
| **Instrument** | What your hand touches: cards, numbers, gestures, sound, haptics | **Constant: the modern rule** |

Felt as a player: the history is a printed object, and your airline is alive on top of it. Nothing on the globe is anachronistic, because the "modern" parts are things print could never show (motion, light, response), not a 2026 style. The directions below are different answers to "what exactly is the Signal layer?"

---

## 4. The directions

### A. Ink and Light

**In one line:** the past is ink; your airline is light.

**The idea.** Everything static is printed in the era's style. Everything live is light, drawn the same way in every era. Night is real: the day–night line moves with sim time. One game day is about 7.9 real minutes (Systems Detail time table), so it crosses the globe gently while you watch, and it sits somewhere new at every check-in. Your cities glow on the night side, sized by passengers. Planes in flight are small moving lights with short fading trails. History's airline glows faintly too, so you can see its reach at night.

**One more rule gives it meaning: what you built becomes ink.** A route is drawn as light while you plan it. Once committed, it's printed into the map in the era's ink, because it's now part of history. At an era change, the front page "prints" your network in the new style. Nothing is lost; it's re-inked (principle 7).

**Era 3.** A Harrison-style orthographic plate in Bayer's palette and grid. On top: your cities as warm points of light where it's night, your Connies as moving sparks along printed routes, the ring as a lit arc while planning, and the "just beyond" cities glowing brighter than the rest. In the airport view at dusk, the runway lights come on. The morning edition has no light at all on purpose: it's history's voice, printed.

**Across six eras, the light has its own arc:**

| Era | What the light is | Basis |
| --- | --- | --- |
| 1919–29 | A dotted line of rotating beacons along your routes, and little else. Night is mostly dark. | Lit airways from 1923, night airmail from 1924 [V] |
| 1930–39 | Beacons, plus faint radio-range "beams" around your hubs | Radio ranges overlaid the airways [V] |
| 1946–57 | City glow appears. The beacons fade during the era as radio takes over. | Beacon peak in 1946 [V]; fading (verify dates) |
| 1958–69 | Jet speed: longer, brighter trails | Style choice [U] |
| 1970–89 | The globe seen from orbit: the first satellite view of night lights | Military satellites watched night lights from the 1970s (verify) |
| 1990–today | The full lit planet, close to Black Marble | NASA Black Marble [V] |

By Era 6 the GDD's "night navy, glowing amber" style becomes where the thread was always heading, not just one era's palette.

**Why it's modern.** Light, motion and response are the things print couldn't do. Moving lights are what people now picture when they think of flight (Koblin, live flight trackers), but here they always sit on a historical plate.

**Why it's ours.** No airline game ties its look to the history of night flight. It turns the GDD's Era 1 challenge ("Faster than the real lit airway") into the opening line of the visual story. It's also "history told through data": the night side of your globe is a record of your airline.

**Costs and risks.**
- Glow can slide into generic "global network" stock imagery. Guard: light only where something is live and yours; never decorative lines; one light colour.
- Night must never hide geography (principle 1). Night is a tint over the ink (about 30–40% [tune]), never black.
- A moving day–night line could distract. Test whether 7.9 minutes per day feels calm; it could be slowed for display only [tune].
- Canvas cost: a terminator mask, plus about 100 glowing points with additive blending. Needs a 2-hour spike on the iPhone 13 against the 8 ms p95 budget.
- Colour blindness: light differs from ink by brightness and motion, not hue alone.
- Reduce Motion: trails off and planes still. Night still shows, but its line moves only between check-ins.

**Build notes.** The sun position is a closed-form function of sim time: pure, so it goes in JBGeo and is testable on Linux. Glow is a few pre-drawn sprites, not live blur. Appetite: night and city lights about 6 h; plane lights and trails about 3 h.

---

### B. The Navigator's Plot

**In one line:** the era prints the chart; you plot on it in graphite, as navigators have since 1919.

**The idea.** Aviation's planning language has lasted a century: bearings, great circles, divider arcs for range, distances in a fixed notation. The thread is a navigator's plot drawn over every era's map in one constant hand: fine graphite lines, compass-rose ticks around the selected airport, a dividers arc for the range ring, and every number in one notation ("1,240 km · 062°", gap "+340 km"). The modern part is that the plot is live: it measures as you drag and snaps under your thumb.

**Era 3.** The printed Harrison plate. On it, a pencil-grey plot appears only when you select or plan. When you commit, the plot "inks" into a route. Wind lines while planning look like a navigator's drift marks.

**Across eras.** Navigators plotted in 1919 and still learn to, so it fits every era. In Era 6 it inverts to a light plot on the night map.

**Why it's ours.** It turns the core verb (range puzzles) into the visual identity. Nobody in the genre draws planning as navigation. It's also the honest version of "show the consequence before the commitment" (principle 4): the plot *is* the consequence.

**Costs and risks.** It could feel cold or technical for a light game. It's only visible while planning, so browsing has no identity. Grey on mustard and grey on night navy need separate tuning. Appetite: about 3–4 h on top of the existing ring and labels.

---

### C. The Glass Instrument

**In one line:** history is under glass; your controls are the glass.

**The idea.** Every card and control is a pane of modern glass laid over the printed map. On iOS 26 it uses Liquid Glass, so the card literally refracts the era's ink beneath it, with a material fallback on iOS 18. Numbers are always in system type (SF Pro, Dynamic Type). Era type appears only in names, headlines and keepsakes.

**Why it's modern.** It's exactly today's iPhone. It's intuitive because it's the system the player already knows, and accessibility comes almost for free.

**Why it's not enough on its own.** It isn't ours: every iOS 26 app has glass. It will also date as Apple moves on. **It's the right rule for the Instrument layer, not a thread.**

**Costs.** Low: about 3 h, mostly gating and fallback. Watch Reduce Transparency, and test glass over busy ink for legibility.

---

### D. One Line

**In one line:** nothing pops; everything is drawn.

**The idea.** A motion grammar. Every new thing arrives by being drawn by one pen: a route draws along its great circle, the ring sweeps round, a card's edge unrolls, an airport's runways draw themselves (already in the dive, Systems Detail 16.5). An era change is the pen redrawing the coastline in the new style, sweeping west to east. The logo is the same gesture: an arc leaving a ring, "just beyond".

**Why it's ours.** It extends the Powers of Ten dive (already decided) into a whole-game signature, and it's cheap in Canvas (trimmed paths).

**Costs and risks.** Too much drawing feels slow. Cap ordinary draws at 0.3 s [tune], and any touch completes them. Under Reduce Motion everything fades instead. On its own it's a style of motion, not an identity. **Strong as a supporting rule.** Appetite: about 4 h across slices.

---

### E. The Horizon

**In one line:** the edge of your reach is the hero of every screen.

**The idea.** The game's name, its core mechanic and its look become one thing. Every era draws the same three-part structure: yours, reachable, just beyond. The "just beyond" band gets one constant treatment (a fine hatched band, or a soft shimmer) that never changes with the era. The app icon is a ring with one arc escaping it. The same idea applies to time: the morning edition's "Coming next" is the horizon on the calendar.

**Why it's ours.** Nobody else's identity is their core mechanic made visible.

**Costs and risks.** Much of it is already decided (the reach tones, Systems Detail 16.2). It's strongest while planning and quiet while browsing, so it can't carry the identity alone. **It fits inside A:** "just beyond" is where the light is brightest.

---

### F. The Logbook

**In one line:** the whole game is one pilot's logbook, a new chapter per era.

**The idea.** The binding, page numbers, index and log entries never change; each era's chapter is printed in its style. The modern twist: it's alive and scrubbable, so you can drag back through time and watch your network grow (the timelapse in the plan's "after this" list).

**Costs and risks.** It pulls toward menus and pages, against "the globe is the interface". It's a container, not a feel. **Better as the home for keepsakes (the Hangar) than as the thread.**

---

## 5. Side by side

● strong · ◐ partly · ○ weak

| Test | A Ink and Light | B Plot | C Glass | D One Line | E Horizon | F Logbook |
| --- | --- | --- | --- | --- | --- | --- |
| Ours | ● | ● | ○ | ◐ | ● | ◐ |
| Spans six eras, with an arc | ● (its own arc) | ● | ◐ | ◐ | ◐ | ● |
| Feels modern without parody | ● | ◐ | ● | ● | ◐ | ○ |
| Serves play | ● (night, reach, flights) | ● | ◐ | ◐ | ● | ○ |
| Buildable | ◐ (needs a spike) | ● | ● | ● | ● | ◐ |
| Accessible | ◐ | ● | ● | ◐ | ● | ● |
| History through data | ● | ◐ | ○ | ○ | ◐ | ● |

---

## 6. Recommendation: Ink and Light as the thread, with three supporting rules

**A is the thread.** It's the only direction that is ours, has its own story across six eras, carries live information, and fits "history told through data". The others become rules that serve it:

- **From C (Instrument):** numbers and controls in system type on glass (iOS 26) or material (iOS 18). Era type never carries numbers.
- **From D (One Line):** nothing pops. Things are drawn or lit, in 0.3 s or less, and any touch completes them.
- **From B (Plot):** one notation for every number on the globe ("1,240 km · 062°", "+340 km").
- **E is folded into A** ("just beyond" glows brightest). **F waits** for the Hangar.

**A draft charter (eight rules, to adopt or edit):**
1. **The era prints; the thread lights.** Anything static is ink in the era's style; anything live is light.
2. **What you built becomes ink.** Planning is light; a committed route is printed. Era changes re-ink, never erase.
3. **One light.** A single warm light colour across all eras [tune], used only for live things that are yours or that you can act on. It differs from ink by brightness and motion, not hue alone.
4. **Night is real.** The day–night line comes from sim time. Night is a tint, never black, and geography stays legible.
5. **Nothing pops.** Things arrive by being drawn or lit, ≤ 0.3 s outside ceremonies [tune]; Reduce Motion fades.
6. **The instrument is today's iPhone.** System type for numbers, Dynamic Type, glass or material cards, the gestures already decided.
7. **Same rhythm, new instrument.** Each event kind keeps one sound rhythm and one haptic for the whole game; only the timbre changes per era (Era 3 vibraphone, Era 6 synth [U]).
8. **The light has a history.** Each era's light follows the real history of light in aviation, from beacons to the planet seen from orbit.

---

## 7. What it would touch (if chosen; no edits now)

- **GDD:** add the thread and charter to Art direction and UI; add a "Light" column to the era styles table; add Harrison, Bayer, Koblin, NASA Black Marble, Fly Corp and Evoland to the Reference games table.
- **Systems Detail:** a new 16.x "Night and light" (sun position, tint, what glows and how bright); route profit colours become roles in the era palette (§15).
- **Software Design:** `EraTheme` splits into an era-specific World theme and a constant Signal style.
- **Development Plan:** a 2-hour light spike; the art-direction track before S1.6, as proposed earlier.

**Conflicts to watch.**
- **iOS 26 glass vs the iOS 18 target:** needs gating and a fallback.
- **Principle 1 (real geography stays real):** night must stay a tint.
- **"Wind only while planning"** shows the right restraint, and the light should follow it: nothing glows that isn't live.
- **Era 6** must differ from Era 5 by more than "more light".

---

## 8. How to choose (cheap, before any edits)

1. **Direction studies (here, no code):** the same Era 3 globe screen, at the same moment of play, drawn three ways: A, B, and A with B's notation. Pick by looking.
2. **Light spike (2 h appetite, in a cool-down):** night tint, 100 glowing points and 20 trails in the Canvas globe on the iPhone 13; measure against 8 ms p95.
3. **Feel test (1 h):** three events (route committed, plane lands, level-up) with sound and haptic rhythm on the phone.

---

## Sources

Harrison: [The New Republic](https://newrepublic.com/article/117835/richard-edes-harrison-reinvented-mapmaking-world-war-2-americans), [David Rumsey](https://www.davidrumsey.com/luna/servlet/detail/RUMSEY~8~1~266317~5504873:One-World,-One-War) [V]. Bayer: [AIGA Eye on Design](https://eyeondesign.aiga.org/herbert-bayers-world-geo-graphic-atlas-anticipated-the-age-of-infographics/), [Stanford](https://purl.stanford.edu/ww690yj0229) [V]. All other sources are linked in the tables above.
