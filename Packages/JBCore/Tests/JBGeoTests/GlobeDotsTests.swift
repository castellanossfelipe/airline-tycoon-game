import Foundation
import Testing
import JBGeo

// Which airports get a dot, how big, and how a town is thinned (Systems Detail 16.2 item 1; tones from the
// 16.2 table). The scenes are worked by hand from the spec; never edit the numbers to suit the code.
//
// Out of scope here: the airport-selected row (the other routes at 40%), the browsing accents (a pending
// choice, a paused route, a waiting charter) and the colours themselves. The shell and later slices do
// those; a tone here is a role (full ink, accent, quiet) that the theme turns into a colour.

private func input(_ id: String, at point: (Double, Double), depth: Double = 1, town: Bool = false,
                   population: Double = 0, state: ReachState = .charted, yours: Bool = false,
                   inReach: Bool = false, selected: Bool = false, beyondForPlane: Bool = false,
                   bandOnly: Bool = false, onSelectedRoute: Bool = false) -> DotInput {
    DotInput(id: id, point: ScreenPoint(x: point.0, y: point.1), depth: depth, isTown: town,
             population: population, state: state, isYours: yours, inReach: inReach, isSelected: selected,
             isJustBeyondForPlane: beyondForPlane, isBandOnly: bandOnly, isOnSelectedRoute: onSelectedRoute)
}

private func drawn(_ inputs: [DotInput], zoom: Double = 2, mode: DotMode = .browsing) -> Set<String> {
    Set(GlobeDots.dots(from: inputs, zoom: zoom, mode: mode).map(\.id))
}

private func dot(_ id: String, in inputs: [DotInput], zoom: Double = 2, mode: DotMode = .browsing) -> DrawnDot? {
    GlobeDots.dots(from: inputs, zoom: zoom, mode: mode).first { $0.id == id }
}

// MARK: - Which airports are drawn

@Test func unchartedAirportHasNoDotAndIsNeverAPickCandidate() {
    let inputs = [
        input("seen", at: (100, 100)),
        input("curatedUncharted", at: (200, 100), state: .uncharted),
        input("townUncharted", at: (300, 100), town: true, population: 9_000, state: .uncharted),
    ]
    #expect(drawn(inputs) == ["seen"])
    #expect(Set(GlobeDots.pickable(from: inputs)) == ["seen"])
}

@Test func aTownLeftOutForRoomIsNotAPickCandidate() {
    // Picks are among the airports drawn (16.3 item 1).
    let inputs = [input("big", at: (100, 100)), input("closeTown", at: (110, 100), town: true, population: 5)]
    #expect(GlobeDots.pickable(from: inputs) == ["big"])
}

@Test func curatedChartedAirportAlwaysHasADot() {
    // Three curated airports 1 pt apart: all drawn, however crowded.
    let inputs = [input("a", at: (100, 100)), input("b", at: (101, 100)), input("c", at: (102, 100))]
    #expect(drawn(inputs) == ["a", "b", "c"])
    #expect(drawn(inputs, zoom: 1) == ["a", "b", "c"])
}

@Test func curatedJustBeyondAirportAlwaysHasADot() {
    let inputs = [input("a", at: (100, 100)), input("b", at: (101, 100), state: .justBeyond)]
    #expect(drawn(inputs) == ["a", "b"])
}

@Test(arguments: [ReachState.charted, .justBeyond])
func townNeedsTwentyEightPointsOfRoom(state: ReachState) {
    // 27.9 pt from the curated dot: no dot. 28.0: a dot.
    let near = [input("curated", at: (100, 100)), input("town", at: (127.9, 100), town: true, state: state)]
    #expect(drawn(near) == ["curated"])
    let apart = [input("curated", at: (100, 100)), input("town", at: (128, 100), town: true, state: state)]
    #expect(drawn(apart) == ["curated", "town"])
}

