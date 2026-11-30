import JBSim
import JBWorld
import Testing

struct ApplyLimitTests {
    @Test func createRouteRefusesTheSamePlaneTwice() {
        let result = Engine.apply(.createRoute(stops: [newYork, london], planes: [placeholderPlane, placeholderPlane]),
                                  to: .newGame(), world: testWorld)
        #expect(throws: CommandError.planeInUse(placeholderPlane)) { try result.get() }
    }

    /// Systems Detail 5.1: a route has 2 to 6 stops.
    @Test func createRouteRefusesMoreThanSixStops() throws {
        let ids = (1...7).map { AirportID("AP\($0)") }
        let world = World(airports: ids.enumerated().map { index, id in
            Airport(id: id, city: id.code, name: id.code, tags: [], latDeg: 0, lonDeg: Double(index), elevationFt: 0)
        })
        let six = Engine.apply(.createRoute(stops: Array(ids.prefix(6)), planes: []), to: .newGame(), world: world)
        #expect(throws: Never.self) { try six.get() }
        let seven = Engine.apply(.createRoute(stops: ids, planes: []), to: .newGame(), world: world)
        #expect(throws: CommandError.tooManyStops) { try seven.get() }
    }
}
