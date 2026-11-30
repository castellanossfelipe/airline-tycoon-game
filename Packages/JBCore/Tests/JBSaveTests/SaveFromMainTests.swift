import JBRules
import JBSave
import JBSim
import JBWorld
import Testing

/// A save made by the build before the workshop (version 2), and the older one, load with their
/// routes and cash, and the first things the workshop does leave them there.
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
