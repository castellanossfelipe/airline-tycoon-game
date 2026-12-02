import JBSim
import Testing

/// Tap two airports to open a route (issue #6).
struct RouteTapTests {
    @Test func theFirstTapSelectsAnAirport() {
        let tap = RouteTap(on: newYork, selected: nil, state: .newGame())
        #expect(tap == RouteTap(selected: newYork, command: nil))
    }

    @Test func aTapOnASecondAirportOpensARouteWithTheIdlePlane() {
        let tap = RouteTap(on: london, selected: newYork, state: .newGame())
        let command = Command.createRoute(stops: [newYork, london], planes: [placeholderPlane])
        #expect(tap == RouteTap(selected: nil, command: command))
    }

    @Test func withNoIdlePlaneTheRouteOpensWithoutOne() throws {
        let tap = RouteTap(on: gander, selected: newYork, state: try gameWithARoute())
        #expect(tap.command == .createRoute(stops: [newYork, gander], planes: []))
    }

    @Test func tappingTheSelectedAirportAgainKeepsIt() {
        let tap = RouteTap(on: newYork, selected: newYork, state: .newGame())
        #expect(tap == RouteTap(selected: newYork, command: nil))
    }

    /// Systems Detail 16.3, item 1.
    @Test func aTapOnNoAirportDeselects() {
        let tap = RouteTap(on: nil, selected: newYork, state: .newGame())
        #expect(tap == RouteTap(selected: nil, command: nil))
    }
}