@Test func townsClaimRoomByPopulationAfterCuratedDots() {
    // Curated C at (200,200). T3 (pop 9,000) is 10 pt from it: curated dots come first, so T3 is out.
    // T2 (900) at (120,100) claims its room before T1 (500) at (100,100), 20 pt away, so T1 is out.
    // T5 (100) at (150,100) is 30 pt from T2: drawn. T6 (50) at (165,100) is 15 pt from T5, drawn
    // earlier because larger: out. Whatever the order of the input.
    let inputs = [
        input("C", at: (200, 200)),
        input("T3", at: (210, 200), town: true, population: 9_000),
        input("T2", at: (120, 100), town: true, population: 900),
        input("T1", at: (100, 100), town: true, population: 500),
        input("T5", at: (150, 100), town: true, population: 100),
        input("T6", at: (165, 100), town: true, population: 50),
    ]
    #expect(drawn(inputs) == ["C", "T2", "T5"])
    #expect(drawn(inputs.reversed()) == ["C", "T2", "T5"])
}

@Test func aFarSideAirportHasNoDotAndBlocksNoTown() {
    // The far-side curated airport is not drawn, so the town 5 pt from it keeps its dot.
    let far = [input("far", at: (200, 200), depth: -0.5), input("town", at: (205, 200), town: true)]
    #expect(drawn(far) == ["town"])
    // A far-side town is not drawn either (depth 0 is the rim itself).
    #expect(drawn([input("farTown", at: (50, 50), depth: -0.2, town: true)]).isEmpty)
    #expect(drawn([input("rimTown", at: (50, 50), depth: 0, town: true)]).isEmpty)
}

@Test func aRimZoneDotIsDrawnAndBlocksATown() {
    // 80 degrees from the centre: depth 0.1736, above 0, under the rim cut. Drawn, and it blocks, as in LabelLayout.
    let inputs = [input("rim", at: (300, 300), depth: 0.1736), input("town", at: (310, 300), town: true)]
    #expect(drawn(inputs) == ["rim"])
}

// MARK: - Size

@Test func dotShrinksTo2_5PointsAtZoom1() {
    // A ramp from 2.5 pt at zoom 1 or less to 4 pt at zoom 2 or more [tune].
    let one = [input("a", at: (100, 100))]
    func radius(_ zoom: Double) -> Double? { dot("a", in: one, zoom: zoom)?.radius }
    #expect(radius(0.5) == 2.5)
    #expect(radius(1) == 2.5)
    #expect(abs((radius(1.5) ?? 0) - 3.25) < 1e-9)
    #expect(radius(2) == 4)
    #expect(radius(3) == 4)
}

// MARK: - Tones (Systems Detail 16.2 table)

@Test func browsingYoursIsFullInk() {
    let result = dot("a", in: [input("a", at: (100, 100), yours: true)])
    #expect(result?.tone == .fullInk)
    #expect(result?.shape == .solid)
}

@Test func browsingJustBeyondIsAQuietOpenRing() {
    let result = dot("a", in: [input("a", at: (100, 100), state: .justBeyond)])
    #expect(result?.tone == .quiet)
    #expect(result?.shape == .openRing)
}

@Test func browsingOtherChartedIsQuiet() {
    let result = dot("a", in: [input("a", at: (100, 100))])
    #expect(result?.tone == .quiet)
    #expect(result?.shape == .solid)
}

@Test func planningInReachIsFullInk() {
    let result = dot("a", in: [input("a", at: (100, 100), inReach: true)], mode: .planning)
    #expect(result?.tone == .fullInk)
    #expect(result?.shape == .solid)
}

@Test func planningJustBeyondIsAnAccentOpenRing() {
    // Just beyond for this plane (the flag), not merely just beyond on the map.
    let result = dot("a", in: [input("a", at: (100, 100), state: .justBeyond, beyondForPlane: true)], mode: .planning)
    #expect(result?.tone == .accent)
    #expect(result?.shape == .openRing)
}

@Test func aMapWideJustBeyondRingIsQuietWhilePlanning() {
    // Just beyond across the map but not for this plane: still an open ring, but quiet.
    let result = dot("a", in: [input("a", at: (100, 100), state: .justBeyond)], mode: .planning)
    #expect(result?.tone == .quiet)
    #expect(result?.shape == .openRing)
}

@Test func planningOtherChartedIsQuiet() {
    let result = dot("a", in: [input("a", at: (100, 100))], mode: .planning)
    #expect(result?.tone == .quiet)
    #expect(result?.shape == .solid)
}

