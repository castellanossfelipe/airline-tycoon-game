import JBSim
import JBWorld
import Testing

struct ApplyLimitTests {
    @Test func createRouteRefusesTheSamePlaneTwice() {
        let result = Engine.apply(.createRoute(stops: [newYork, london], planes: [placeholderPlane, placeholderPlane]),
                                  to: .newGame(), world: testWorld)
        #expect(throws: CommandError.planeInUse(placeholderPlane)) { try result.get() }
    }
}
