import Foundation
import JBRules
import JBSave
import JBSim
import JBWorld
import Testing

private func spec(_ type: String, wings: String = "standard", engines: String = "standard",
                  tanks: String = "standard") -> PlaneSpec {
    PlaneSpec(type: PlaneTypeID(type), wings: PartID(wings), engines: PartID(engines), tanks: PartID(tanks))
}

/// What `save_v2.json` holds, written out here.
private func versionTwoGame() -> GameState {
    let oceanDak = spec("dakota", wings: "long-span", tanks: "extra")
    var state = GameState.newGame()
    state.simTime = FlightHours(40.5)
    state.cash = Money(51_220.25)
    state.wallClockSeconds = 1_800_000_000
    state.designs = [
        DesignID("design-1"): Design(name: "Ocean Dak", spec: oceanDak),
        DesignID("design-2"): Design(name: "Hauler", spec: spec("skymaster", wings: "short-field",
                                                                engines: "economy", tanks: "ferry")),
    ]
    state.designCount = 2
    state.planeCount = 2
    state.fleet[PlaneID("plane-2")] = Plane(id: PlaneID("plane-2"), name: "Shamrock", spec: oceanDak)
    // Worked out from the fixture by `tools/reference_save_migration.py` (MigrationReachTests).
    state.reached = Set(v2Reached.map { AirportID($0) })
    state.charted = Set(v2Charted.map { AirportID($0) })
    state.routes = [
        RouteID("route-1"): Route(id: RouteID("route-1"), stops: [AirportID("KLGA"), AirportID("EGLL")],
                                  planes: [PlaneID("plane-1")], openedAt: FlightHours(2.5)),
        RouteID("route-2"): Route(id: RouteID("route-2"), stops: [AirportID("CYQX"), AirportID("EINN")],
                                  planes: [PlaneID("plane-2")], openedAt: FlightHours(30)),
    ]
    return state
}

@Test func theVersionTwoGoldenSaveLoads() throws {
    #expect(try SaveSlot(contents: goldenSave("save_v2.json"), world: builtWorld()).state == versionTwoGame())
}

@Test func aVersionTwoStateRoundTripsEqual() throws {
    let before = versionTwoGame()
    #expect(try SaveFile.decode(SaveFile.encode(before)) == before)
}

@Test func aNewGameIsVersionThreeWithOneStandardDakotaAndNoDesigns() {
    let state = GameState.newGame()
    #expect(state.schemaVersion == 3)
    #expect(state.fleet == [PlaneID("plane-1"): Plane(id: PlaneID("plane-1"), name: "", spec: .startingDakota)])
    #expect(state.designs.isEmpty)
    #expect(state.planeCount == 1)
    #expect(state.designCount == 0)
}

@Test func aSaveNewerThanVersionThreeFailsClearlyAndTheFileIsNotModified() throws {
    let file = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID()).json")
    defer { try? FileManager.default.removeItem(at: file) }
    let bytes = Data(#"{"schemaVersion": 4, "fleet": {}}"#.utf8)
    try bytes.write(to: file)

    let slot = SaveSlot(contents: try Data(contentsOf: file))

    #expect(slot == .refused(.newerVersion(found: 4, supported: 3)))
    #expect(!slot.mayWrite)
    #expect(try Data(contentsOf: file) == bytes)
}
