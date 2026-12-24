import JBGeo
import JBRules
import JBSim
import JBWorld
import Testing

// S1.6d T3: the plane the globe is lit for is always in sight (Systems Detail 16.3 item 7, Design Language 7.7).
// Selecting a city with an idle plane shows that plane before any line: its name and range. Tapping it takes
// the next idle plane; a plane just bought becomes the planning plane.

private let world = try! builtWorld()

private func selected(_ airport: AirportID = newYork) -> Planning {
    var planning = Planning()
    planning.select(airport)
    return planning
}

@Test func theCityCardNamesThePlanningPlane() throws {
    let state = game(flying: ["dakota", "skymaster"])
    var planning = selected()
    let first = try #require(PlanningPlane.of(planning, in: state, world: world))
    #expect(first.id == PlaneID("plane-1"))
    // An unnamed plane is called by its type.
    #expect(first.name == "Dakota")
    let dakota = try #require(DesignRules.stats(of: PlaneSpec(type: PlaneTypeID("dakota")), in: world.planes))
    #expect(first.rangeKm == dakota.rangeKm)
    #expect(first.rangeText == "1,500 km")
    #expect(dakota.rangeKm == 1_500)
    #expect(first.canChange)
    // Tapping it takes the next idle plane, and the card follows.
    planning.changePlane(in: state)
    let second = try #require(PlanningPlane.of(planning, in: state, world: world))
    #expect(second.id == PlaneID("plane-2"))
    #expect(second.name == "Skymaster")
    #expect(second.rangeKm > first.rangeKm)
}

@Test func aNamedPlaneIsCalledByItsName() throws {
    var state = game(flying: ["dakota"])
    state.fleet[PlaneID("plane-1")]?.name = "Spirit"
    #expect(try #require(PlanningPlane.of(selected(), in: state, world: world)).name == "Spirit")
}

@Test func withOnePlaneThereIsNoOtherToTake() throws {
    let card = try #require(PlanningPlane.of(selected(), in: .newGame(), world: world))
    #expect(!card.canChange)
}

@Test func withNoIdlePlaneThereIsNoPlaneOnTheCard() throws {
    let busy = try Engine.apply(.createRoute(stops: [newYork, AirportID("KPHL")], planes: [PlaneID("plane-1")]),
                                to: .newGame(), world: world).get().0
    #expect(PlanningPlane.of(selected(), in: busy, world: world) == nil)
    #expect(PlanningPlane.of(Planning(), in: .newGame(), world: world) == nil)
}

@Test func aPlaneJustBoughtBecomesThePlanningPlane() throws {
    var state = GameState.newGame()
    state.cash.dollars = 9_000_000
    var planning = selected()
    #expect(planning.plane(in: state) == PlaneID("plane-1"))
    let (after, events) = try Engine.apply(.buyBuilt(PlaneSpec(type: PlaneTypeID("dakota")), name: ""),
                                           to: state, world: world).get()
    planning.noticeBought(in: events)
    #expect(planning.plane(in: after) == PlaneID("plane-2"))
    // Events with no purchase change nothing.
    planning.noticeBought(in: [.charted([gander])])
    #expect(planning.plane(in: after) == PlaneID("plane-2"))
}