@Test func aYourCityOutOfReachIsQuietWhilePlanning() {
    // Full ink while planning is only "cities with outbound margin >= 0" (16.2 table): your city out of this
    // plane's reach is quiet, like any other charted city. In reach, it is full ink.
    #expect(dot("a", in: [input("a", at: (100, 100), yours: true)], mode: .planning)?.tone == .quiet)
    #expect(dot("a", in: [input("a", at: (100, 100), yours: true, inReach: true)], mode: .planning)?.tone == .fullInk)
}

@Test func theSelectedAirportIsFullInkInBothModes() {
    // The planning sets leave the selected airport out of "in reach" and "just beyond" (it is where the
    // plane is), so it carries its own flag: a solid, full-ink dot, never a ring.
    let one = [input("a", at: (100, 100), selected: true)]
    #expect(dot("a", in: one, mode: .planning)?.tone == .fullInk)
    #expect(dot("a", in: one, mode: .planning)?.shape == .solid)
    #expect(dot("a", in: one, mode: .browsing)?.tone == .fullInk)
}

@Test func everyJustBeyondCityKeepsItsRingWhateverTheNamingCap() {
    // Five just-beyond cities: the cap of three names (JBSim) never takes a ring or a dot away.
    let inputs = (0..<5).map { input("j\($0)", at: (100 + 60 * Double($0), 100), state: .justBeyond) }
    let rings = GlobeDots.dots(from: inputs, zoom: 2, mode: .planning)
    #expect(rings.count == 5)
    #expect(rings.allSatisfy { $0.shape == .openRing })
}


// MARK: - The broken ring (16.2 table; decided 14 Dec 2026)

@Test func bandOnlyCityIsABrokenRingWithNoName() {
    let inputs = [
        input("km", at: (100, 100), state: .justBeyond),
        input("band", at: (200, 100), state: .justBeyond, bandOnly: true),
        input("charted", at: (300, 100)),
    ]
    #expect(dot("km", in: inputs)?.shape == .openRing)
    #expect(dot("band", in: inputs)?.shape == .brokenRing)
    #expect(dot("charted", in: inputs)?.shape == .solid)
}

@Test func theBrokenRingKeepsTheToneOfAJustBeyondCity() {
    let inputs = [input("band", at: (200, 100), state: .justBeyond, beyondForPlane: true, bandOnly: true)]
    #expect(dot("band", in: inputs, mode: .planning)?.tone == .accent)
    #expect(dot("band", in: inputs, mode: .browsing)?.tone == .quiet)
    let elsewhere = [input("band", at: (200, 100), state: .justBeyond, bandOnly: true)]
    #expect(dot("band", in: elsewhere, mode: .planning)?.tone == .quiet)
}

@Test func aBandOnlyCityStaysPickableAndKeepsItsDot() {
    let inputs = [input("band", at: (200, 100), state: .justBeyond, bandOnly: true)]
    #expect(GlobeDots.pickable(from: inputs) == ["band"])
}

@Test func theBrokenRingsNotchIs90DegreesCentredAtTwelveOClock() {
    #expect(BrokenRing.notchDegrees == 90)
    // The arc that is drawn runs clockwise from the notch's right edge round to its left edge.
    #expect(BrokenRing.drawnArc.startDeg == 45)
    #expect(BrokenRing.drawnArc.endDeg == 315)
    #expect(BrokenRing.drawnArc.endDeg - BrokenRing.drawnArc.startDeg == 360 - BrokenRing.notchDegrees)
}


// MARK: - The airport-selected row (16.2 table)

@Test func citiesOnTheSelectedAirportsRoutesAreFullInkWhileBrowsing() {
    let inputs = [input("on", at: (100, 100), onSelectedRoute: true), input("off", at: (200, 100))]
    #expect(dot("on", in: inputs)?.tone == .fullInk)
    #expect(dot("off", in: inputs)?.tone == .quiet)
}

@Test func theSelectedAirportsRoutesAreIgnoredWhilePlanning() {
    let inputs = [input("on", at: (100, 100), onSelectedRoute: true)]
    #expect(dot("on", in: inputs, mode: .planning)?.tone == .quiet)
}
