import JBRules
import JBSim
import JBWorld
import Testing

/// A session with money to buy with.
private func richSession() -> GameSession {
    var state = GameState.newGame()
    state.cash = Money(1_000_000)
    return GameSession(state: state)
}

@Test func saveDesignThroughTheStoreGivesNoRouteHapticAndOpeningARouteDoes() throws {
    let world = try planeWorld()
    var session = richSession()
    _ = try session.apply(.saveDesign(design("Dak")), world: world).get()
    #expect(session.routesOpened == 0)
    _ = try session.apply(.createRoute(stops: [newYork, london], planes: []), world: world).get()
    #expect(session.routesOpened == 1)
}

@Test func buyPlaneThroughTheStoreGivesNoRouteHaptic() throws {
    let world = try planeWorld()
    var session = richSession()
    _ = try session.apply(.saveDesign(design("Dak")), world: world).get()
    _ = try session.apply(.buyPlane(DesignID("design-1"), name: ""), world: world).get()
    #expect(session.state.fleet.count == 2)
    #expect(session.routesOpened == 0)
}

@Test func aRefusedCommandThroughTheStoreChangesNothing() throws {
    let world = try planeWorld()
    var session = GameSession(state: .newGame())
    let before = session
    #expect(throws: CommandError.unknownDesign) {
        try session.apply(.buyPlane(DesignID("design-1"), name: ""), world: world).get()
    }
    #expect(session == before)
}
