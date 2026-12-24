import JBGeo
import JBSim
import JBWorld
import Testing

// Systems Detail 16.2 table, "Airport selected": the airport, its routes and the cities they reach are full
// ink; other routes at 40% [tune]. It shows when there is no plane to plan with (the oldest idle plane
// anywhere; planes have no places yet), and the focused routes draw 1.5 times as thick [tune].

private let boston = AirportID("KBOS")
private let philadelphia = AirportID("KPHL")
private let washington = AirportID("KDCA")

/// Every plane on a route: New York–Philadelphia and Boston–Washington.
private func twoRoutes() throws -> GameState {
    let world = try builtWorld()
    var state = game(flying: ["dakota", "dakota"])
    for (stops, plane) in [([newYork, philadelphia], "plane-1"), ([boston, washington], "plane-2")] {
        state = try Engine.apply(.createRoute(stops: stops, planes: [PlaneID(plane)]), to: state, world: world).get().0
    }
    return state
}

private func selecting(_ airport: AirportID?) -> Planning {
    var planning = Planning()
    planning.select(airport)
    return planning
}

private func routeID(_ state: GameState, containing airport: AirportID) throws -> RouteID {
    try #require(state.routes.values.first { $0.stops.contains(airport) }).id
}

@Test func selectedAirportWithNoPlaneShowsItsRoutesAndTheirCities() throws {
    let state = try twoRoutes()
    let focus = try #require(SelectionFocus.of(planning: selecting(newYork), state: state))
    #expect(focus.airport == newYork)
    #expect(focus.routes == [try routeID(state, containing: newYork)])
    #expect(focus.cities == [newYork, philadelphia])
}

@Test func aRouteThroughTheSelectedAirportCountsWithAllItsStops() throws {
    let world = try builtWorld()
    let state = try Engine.apply(.createRoute(stops: [boston, newYork, washington], planes: [PlaneID("plane-1")]),
                                 to: game(flying: ["dakota"]), world: world).get().0
    let focus = try #require(SelectionFocus.of(planning: selecting(newYork), state: state))
    #expect(focus.routes.count == 1)
    #expect(focus.cities == [boston, newYork, washington])
}

@Test func otherRoutesAreDrawnAt40PercentAndTheFocusedOnesAreThicker() throws {
    let state = try twoRoutes()
    let focus = SelectionFocus.of(planning: selecting(newYork), state: state)
    let mine = try routeID(state, containing: newYork)
    let other = try routeID(state, containing: boston)
    #expect(SelectionFocus.opacity(of: mine, in: focus) == 1)
    #expect(SelectionFocus.opacity(of: other, in: focus) == 0.4)
    #expect(SelectionFocus.widthFactor(of: mine, in: focus) == 1.5)
    #expect(SelectionFocus.widthFactor(of: other, in: focus) == 1)
}

@Test func noSelectionDimsNothing() throws {
    let state = try twoRoutes()
    #expect(SelectionFocus.of(planning: Planning(), state: state) == nil)
    for route in state.routes.keys {
        #expect(SelectionFocus.opacity(of: route, in: nil) == 1)
        #expect(SelectionFocus.widthFactor(of: route, in: nil) == 1)
    }
}

@Test func anAirportWithNoRoutesFocusesOnlyItself() throws {
    let state = try twoRoutes()
    let focus = try #require(SelectionFocus.of(planning: selecting(gander), state: state))
    #expect(focus.routes.isEmpty)
    #expect(focus.cities == [gander])
    for route in state.routes.keys { #expect(SelectionFocus.opacity(of: route, in: focus) == 0.4) }
}

@Test func withAPlaneToPlanWithThePlanningViewTakesOver() throws {
    // A plane is idle: the card plans with it, and no route is dimmed.
    let state = game(flying: ["dakota"])
    #expect(SelectionFocus.of(planning: selecting(newYork), state: state) == nil)
}

@Test func aRouteWithNoPlanesIsStillTheAirportsRoute() throws {
    var state = try twoRoutes()
    let mine = try routeID(state, containing: newYork)
    state.routes[mine]?.planes = []
    // Its plane is idle now, so the planning view would take over; the routes still exist.
    #expect(SelectionFocus.of(planning: selecting(newYork), state: state) == nil)
    state.fleet = [:]
    let focus = try #require(SelectionFocus.of(planning: selecting(newYork), state: state))
    #expect(focus.routes == [mine])
}

@Test func theFocusNeverChangesTheState() throws {
    let state = try twoRoutes()
    let copy = state
    _ = SelectionFocus.of(planning: selecting(newYork), state: state)
    #expect(state == copy)
}
