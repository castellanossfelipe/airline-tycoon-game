import JBSim
import JBWorld
import Testing

struct ApplyTests {
    @Test func createRouteBetweenTwoKnownAirportsAddsTheRouteAndEmitsAnEvent() throws {
        let command = Command.createRoute(stops: [newYork, london], planes: [placeholderPlane])
        let (state, events) = try Engine.apply(command, to: withALongRangePlane(), world: testWorld).get()

        let route = try #require(state.routes.values.first)
        #expect(state.routes.count == 1)
        #expect(route.stops == [newYork, london])
        #expect(route.planes == [placeholderPlane])
        #expect(events.first == .routeCreated(route.id))
    }
}
