import JBGeo
import JBRules
import JBSim
import JBWorld
import Testing

// Which dot an airport gets while planning (Systems Detail 16.2 item 1 and the table). Every charted or
// map-wide just-beyond airport always has its dot; only this plane's just beyond gets the accent.

private let montreal = AirportID("CYUL")
private let bermuda = AirportID("TXKF")
private let shannon = AirportID("EINN")
private let charted: Set<AirportID> = [newYork, montreal]
private let mapGaps: [AirportID: Gap] = [gander: .km(17), bermuda: .band]
/// This plane from the selected airport: Montreal in reach; Bermuda and Shannon just beyond.
private let planning = PlanningReach(inReach: [montreal], justBeyond: [bermuda: .band, shannon: .km(90)])

@Test func aMapWideJustBeyondCityKeepsItsQuietRingWhilePlanning() {
    // Gander is just beyond across the map, but not for this plane: seen, a ring, no accent.
    let dot = DotReach.of(gander, charted: charted, mapGaps: mapGaps, planning: planning)
    #expect(dot == DotReach(state: .justBeyond, inReach: false, isJustBeyondForPlane: false))
}

@Test func onlyThisPlanesJustBeyondIsAnAccent() {
    // Bermuda is just beyond across the map and for this plane: the accent.
    // S1.6c: a band-only city is a broken ring (16.2); `isBandOnly` was not there.
    #expect(DotReach.of(bermuda, charted: charted, mapGaps: mapGaps, planning: planning)
        == DotReach(state: .justBeyond, inReach: false, isJustBeyondForPlane: true, isBandOnly: true))
    // Montreal is in reach: full ink, no accent. New York is charted and neither.
    #expect(DotReach.of(montreal, charted: charted, mapGaps: mapGaps, planning: planning)
        == DotReach(state: .charted, inReach: true, isJustBeyondForPlane: false))
    #expect(DotReach.of(newYork, charted: charted, mapGaps: mapGaps, planning: planning)
        == DotReach(state: .charted, inReach: false, isJustBeyondForPlane: false))
    // Browsing: no accent for anyone.
    // S1.6c: the band-only city is a broken ring in browsing too (16.2).
    #expect(DotReach.of(bermuda, charted: charted, mapGaps: mapGaps, planning: nil)
        == DotReach(state: .justBeyond, inReach: false, isJustBeyondForPlane: false, isBandOnly: true))
}

@Test func aChartedCityJustBeyondThisPlaneIsARingWithTheAccent() {
    // The airline has charted Gander, so the map never lists it; for this plane it is still just beyond.
    let reach = PlanningReach(inReach: [], justBeyond: [gander: .km(17)])
    #expect(DotReach.of(gander, charted: charted.union([gander]), mapGaps: [:], planning: reach)
        == DotReach(state: .justBeyond, inReach: false, isJustBeyondForPlane: true))
}

@Test func anUnchartedCityJustBeyondThisPlaneStaysUnseen() {
    // Shannon is just beyond for this plane, but nobody has charted it and the map does not show it.
    #expect(DotReach.of(shannon, charted: charted, mapGaps: mapGaps, planning: planning)
        == DotReach(state: .uncharted, inReach: false, isJustBeyondForPlane: false))
    // Nor is any other city the map does not show.
    #expect(DotReach.of(london, charted: charted, mapGaps: mapGaps, planning: planning).state == .uncharted)
}


@Test func dotReachMarksABandOnlyCity() {
    // Browsing: from the map's gaps. Planning: from this plane's.
    #expect(DotReach.of(bermuda, charted: charted, mapGaps: mapGaps, planning: nil).isBandOnly)
    #expect(DotReach.of(bermuda, charted: charted, mapGaps: [:], planning: planning).isBandOnly == false)
    let reach = PlanningReach(inReach: [], justBeyond: [bermuda: .band])
    #expect(DotReach.of(bermuda, charted: charted.union([bermuda]), mapGaps: [:], planning: reach).isBandOnly)
    // A km gap is an open ring, a charted city a solid dot.
    #expect(!DotReach.of(gander, charted: charted, mapGaps: mapGaps, planning: nil).isBandOnly)
    #expect(!DotReach.of(shannon, charted: charted, mapGaps: mapGaps, planning: planning).isBandOnly)
    #expect(!DotReach.of(montreal, charted: charted, mapGaps: mapGaps, planning: planning).isBandOnly)
}

@Test func aKmGapBeatsTheBandForTheRing() {
    // For this plane the city has a km gap; the map-wide gap is the band. The plane's gap decides the dot.
    let reach = PlanningReach(inReach: [], justBeyond: [shannon: .km(90)])
    #expect(!DotReach.of(shannon, charted: charted, mapGaps: [shannon: .band], planning: reach).isBandOnly)
}

// MARK: - What a stop opens up (Systems Detail 4.5 item 7; 16.2, planning row)

private let dublin = AirportID("EIDW")
private let paris = AirportID("LFPG")

@Test func withNewYorkGanderDrawnLondonAndDublinAreJustBeyondFromGander() throws {
    let world = try builtWorld()
    let skymaster = PlaneSpec(type: PlaneTypeID("skymaster"))
    // The light is at Gander, the last stop (16.2 item 7); nothing over the ocean is charted in a new game.
    let reach = Engine.planningReach(from: gander, spec: skymaster, world: world)
    let charted = GameState.newGame().charted
    // The review named Paris too; by 4.1 it is more than 25% short from Gander, so it stays dark (in the PR).
    #expect(reach.justBeyond[paris] == nil)
    for city in [london, dublin] {
        #expect(reach.justBeyond[city] != nil, "\(city.code) is just beyond from Gander")
        #expect(!charted.contains(city))
        // A line is up: the city is drawn, as a just-beyond light, with its gap.
        let dot = DotReach.of(city, charted: charted, mapGaps: [:], planning: reach, showsWhatAStopOpens: true)
        #expect(dot.state == .justBeyond && dot.isJustBeyondForPlane)
        // No line: it is not drawn.
        #expect(DotReach.of(city, charted: charted, mapGaps: [:], planning: reach).state == .uncharted)
    }
}

@Test func anUnchartedCityInReachFromTheLightIsDrawnWhileALineIsUp() {
    // S1.6d: a city in reach from the light's origin is seen even if uncharted; the line gone, it is not.
    let reach = PlanningReach(inReach: [shannon], justBeyond: [:])
    let up = DotReach.of(shannon, charted: charted, mapGaps: [:], planning: reach, showsWhatAStopOpens: true)
    #expect(up.state == .charted && up.inReach)
    #expect(DotReach.of(shannon, charted: charted, mapGaps: [:], planning: reach).state == .uncharted)
    // A city out of both sets stays unseen.
    #expect(DotReach.of(london, charted: charted, mapGaps: [:], planning: reach, showsWhatAStopOpens: true).state == .uncharted)
}
