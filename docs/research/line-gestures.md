# Adding a stop vs changing the destination

1 Dec 2026 · Evidence for Systems Detail 16.3 item 5 and the GDD key decision "Building a line". Never master for a rule (docs/README.md).

## The question

A line needs two edits that start in the same place: **change where it goes** and **add a stop**. S1.5c used a pause (0.35 s on a city pins it as a stop) and kept the tip grab for changing the destination. On the phone it works but doesn't feel natural, even to its designer. This is the same thing that happened to the one-finger slide zoom, which was cut on 28 Nov 2026.

## What the evidence says

| Finding | Source | What it means for Span |
| --- | --- | --- |
| Selecting by dwelling has a built-in conflict. People look around to explore, so the system can't tell looking from choosing (the "Midas touch" problem). Dwell gets better with familiarity, but the length of the dwell is always a trade-off. | Jacob 1990, as summarised in [Helmert et al., JEMR](https://bop.unibe.ch/JEMR/article/download/2276/3472/8500) and [EyeTAP](https://ar5iv.arxiv.org/html/2002.08455) [V] | Sweeping across cities to read their margins is our "looking". A pause that pins makes looking risky, and a long pause makes choosing slow. 0.35 s sits on that trade-off and fails both sides a little. |
| A mode is an input whose result depends on a state the user isn't attending to. Raskin calls modes a main cause of error. A state held only while the user acts (a quasimode, such as holding Shift) avoids those errors. | [Raskin, The Humane Interface](https://www.raskincenter.org/jef/humane-interface/), [NN/g, Modes](https://nngroup.com/articles/modes/) [V] | A drag is a fine quasimode. *How long the finger has rested* is a hidden state inside it: the same drag means "look" or "add" depending on time the player doesn't watch. |
| Hidden interactions have no visual cue, are triggered by a gesture alone, and are found late or never. | [GhostUI, 2026](https://arxiv.org/pdf/2601.19258), [Norman & Nielsen, Gestural Interfaces](https://kawilliams.github.io/teaching/hci/papers/gesture-interfaces.pdf) [V] | G1 allows one sentence of help. A pause has no signifier on screen. |
| Google Maps (2007): drag a route's **end** to change where it starts or stops; drag the **route itself** to change the way it goes. Users then asked that dragging the route make a *via* point, not a new destination. | [Google Maps blog, June 2007](https://maps.googleblog.com/2007/06/its-click-drag-situation.html), [Nov 2007](https://maps.googleblog.com/2007/11/viva-la-via.html) [V] | Two edits, two places to grab. Dragging an end means *go elsewhere*; dragging the line means *go through here*. Users expected exactly that. |
| MapPoint: drag any segment of a route to a place to add it as an intermediate stop. The start and end stay as they are. | [Microsoft MapPoint help](https://msdn.microsoft.com/en-us/library/gg649927(v=msdn.10)) [V] | Same convention, a decade of desktop use. |
| Mini Metro: a line's end has a "T" bar you drag to extend the line. You drag a piece of line through a station to change which stations it serves. | [Steam discussions](https://steamcommunity.com/app/287980/discussions/0/35221031597445938) [U] | Our reference game separates *extend* (the end bar) from *edit through* (the line body). Neither uses time. |
| Apple Maps (iOS 16): stops are added with an explicit "Add Stop" on the directions card, up to 14 or 15. | [Apple, iPad User Guide](https://support.apple.com/en-lk/guide/ipad/ipad70b9c35a/16.0/ipados), [MacRumors](https://www.macrumors.com/how-to/use-multi-stop-routing-maps/) [V] | On a phone, adding a stop is a visible, deliberate act. The end bar is that act drawn on the globe. |
| Span's own first session (Systems Detail, first-session table, 5:00) already says "dragging the route onto Boston adds a stop". | Systems Detail 14 | The pause in #50 departed from our own plan, not just from convention. |

## Options compared

| Option | Change destination | Add a stop | Looking stays free? | Signifier | Cost |
| --- | --- | --- | --- | --- | --- |
| A. Pause pins (built in #50) | Tip grab | Rest 0.35 s while drawing | No: resting while you read a margin adds a stop | None | Hidden; timing |
| B. Passing through adds (Mini Metro while drawing) | Retrace, then go on | Cross a city | No: every city crossed is added | The line | Sweeping to look adds junk |
| C. Second finger taps to pin | Tip grab | Tap with another finger | Yes | None | Two hands; breaks one-hand play |
| D. "Add a stop" on the card | Tip grab | Card button, then drag | Yes | A button | Breaks "draw on through a stop"; a tap away from the globe |
| **E. Handles, lift commits** (recommended) | Drag the tip | Drag the end bar (go on), or drag a leg onto a city (go through) | **Yes**: nothing commits until you lift | The bar and the line itself | One more gesture per stop; three things to grab near a line's end |

## Recommendation: E

**Lifting is the only commit; hovering never commits.** Each part of a drawn line does one thing:

- **The tip** (the last stop): drag it to *go elsewhere*. This is S1.5b, unchanged. It is the Google Maps end-drag.
- **The end bar**, a short bar just beyond the tip: drag it to *go on* from the last stop. It is Mini Metro's T.
- **A leg**: drag it onto a city to *go through* it. It is the Google Maps and MapPoint segment-drag, and it is our own 5:00 hint.
- **Any stop except the start**: drag it onto the stop next to it to take it out. For a two-stop line, that is the S1.5b cancel.

It also fits the puzzle. "Find a stepping stone" (Core loops) becomes a literal gesture. Aim at Shannon and see the red gap, then pull the line onto Gander. Or go to Gander first, see Shannon come into view, and drag the end bar on.

**Honest costs.**
- A three-stop line takes four actions (select, draw, extend, open) instead of three. Two-stop routes, the common case, stay at three.
- The tip and the end bar sit close together. Below about zoom 1.5 in crowded Europe they compete with nearby cities. They need 44 pt between them and a phone check.
- Nothing here is tested on a globe yet, so a hallway test decides (below).

## Outcome (1 Dec 2026)

Handles were built in S1.5d (#54), with the pause behind a debug switch. On the phone, the handles felt natural and the pause did not, so **the pause is dropped** without a comparison. The hallway test below now asks only whether new players *find* the handles; the designer can't judge that, because he knows they're there.

## Test before G1

About 30 minutes, with 3–5 people who haven't seen the app and one sentence of help: "Drag from New York to draw a route." Handles only.

Tasks:
1. New York → Montreal.
2. Change it to Boston.
3. Make New York → Gander → Shannon.
4. Take Gander out.

Record: success on the first try without help, how each person found "add a stop" (end bar, leg, or not at all), stops added by accident, time per task, and what they say.

**Decision rule:** if most testers don't find a way to add a stop unaided, add the first session's hint to the card ("Drag the line to add a stop", Systems Detail 14 at 5:00) and test again with new people.

## Tapping (24 Dec 2026)

**The question.** On the phone, Felipe drew New York–Halifax and expected to go on to Gander. The light had not moved, and a tap on Gander would have replaced Halifax. What should a tap do?

| Finding | Source | What it means for Span |
| --- | --- | --- |
| Strava's phone route builder: each tap goes on from the last point; a back arrow takes the last one off. | [Strava help](https://support.strava.com/hc/en-us/articles/18001474720397-Creating-Routes-on-Mobile) [V] | Building a path by tapping means "go on", not "change the end". |
| Google Maps' measure tool on iPhone: "Add point" goes on from the last one; "Undo" takes it off. | [iGeeksBlog](https://www.igeeksblog.com/how-to-measure-distance-in-google-maps-on-iphone-ipad/) [U] | The same model in an app most players have. |
| Anything done by dragging should also work without it, because some people can't drag precisely. Maps and drawing are named examples. | [W3C, WCAG 2.5.7](https://www.w3.org/WAI/WCAG22/Understanding/dragging-movements.html) [V] | Tapping is needed anyway. It also keeps the thumb off the city it aims at. |

**Why not keep the re-aiming tap.** It was for comparing destinations. The light now shows which cities work before any tap, so comparing needs fewer taps. A lit city promises "you can go here"; a tap that throws a stop away breaks that promise.

**Recommendation.** Tap to go on, tap the last stop to take it back, and let a failing stop be replaced by the next tap. Handles stay. Rules in Systems Detail 16.3 item 6.

**The weak spot: tapping the wrong city.** The old re-aiming tap fixed a slip by itself, because the next tap replaced it. A tap that goes on leaves the wrong city in the line. Both apps above answer this with a visible Undo button. Tapping the last stop again is a hidden gesture, found late or never (first table), and the wrong city sits in the crowded spot that caused the slip. So the card gets a visible Undo and "Did you mean" chips.

**Honest costs.** Swapping a good last stop takes two taps, or one drag. Looking at another lit city while a plane is idle now draws a line to it; an empty tap first avoids that.

**The hallway test changes.** One sentence of help: "Make a route from New York." Don't mention tapping or dragging. Record which one each person tries first, and add a task: "Your plane can't reach Gander from New York. Get it there." Count taps on a wrong city, and how each was fixed: Undo, a chip, tapping the stop again, closing the card, or not noticed. **Decision rule:** if anyone opens a route with a stop they didn't mean, or most people drag first, look again before G1.
