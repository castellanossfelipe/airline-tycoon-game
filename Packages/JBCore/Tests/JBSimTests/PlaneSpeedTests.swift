import JBGeo
import JBRules
import JBSim
import JBWorld
import Testing

/// Two airports on the equator 2,700 km apart.
private let legDeg = 2_700 / Earth.radiusKm * 180 / .pi
private let west = AirportID("WEST")
private let east = AirportID("EAST")

private func equator() throws -> World {
    World(airports: [(west, 0.0), (east, legDeg)].map { id, lon in
        Airport(id: id, city: id.code, name: id.code, tags: [], latDeg: 0, lonDeg: lon, elevationFt: 0)
    }, planes: try builtPlanes())
}

/// A new game, rich, in which `design` is bought and flies the route; or the starting plane does.
private func flying(_ bought: Design?) throws -> (GameState, Route) {
    let world = try equator()
    var state = GameState.newGame()
    state.cash = Money(2_000_000)
    var plane = PlaneID("plane-1")
    if let bought {
        state = try Engine.apply(.saveDesign(bought), to: state, world: world).get().0
        state = try Engine.apply(.buyPlane(DesignID("design-1"), name: ""), to: state, world: world).get().0
        plane = PlaneID("plane-2")
    }
    // Straight into the state: a Dakota cannot fly 2,700 km, so `apply` would refuse it.
    let id = RouteID("route-1")
    state.routes[id] = Route(id: id, stops: [west, east], planes: [plane], openedAt: state.simTime)
    return (state, try #require(state.routes.values.first))
}

/// The design bought, if any, and the speed its plane then flies at.
private let speeds: [(Design?, Double)] = [
    (nil, 270),
    (design("Four", "skymaster"), 360),
    // The design's cruise, not the type's: 270 x 0.95.
    (design("Strip", wings: "short-field"), 256.5),
]

struct PlaneSpeedTests {
    /// Half the block time, the air time plus 0.3 fh, finds the plane half way.
    @Test(arguments: speeds)
    func aPlaneFliesAtItsDesignsCruise(bought: Design?, cruiseKmh: Double) throws {
        let (state, route) = try flying(bought)
        let world = try equator()
        let cruise = try #require(state.cruiseKmh(of: route, in: world))
        #expect(abs(cruise - cruiseKmh) < 1e-9)
        let halfBlock = (2_700 / cruiseKmh + 0.3) / 2
        let place = try #require(Engine.planePosition(on: route, at: FlightHours(halfBlock),
                                                      cruiseKmh: cruise, world: world))
        #expect(abs(place.lonDeg - legDeg / 2) < 1e-6)
    }

    @Test func aRouteWithNoPlaneHasNoCruise() throws {
        let (state, route) = try flying(nil)
        var empty = route
        empty.planes = []
        #expect(try state.cruiseKmh(of: empty, in: equator()) == nil)
    }

    @Test(arguments: [0.0, -270, .nan, .infinity])
    func aCruiseThatIsNoSpeedGivesNoPosition(cruiseKmh: Double) throws {
        let (_, route) = try flying(nil)
        #expect(try Engine.planePosition(on: route, at: FlightHours(1), cruiseKmh: cruiseKmh,
                                         world: equator()) == nil)
    }
}
