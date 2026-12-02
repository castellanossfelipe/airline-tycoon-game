import JBSim
import JBWorld
import Testing

struct ApplyPlaneTests {
    @Test func createRouteRefusesAPlaneYouDoNotOwn() {
        let result = Engine.apply(.createRoute(stops: [newYork, london], planes: [PlaneID("plane-9")]),
                                  to: .newGame(), world: testWorld)
        #expect(throws: CommandError.unknownPlane(PlaneID("plane-9"))) { try result.get() }
    }

    @Test func createRouteRefusesAPlaneAlreadyOnARoute() throws {
        let (state, _) = try Engine.apply(.createRoute(stops: [newYork, london], planes: [placeholderPlane]),
                                          to: withALongRangePlane(), world: testWorld).get()
        let result = Engine.apply(.createRoute(stops: [newYork, gander], planes: [placeholderPlane]),
                                  to: state, world: testWorld)
        #expect(throws: CommandError.planeInUse(placeholderPlane)) { try result.get() }
    }

    @Test func aSecondRouteCanBeOpenedWithoutAPlane() throws {
        let (first, _) = try Engine.apply(.createRoute(stops: [newYork, london], planes: [placeholderPlane]),
                                          to: withALongRangePlane(), world: testWorld).get()
        let (second, _) = try Engine.apply(.createRoute(stops: [newYork, gander], planes: []),
                                           to: first, world: testWorld).get()
        #expect(second.routes.count == 2)
        #expect(second.routes.values.contains { $0.stops == [newYork, london] && $0.planes == [placeholderPlane] })
    }
}
