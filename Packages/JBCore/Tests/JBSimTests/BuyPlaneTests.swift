import JBRules
import JBSim
import JBWorld
import Testing

/// A game with one saved design, 120,000 x 1.05 x 1.03 = 129,780, and the cash given.
private func gameWithADesign(cash: Double) throws -> GameState {
    var state = GameState.newGame()
    state.cash = Money(cash)
    return try Engine.apply(.saveDesign(design("Ocean Dak", wings: "long-span", tanks: "extra")),
                            to: state, world: planeWorld()).get().0
}

private let oceanDak = DesignID("design-1")
private let second = PlaneID("plane-2")

private func buy(_ state: GameState, _ id: DesignID = oceanDak) throws
    -> Result<(GameState, [Event]), CommandError> {
    Engine.apply(.buyPlane(id, name: "Shamrock"), to: state, world: try planeWorld())
}

struct BuyPlaneTests {
    @Test func buyingChargesThePriceAndAddsAnIdlePlaneBuiltToTheDesign() throws {
        let before = try gameWithADesign(cash: 200_000)
        let (after, events) = try buy(before).get()
        #expect(after.cash == Money(200_000 - 129_780))
        #expect(events == [.planeBought(second)])
        let spec = try #require(before.designs[oceanDak]).spec
        #expect(after.fleet[second] == Plane(id: second, name: "Shamrock", spec: spec))
        #expect(after.fleet.count == 2)
        #expect(after.planeCount == 2)
        #expect(after.idlePlanes == [PlaneID("plane-1"), second])
        let (more, _) = try buy(try { var rich = after; rich.cash = Money(129_780); return rich }()).get()
        #expect(more.fleet[PlaneID("plane-3")] != nil)
    }

    @Test(arguments: [0.0, 100_000, 129_779.99])
    func buyingWithoutTheCashFailsAndChangesNothing(cash: Double) throws {
        let before = try gameWithADesign(cash: cash)
        let state = before
        #expect(throws: CommandError.insufficientCash) { try buy(state).get() }
        #expect(state == before)
    }

    @Test func payingExactlyTheCashLeavesNothing() throws {
        let (after, _) = try buy(try gameWithADesign(cash: 129_780)).get()
        #expect(after.cash == Money(0))
        #expect(after.fleet.count == 2)
    }

    @Test func anUnknownDesignCannotBeBought() throws {
        let state = try gameWithADesign(cash: 1_000_000)
        #expect(throws: CommandError.unknownDesign) { try buy(state, DesignID("design-9")).get() }
    }

    /// Nothing saves such a design, but a save may carry one from a build with other data.
    @Test(arguments: [
        (design("Later", "connie"), CommandError.notAvailable),
        (design("Gone", "concorde"), .unknownOption),
    ])
    func aDesignThatIsNotOfferedCannotBeBought(held: Design, reason: CommandError) throws {
        var state = GameState.newGame()
        state.cash = Money(10_000_000)
        state.designs = [oceanDak: held]
        #expect(throws: reason) { try buy(state).get() }
    }

    @Test func aPlaneKeepsItsDesignAsBought() throws {
        var (state, _) = try buy(try gameWithADesign(cash: 200_000)).get()
        let bought = try #require(state.fleet[second])
        state.designs[oceanDak] = design("Ocean Dak", "skymaster", tanks: "ferry")
        #expect(state.fleet[second] == bought)
        state.designs = [:]
        #expect(state.fleet[second] == bought)
    }

    @Test func createRouteStillTakesTheFirstIdlePlane() throws {
        let owned = withALongRangePlane(try buy(try gameWithADesign(cash: 200_000)).get().0)
        let first = RouteTap(on: london, selected: newYork, state: owned)
        #expect(first.command == .createRoute(stops: [newYork, london], planes: [PlaneID("plane-1")]))
        let (flying, _) = try Engine.apply(try #require(first.command), to: owned, world: planeWorld()).get()
        let next = RouteTap(on: gander, selected: newYork, state: flying)
        #expect(next.command == .createRoute(stops: [newYork, gander], planes: [second]))
    }

    @Test func applyAndAdvanceChangeNothingInPlaceAndGiveTheSameResultEveryTime() throws {
        let before = try gameWithADesign(cash: 200_000)
        let copy = before
        let once = try buy(before).get().0
        #expect(try buy(before).get().0 == once)
        #expect(Engine.advance(once, by: FlightHours(7)) == Engine.advance(once, by: FlightHours(7)))
        #expect(before == copy)
    }
}
