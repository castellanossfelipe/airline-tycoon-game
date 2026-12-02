import Foundation
import JBRules
import JBSave
import JBSim
import JBWorld
import Testing

func goldenSave(_ name: String) throws -> Data {
    let tests = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()  // JBSaveTests
        .deletingLastPathComponent()  // Tests
    return try Data(contentsOf: tests.appendingPathComponent("Fixtures/\(name)"))
}

private func route(_ number: Int, _ stops: [String], planes: [String], openedAt: Double) -> Route {
    Route(id: RouteID("route-\(number)"), stops: stops.map { AirportID($0) },
          planes: planes.map { PlaneID($0) }, openedAt: FlightHours(openedAt))
}

/// The plane every version 1 save has, as version 2 holds it.
private let migratedPlane = Plane(id: PlaneID("plane-1"), name: "", spec: .startingDakota)

/// The committed version 1 save, every field of the result written out here.
@Test func theVersionOneFixtureMigratesToVersionThreeLosingNothing() throws {
    let state = try SaveFile.decode(goldenSave("save_v1.json"))
    #expect(state.schemaVersion == 3)
    #expect(state.cash == Money(100_625.5))
    #expect(state.simTime == FlightHours(15.25))
    #expect(state.wallClockSeconds == 1_800_000_000)
    #expect(state.routes == [RouteID("route-1"): route(1, ["KLGA", "EGLL"], planes: ["plane-1"], openedAt: 2.5)])
    #expect(state.fleet == [migratedPlane.id: migratedPlane])
    #expect(state.designs.isEmpty)
    #expect(state.designCount == 0)
    #expect(state.planeCount == 1)
}

/// Routes with and without a plane, and a save that never noted the wall clock.
@Test func everyRouteOfAVersionOneSaveIsKept() throws {
    let text = #"""
    {"schemaVersion": 1, "simTime": {"value": 900.5}, "cash": {"dollars": 0},
     "fleet": {"plane-1": {"id": "plane-1"}},
     "routes": {
       "route-1": {"id": "route-1", "stops": ["KLGA", "EGLL"], "planes": [], "openedAt": {"value": 1}},
       "route-2": {"id": "route-2", "stops": ["CYQX", "EINN", "EGLL"], "planes": ["plane-1"],
                   "openedAt": {"value": 2}},
       "route-3": {"id": "route-3", "stops": ["KLGA", "CYQX"], "planes": [], "openedAt": {"value": 3}}}}
    """#
    let state = try SaveFile.decode(Data(text.utf8))
    #expect(state.routes.count == 3)
    #expect(state.routes[RouteID("route-1")] == route(1, ["KLGA", "EGLL"], planes: [], openedAt: 1))
    #expect(state.routes[RouteID("route-2")]
        == route(2, ["CYQX", "EINN", "EGLL"], planes: ["plane-1"], openedAt: 2))
    #expect(state.routes[RouteID("route-3")] == route(3, ["KLGA", "CYQX"], planes: [], openedAt: 3))
    #expect(state.cash == Money(0))
    #expect(state.simTime == FlightHours(900.5))
    #expect(state.wallClockSeconds == nil)
    #expect(state.fleet == [migratedPlane.id: migratedPlane])
}
