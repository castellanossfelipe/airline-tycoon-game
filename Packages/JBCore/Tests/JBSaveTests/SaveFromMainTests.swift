import Foundation
import JBRules
import JBSave
import JBSim
import JBWorld
import Testing

/// A save made by the build before the workshop (version 2), and the older one, load with their
/// routes and cash, and writing them again changes nothing.
@Test(arguments: ["save_v1.json", "save_v2.json"])
func aSaveMadeOnMainLoadsWithRouteAndCashIntact(fixture: String) throws {
    let state = try SaveFile.decode(goldenSave(fixture))
    let routes = fixture == "save_v1.json" ? 1 : 2
    let cash = fixture == "save_v1.json" ? 100_625.5 : 51_220.25
    #expect(state.routes.count == routes)
    #expect(state.routes[RouteID("route-1")]?.stops == [AirportID("KLGA"), AirportID("EGLL")])
    #expect(state.routes[RouteID("route-1")]?.planes == [PlaneID("plane-1")])
    #expect(state.cash == Money(cash))
    let again = try SaveFile.decode(SaveFile.encode(state))
    #expect(again == state)
}

/// The first thing the workshop does to an old save leaves what it held in place.
@Test(arguments: ["save_v1.json", "save_v2.json"])
func savingADesignInASaveFromMainKeepsItsRoutesPlanesAndCash(fixture: String) throws {
    let before = try SaveFile.decode(goldenSave(fixture))
    let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()  // JBSaveTests
        .deletingLastPathComponent()  // Tests
        .deletingLastPathComponent()  // JBCore
        .deletingLastPathComponent()  // Packages
        .deletingLastPathComponent()
    let planes = try PlanesFile.decode(Data(contentsOf: root.appendingPathComponent(
        "App/Resources/World/planes_era3.json")))
    let (after, _) = try Engine.apply(.saveDesign(Design(name: "Fresh", spec: .startingDakota)), to: before,
                                      world: World(airports: [], planes: planes)).get()
    #expect(after.routes == before.routes)
    #expect(after.fleet == before.fleet)
    #expect(after.cash == before.cash)
    #expect(after.designs.count == before.designs.count + 1)
    for (id, design) in before.designs { #expect(after.designs[id] == design) }
}
