import Foundation
import JBGeo
import JBSim
import JBWorld
import Testing

/// Two airports on the equator 2,700 km apart, and a third as far again. At the placeholder
/// 270 km/h a leg takes 10 fh in the air, so by Systems Detail 5.2 its block time is 10.3 fh and
/// an out-and-back rotation, with 0.5 fh on the ground at each end, is 21.6 fh.
private let legDeg = 2_700 / Earth.radiusKm * 180 / .pi
private let west = AirportID("WEST")
private let middle = AirportID("MIDL")
private let east = AirportID("EAST")
private let equator = World(airports: [(west, 0.0), (middle, legDeg), (east, 2 * legDeg)].map { id, lon in
    Airport(id: id, city: id.code, name: id.code, tags: [], latDeg: 0, lonDeg: lon, elevationFt: 0)
})

private func route(_ stops: [AirportID], openedAt: Double = 0) -> Route {
    Route(id: RouteID("route-1"), stops: stops, planes: [placeholderPlane], openedAt: FlightHours(openedAt))
}

private func longitude(_ route: Route, at hours: Double) throws -> Double {
    let place = try #require(Engine.planePosition(on: route, at: FlightHours(hours), cruiseKmh: 270, world: equator))
    #expect(abs(place.latDeg) < 1e-6)
    return place.lonDeg
}

struct PlanePositionTests {
    /// Hours since the route opened, and how many legs east of the origin the plane then is.
    @Test(arguments: [
        (0.0, 0.0),     // at the origin
        (5.15, 0.5),    // half the block time, half the way
        (10.3, 1.0),    // landed
        (10.8, 1.0),    // half a rotation: at the far end
        (15.95, 0.5),   // coming back
        (21.1, 0.0),    // home
        (21.6, 0.0),    // a whole rotation
        (26.75, 0.5),   // and round again
        (216_005.15, 0.5),
    ])
    func positionFollowsTheRotation(hours: Double, legs: Double) throws {
        #expect(abs(try longitude(route([west, middle]), at: hours) - legs * legDeg) < 1e-6)
    }

    @Test func aRouteOpenedLaterStartsAtItsOrigin() throws {
        let later = route([west, middle], openedAt: 100)
        #expect(abs(try longitude(later, at: 100)) < 1e-6)
        #expect(abs(try longitude(later, at: 105.15) - legDeg / 2) < 1e-6)
    }

    /// A→B→C→B→A (Systems Detail 5.1): four legs of 10.8 fh with their ground time.
    @Test(arguments: [(10.8, 1.0), (21.6, 2.0), (32.4, 1.0), (43.2, 0.0)])
    func aThreeStopRouteGoesThereAndBackThroughTheMiddle(hours: Double, legs: Double) throws {
        #expect(abs(try longitude(route([west, middle, east]), at: hours) - legs * legDeg) < 1e-6)
    }

    @Test func aRouteThroughAnAirportTheWorldDoesNotKnowHasNoPosition() {
        let unknown = route([west, AirportID("GONE")])
        #expect(Engine.planePosition(on: unknown, at: FlightHours(1), cruiseKmh: 270, world: equator) == nil)
    }

    @Test func createRouteStartsTheRotationNow() throws {
        var state = withALongRangePlane()
        state.simTime = FlightHours(42)
        let (after, _) = try Engine.apply(.createRoute(stops: [newYork, london], planes: [placeholderPlane]),
                                          to: state, world: testWorld).get()
        #expect(after.routes.values.first?.openedAt == FlightHours(42))
    }
}
