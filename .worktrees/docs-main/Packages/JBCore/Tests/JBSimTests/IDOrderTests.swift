import JBRules
import JBSim
import JBWorld
import Testing

/// "plane-N" and "design-N" are numbered as they are made, and sort that way.
@Test func planeIdsSortByPurchaseOrderPastNinePlanes() throws {
    let world = try planeWorld()
    var state = GameState.newGame()
    state.cash = Money(10_000_000)
    state = try Engine.apply(.saveDesign(design("Dak")), to: state, world: world).get().0
    for _ in 1...10 {
        state = try Engine.apply(.buyPlane(DesignID("design-1"), name: "Dak"), to: state, world: world).get().0
    }
    let bought = (1...11).map { PlaneID("plane-\($0)") }
    #expect(state.idlePlanes == bought)
    #expect(state.idlePlanes.first == PlaneID("plane-1"))
    #expect(PlaneID("plane-2") < PlaneID("plane-10"))

    // With plane-1 flying, the oldest idle plane is plane-2, not plane-10.
    state = withALongRangePlane(state)
    let (flying, _) = try Engine.apply(.createRoute(stops: [newYork, london], planes: [PlaneID("plane-1")]),
                                       to: state, world: world).get()
    #expect(RouteTap(on: gander, selected: newYork, state: flying).command
        == .createRoute(stops: [newYork, gander], planes: [PlaneID("plane-2")]))
}

@Test func designIdsSortByTheOrderTheyWereSaved() {
    let ids = [10, 2, 1, 11, 9].map { DesignID("design-\($0)") }
    #expect(ids.sorted() == [1, 2, 9, 10, 11].map { DesignID("design-\($0)") })
}

/// An id that is not numbered still has one fixed place, so the order never depends on the run.
@Test func idsWithoutANumberStillSortTheSameWayEveryTime() {
    let ids = ["plane-2", "plane-b", "plane-10", "plane-a", "other-3", "plane-02"].map { PlaneID($0) }
    #expect(ids.sorted() == ids.reversed().sorted())
    #expect(Set(ids.sorted().map(\.value)).count == ids.count)
    #expect(PlaneID("plane-02") != PlaneID("plane-2"))
    #expect((PlaneID("plane-02") < PlaneID("plane-2")) != (PlaneID("plane-2") < PlaneID("plane-02")))
}
