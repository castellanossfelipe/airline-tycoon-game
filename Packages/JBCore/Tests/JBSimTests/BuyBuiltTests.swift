import JBRules
import JBSim
import JBWorld
import Testing

// S1.6c T8: Buy is one action. It buys a plane built to the parts on screen and saves those
// parts as a design in the same command, unless they are saved already (Systems Detail 3.3).

private func spec(_ type: String = "dakota", wings: String = "standard", engines: String = "standard",
                  tanks: String = "standard", cabin: String = "standard") -> PlaneSpec {
    design("", type, wings: wings, engines: engines, tanks: tanks, cabin: cabin).spec
}

private func rich(_ cash: Double = 5_000_000) -> GameState {
    var state = GameState.newGame()
    state.cash = Money(cash)
    return state
}

private func buyBuilt(_ built: PlaneSpec, name: String = "", on state: GameState, world: World) throws
    -> (GameState, [Event]) {
    try Engine.apply(.buyBuilt(built, name: name), to: state, world: world).get()
}

struct BuyBuiltTests {
    @Test func buyingSavesTheDesignOnce() throws {
        let world = try planeWorld()
        let built = spec(wings: "long-span", tanks: "extra")
        let (after, events) = try buyBuilt(built, name: "Shamrock", on: rich(200_000), world: world)
        #expect(events == [.designSaved(DesignID("design-1")), .planeBought(PlaneID("plane-2"))])
        #expect(after.designs.count == 1)
        #expect(after.designCount == 1)
        #expect(after.designs[DesignID("design-1")]?.spec == built)
        #expect(after.cash == Money(200_000 - 129_780))
        #expect(after.fleet[PlaneID("plane-2")] == Plane(id: PlaneID("plane-2"), name: "Shamrock", spec: built))
        #expect(after.idlePlanes.contains(PlaneID("plane-2")))
        // The same parts again: another plane, no second design.
        var topped = after
        topped.cash = Money(200_000)
        let (again, more) = try buyBuilt(built, on: topped, world: world)
        #expect(more == [.planeBought(PlaneID("plane-3"))])
        #expect(again.designs == after.designs)
        #expect(again.fleet.count == 3)
    }

    @Test func buyingAlreadySavedPartsAddsNoDesign() throws {
        let world = try planeWorld()
        let saved = design("Ocean Dak", wings: "long-span", tanks: "extra")
        let (state, _) = try Engine.apply(.saveDesign(saved), to: rich(), world: world).get()
        let (after, events) = try buyBuilt(saved.spec, on: state, world: world)
        #expect(events == [.planeBought(PlaneID("plane-2"))])
        #expect(after.designs == state.designs)
        #expect(after.designCount == state.designCount)
        #expect(after.fleet[PlaneID("plane-2")]?.spec == saved.spec)
    }

    @Test func defaultDesignNameCountsPerType() throws {
        let world = try planeWorld()
        var state = rich()
        func buy(_ built: PlaneSpec) throws -> String {
            let (after, events) = try buyBuilt(built, on: state, world: world)
            state = after
            guard case let .designSaved(id)? = events.first else { return "no design saved" }
            return after.designs[id]?.name ?? "missing"
        }
        #expect(try buy(spec()) == "Dakota 1")
        #expect(try buy(spec(tanks: "extra")) == "Dakota 2")
        #expect(try buy(spec("skymaster")) == "Skymaster 1")
        #expect(try buy(spec("skymaster", tanks: "extra")) == "Skymaster 2")
    }

    @Test func aDesignTheNameOfWhichIsOtherwiseStillCountsTowardN() throws {
        let world = try planeWorld()
        let (state, _) = try Engine.apply(.saveDesign(design("Hauler")), to: rich(), world: world).get()
        let (after, events) = try buyBuilt(spec(tanks: "extra"), on: state, world: world)
        guard case let .designSaved(id)? = events.first else { Issue.record("no design saved"); return }
        #expect(after.designs[id]?.name == "Dakota 2")
    }

    @Test(arguments: ["Dakota 2", "dakota 2", "DAKOTA 2"])
    func defaultDesignNameSkipsATakenName(taken: String) throws {
        let world = try planeWorld()
        let (state, _) = try Engine.apply(.saveDesign(design(taken)), to: rich(), world: world).get()
        // One Dakota design, so n starts at 2, which is taken.
        let (after, events) = try buyBuilt(spec(tanks: "extra"), on: state, world: world)
        guard case let .designSaved(id)? = events.first else { Issue.record("no design saved"); return }
        #expect(after.designs[id]?.name == "Dakota 3")
    }

