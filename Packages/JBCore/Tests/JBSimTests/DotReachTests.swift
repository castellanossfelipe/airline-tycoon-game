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
    #expect(DotReach.of(bermuda, charted: charted, mapGaps: mapGaps, planning: planning)
        == DotReach(state: .justBeyond, inReach: false, isJustBeyondForPlane: true))
    // Montreal is in reach: full ink, no accent. New York is charted and neither.
    #expect(DotReach.of(montreal, charted: charted, mapGaps: mapGaps, planning: planning)
        == DotReach(state: .charted, inReach: true, isJustBeyondForPlane: false))
    #expect(DotReach.of(newYork, charted: charted, mapGaps: mapGaps, planning: planning)
        == DotReach(state: .charted, inReach: false, isJustBeyondForPlane: false))
    // Browsing: no accent for anyone.
    #expect(DotReach.of(bermuda, charted: charted, mapGaps: mapGaps, planning: nil)
        == DotReach(state: .justBeyond, inReach: false, isJustBeyondForPlane: false))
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
