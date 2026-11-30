import JBSim
import Testing

/// The card says before the second tap whether the route will have a plane.
struct IdlePlaneTests {
    @Test func aPlaneIsIdleUntilItIsOnARoute() throws {
        #expect(GameState.newGame().idlePlanes == [placeholderPlane])
        #expect(try gameWithARoute().idlePlanes == [])
    }
}