    @Test(arguments: [
        (spec(), "", 99_999.0, CommandError.insufficientCash),
        (spec("connie"), "", 9_000_000, .notAvailable),
        (spec(wings: "swept"), "", 9_000_000, .unknownOption),
        (spec("concorde"), "", 9_000_000, .unknownOption),
        (spec(), "ABCDEFGHIJKLMNOPQRSTUVWXY", 9_000_000, .badName),
    ])
    func aRefusedBuySavesNothing(built: PlaneSpec, name: String, cash: Double, error: CommandError) throws {
        let world = try planeWorld()
        let before = rich(cash)
        #expect(throws: error) { try Engine.apply(.buyBuilt(built, name: name), to: before, world: world).get() }
        // A state is a value, so a refusal can only be seen as no design and no new plane in the
        // result of a buy that would have gone through: none is returned.
        if case .success = Engine.apply(.buyBuilt(built, name: name), to: before, world: world) {
            Issue.record("expected a refusal")
        }
        #expect(before.designs.isEmpty)
        #expect(before.fleet.count == 1)
    }

    @Test func buyingChartsLikeSavingThenBuying() throws {
        let world = try builtWorld()
        var state = Engine.charting(rich(), world: world)
        state.reached.insert(AirportID("KLGA"))
        let built = spec("skymaster", tanks: "extra")
        let expected = Engine.wouldChart(.saveDesign(Design(name: "", spec: built)), on: state, world: world)
        #expect(!expected.isEmpty)
        let (after, events) = try buyBuilt(built, on: state, world: world)
        let charted = events.compactMap { event -> [AirportID]? in
            if case let .charted(list) = event { list } else { nil }
        }
        #expect(charted == [expected])
        #expect(Set(expected).isSubset(of: after.charted))
        #expect(Engine.wouldChart(.buyBuilt(built, name: ""), on: state, world: world) == expected)
    }

    @Test func buyingTheStockDesignWithoutTouchingAPart() throws {
        let world = try planeWorld()
        let shop = Workshop(airport: nil)
        let (after, events) = try Engine.apply(shop.buyCommand(), to: rich(200_000), world: world).get()
        #expect(events == [.designSaved(DesignID("design-1")), .planeBought(PlaneID("plane-2"))])
        #expect(after.designs.count == 1)
        #expect(after.fleet.count == 2)
    }

    @Test func buyingByDesignStillBuysFromTheSavedDesign() throws {
        let world = try planeWorld()
        let (state, _) = try Engine.apply(.saveDesign(design("Ocean Dak")), to: rich(), world: world).get()
        let (after, events) = try Engine.apply(.buyPlane(DesignID("design-1"), name: ""), to: state, world: world).get()
        #expect(events == [.planeBought(PlaneID("plane-2"))])
        #expect(after.designs == state.designs)
    }

    @Test func workshopBuyingIsReadyWheneverCashAllowsSavedOrNot() throws {
        let world = try planeWorld()
        let shop = Workshop(airport: nil)
        let unsaved = rich(500_000)
        #expect(shop.buying(in: unsaved, world: world) == .ready(priceDollars: 120_000))
        let (saved, _) = try Engine.apply(.saveDesign(design("Stock")), to: unsaved, world: world).get()
        #expect(shop.buying(in: saved, world: world) == .ready(priceDollars: 120_000))
        #expect(shop.buying(in: rich(119_999), world: world) == .cashShort(priceDollars: 120_000, shortDollars: 1))
    }

    @Test func aTypeOpensOnItsStockDesign() throws {
        let world = try planeWorld()
        var shop = Workshop(airport: nil)
        shop.choose(type: PlaneTypeID("dakota"), in: world)
        shop.choose(PartID("extra"), for: .tanks, in: world)
        shop.choose(PartID("long-span"), for: .wings, in: world)
        // The type already on screen keeps its parts.
        shop.choose(type: PlaneTypeID("dakota"), in: world)
        #expect(shop.spec.tanks == PartID("extra"))
        // Another type opens on Standard in every slot, even a part it also offers.
        shop.choose(type: PlaneTypeID("skymaster"), in: world)
        #expect(shop.spec == PlaneSpec(type: PlaneTypeID("skymaster")))
    }

    @Test func workshopBuyCommandIsBuiltFromTheScreen() throws {
        let world = try planeWorld()
        var shop = Workshop(airport: nil)
        shop.choose(PartID("extra"), for: .tanks, in: world)
        #expect(shop.buyCommand() == .buyBuilt(shop.spec, name: ""))
        #expect(shop.buyCommand(planeName: "Shamrock") == .buyBuilt(shop.spec, name: "Shamrock"))
    }
}
