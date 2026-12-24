import Foundation
import JBGeo
import JBRules
import JBSim
import JBWorld
import Testing

private let dakota = PlaneTypeID("dakota")
private let skymaster = PlaneTypeID("skymaster")

private func builtWind() throws -> WindGrid {
    let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()  // JBSimTests
        .deletingLastPathComponent()  // Tests
        .deletingLastPathComponent()  // JBCore
        .deletingLastPathComponent()  // Packages
        .deletingLastPathComponent()
    return try WindFile.decode(Data(contentsOf: root.appendingPathComponent("App/Resources/World/wind.bin")))
}

/// The built catalog with every type and option open, so that the cabins can be chosen too.
private func openWorld() throws -> World {
    var catalog = try builtPlanes()
    for i in catalog.types.indices { catalog.types[i].available = true }
    for i in catalog.parts.cabin.indices {
        catalog.parts.cabin[i].available = true
        catalog.parts.cabin[i].key.fromYear = nil
        catalog.parts.cabin[i].key.start = true
    }
    return World(airports: [], planes: catalog)
}

/// A workshop with those parts chosen, one after another.
private func workshop(_ type: PlaneTypeID, _ parts: [(PartSlot, String)] = [], airport: AirportID? = newYork,
                      in world: World) -> Workshop {
    var workshop = Workshop(airport: airport)
    workshop.choose(type: type, in: world)
    for (slot, part) in parts { workshop.choose(PartID(part), for: slot, in: world) }
    return workshop
}

/// Type, parts, then range, cruise, seats, price and runway need as hand-worked on #40.
private let examples: [(PlaneTypeID, [(PartSlot, String)], Double, Double, Int, Double, Double)] = [
    (dakota, [(.wings, "long-span"), (.tanks, "extra")], 1_814.4, 270, 18, 129_780, 1_150),
    (skymaster, [(.tanks, "extra")], 3_808, 360, 39, 927_000, 1_600),
    (dakota, [(.tanks, "ferry")], 1_875, 270, 15, 126_000, 1_000),
    (dakota, [(.wings, "long-span"), (.engines, "economy"), (.tanks, "ferry")],
     2_146.5, 256.5, 15, 132_300, 1_150),
]

@Test(arguments: 0..<4)
func workshopNumbersForTheFourExampleDesignsEqualTheCoresStats(index: Int) throws {
    let (type, parts, rangeKm, cruiseKmh, seats, price, runwayM) = examples[index]
    let world = try planeWorld()
    let model = workshop(type, parts, in: world)
    let shown = try #require(model.stats(in: world))
    #expect(shown == DesignRules.stats(of: model.spec, in: world.planes))
    #expect(abs(shown.rangeKm - rangeKm) < 1e-9)
    #expect(abs(shown.cruiseKmh - cruiseKmh) < 1e-9)
    #expect(shown.seats == seats)
    #expect(shown.priceDollars == price)
    #expect(abs(shown.runwayNeedM - runwayM) < 1e-9)
}

/// Every option of 3.2, and the stats its multipliers touch.
private let touched: [(PartSlot, String, Set<Workshop.Stat>)] = [
    (.wings, "standard", []),
    (.wings, "long-span", [.range, .runway, .price]),
    (.wings, "short-field", [.range, .cruise, .runway, .price]),
    (.engines, "standard", []),
    (.engines, "power", [.cruise, .runway, .price, .fuelCost]),
    (.engines, "economy", [.range, .cruise, .fuelCost]),
    (.tanks, "standard", []),
    (.tanks, "extra", [.range, .seats, .price]),
    (.tanks, "ferry", [.range, .seats, .price]),
    (.cabin, "standard", []),
    (.cabin, "sleeper", [.seats, .price]),
    (.cabin, "tourist", [.seats]),
    (.cabin, "freighter", [.seats]),
    (.cabin, "combi", [.seats]),
]

@Test(arguments: touched.indices)
func choosingOneOptionChangesOnlyTheNumbersItsMultipliersTouch(index: Int) throws {
    let (slot, part, expected) = touched[index]
    let world = try openWorld()
    // Pressurized, so that sleeper berths can be chosen.
    let type = PlaneTypeID("connie")
    let before = try #require(workshop(type, in: world).stats(in: world))
    let after = try #require(workshop(type, [(slot, part)], in: world).stats(in: world))
    var changed: Set<Workshop.Stat> = []
    if after.rangeKm != before.rangeKm { changed.insert(.range) }
    if after.cruiseKmh != before.cruiseKmh { changed.insert(.cruise) }
    if after.runwayNeedM != before.runwayNeedM { changed.insert(.runway) }
    if after.seats != before.seats { changed.insert(.seats) }
    if after.priceDollars != before.priceDollars { changed.insert(.price) }
    if after.fuelCost != before.fuelCost { changed.insert(.fuelCost) }
    #expect(changed == expected)
}

/// What each option shows before it is tapped is the same set of numbers.
@Test(arguments: touched.indices)
func eachOptionSaysItsTradeOffBeforeItIsTapped(index: Int) throws {
    let (slot, part, expected) = touched[index]
    let world = try openWorld()
    let choices = workshop(PlaneTypeID("connie"), in: world).choices(for: slot, in: world)
    let choice = try #require(choices.first { $0.id == PartID(part) })
    #expect(Set(choice.effects.map(\.stat)) == expected)
}

@Test func aTradeOffIsInPercent() throws {
    let world = try planeWorld()
    let ferry = try #require(Workshop(airport: nil).choices(for: .tanks, in: world).last)
    #expect(ferry.effects == [Workshop.Effect(stat: .range, percent: 25),
                              Workshop.Effect(stat: .seats, percent: -25),
                              Workshop.Effect(stat: .price, percent: 5)])
}

@Test(arguments: [dakota, skymaster])
func withThePlaceholderYear1950EveryWingEngineAndTankOptionIsAvailableAndNoCabinOptionIs(
    type: PlaneTypeID
) throws {
    let world = try planeWorld()
    let model = workshop(type, in: world)
    for slot in [PartSlot.wings, .engines, .tanks] {
        let choices = model.choices(for: slot, in: world)
        #expect(choices.count == 3)
        let closed = choices.filter { !$0.offered }
        #expect(closed.isEmpty)
    }
    // No cabin but the Standard one every plane has.
    let cabins = model.choices(for: .cabin, in: world).filter { $0.offered }.map(\.id)
    #expect(cabins == [.standard])
}

@Test func anOptionThatIsNotOfferedCannotBeChosen() throws {
    let world = try planeWorld()
    #expect(workshop(dakota, [(.cabin, "tourist")], in: world).spec == .startingDakota)
    #expect(workshop(PlaneTypeID("connie"), in: world).spec == .startingDakota)
    #expect(workshop(dakota, [(.wings, "swept")], in: world).spec == .startingDakota)
}

@Test func onlyTheTypesThatCanBeBoughtAreListed() throws {
    let world = try planeWorld()
    #expect(Workshop(airport: nil).types(in: world).map(\.id) == [dakota, skymaster])
}

@Test func sleeperBerthsIsOfferedOnlyOnPressurizedTypes() throws {
    let world = try openWorld()
    for type in world.planes.types {
        let model = workshop(type.id, in: world)
        let sleeper = try #require(model.choices(for: .cabin, in: world).first { $0.id == PartID("sleeper") })
        #expect(sleeper.offered == type.pressurized, "\(type.name)")
    }
}

@Test func aPartTheNewTypeCannotHaveGoesBackToStandard() throws {
    let world = try openWorld()
    var model = workshop(PlaneTypeID("connie"), [(.cabin, "sleeper"), (.tanks, "extra")], in: world)
    model.choose(type: dakota, in: world)
    #expect(model.spec.cabin == .standard)
    // S1.6c: buying is one action (Systems Detail 3.3); was PartID("extra"): a type opens on its stock design.
    #expect(model.spec.tanks == .standard)
}

@Test func theRingForASelectedDesignAtASelectedAirportEqualsTheRingFunctions() throws {
    let world = try planeWorld()
    let wind = try builtWind()
    var model = workshop(skymaster, [(.tanks, "extra")], airport: gander, in: world)
    model.updateRing(in: world, wind: wind)
    let stats = try #require(model.stats(in: world))
    let centre = try #require(world.airport(gander)).place
    #expect(model.ringKm == RangeRing.windDistancesKm(
        around: centre, stillAirRangeKm: stats.rangeKm, cruiseKmh: stats.cruiseKmh, wind: wind))
    #expect(model.ringKm.count == 72)
}

@Test func changingAPartRecomputesTheRingAndChangingNothingDoesNot() throws {
    let world = try planeWorld()
    let wind = try builtWind()
    var model = Workshop(airport: newYork)
    model.updateRing(in: world, wind: wind)
    let first = model.ringKm
    #expect(model.ringsComputed == 1)

    // Nothing, and the part already chosen.
    model.updateRing(in: world, wind: wind)
    model.choose(.standard, for: .tanks, in: world)
    model.choose(type: dakota, in: world)
    model.updateRing(in: world, wind: wind)
    #expect(model.ringsComputed == 1)

    model.choose(PartID("ferry"), for: .tanks, in: world)
    model.updateRing(in: world, wind: wind)
    #expect(model.ringsComputed == 2)
    #expect(model.ringKm != first)
}

@Test func tappingAnotherAirportMovesTheRingAndTappingNoneKeepsIt() throws {
    let world = try planeWorld()
    let wind = try builtWind()
    var model = Workshop(airport: newYork)
    model.updateRing(in: world, wind: wind)
    let atNewYork = model.ringKm
    model.tap(london)
    model.updateRing(in: world, wind: wind)
    #expect(model.airport == london)
    #expect(model.ringKm != atNewYork)
    model.tap(nil)
    #expect(model.airport == london)
}

@Test func withNoAirportThereIsNoRing() throws {
    var model = Workshop(airport: nil)
    model.updateRing(in: try planeWorld(), wind: try builtWind())
    #expect(model.ringKm.isEmpty)
}

@Test func theWorkshopOpensAtTheSelectedAirportOrElseWhereTheFirstRouteStarts() throws {
    let flying = try gameWithARoute()
    #expect(Workshop.openingAirport(selected: gander, state: flying) == gander)
    #expect(Workshop.openingAirport(selected: nil, state: flying) == newYork)
    #expect(Workshop.openingAirport(selected: nil, state: .newGame()) == nil)
}

/// A game with that much cash, and the stock Dakota saved or not.
private func game(cash: Double, saved: Bool = true) throws -> GameState {
    var state = GameState.newGame()
    state.cash = Money(cash)
    guard saved else { return state }
    return try Engine.apply(.saveDesign(design("Dak")), to: state, world: planeWorld()).get().0
}

private let dak = DesignID("design-1")

@Test(arguments: [true, false])
func buyButtonIsDisabledWithAReasonWhenCashIsBelowThePrice(saved: Bool) throws {
    let world = try planeWorld()
    let model = Workshop(airport: nil)
    let poor = try game(cash: 119_999, saved: saved)
    #expect(model.buying(in: poor, world: world) == .cashShort(priceDollars: 120_000, shortDollars: 1))
}

@Test func aRefusedBuyLeavesCashAndFleetUnchanged() throws {
    var session = GameSession(state: try game(cash: 119_999))
    let before = session.state
    #expect(throws: CommandError.insufficientCash) {
        try session.apply(.buyPlane(dak, name: ""), world: planeWorld()).get()
    }
    #expect(session.state.cash == before.cash)
    #expect(session.state.fleet == before.fleet)
}

// S1.6c: buying is one action (Systems Detail 3.3); was buyButtonAsksForASavedDesignFirst, which expected
// .notSaved for parts that were not saved. Now Buy is ready whenever cash allows.
@Test func buyButtonIsReadyWhetherOrNotThePartsAreSaved() throws {
    let world = try planeWorld()
    let model = Workshop(airport: nil)
    let unsaved = try game(cash: 500_000, saved: false)
    let justEnough = try game(cash: 120_000)
    #expect(model.buying(in: unsaved, world: world) == .ready(priceDollars: 120_000))
    #expect(model.buying(in: justEnough, world: world) == .ready(priceDollars: 120_000))
    #expect(model.savedDesign(in: justEnough) == dak)
    // Another set of parts is not that design.
    #expect(workshop(dakota, [(.tanks, "extra")], in: world).savedDesign(in: justEnough) == nil)
}

@Test func buyingAPlaneTakesExactlyTheDesignsPriceFromCash() throws {
    let world = try planeWorld()
    var session = GameSession(state: try game(cash: 200_000.25, saved: false))
    let model = workshop(dakota, [(.wings, "long-span"), (.tanks, "extra")], in: world)
    _ = try session.apply(.saveDesign(Design(name: "Ocean Dak", spec: model.spec)), world: world).get()
    // S1.6c: buying is one action; was .ready(id, price) then .buyPlane(id).
    guard case let .ready(price) = model.buying(in: session.state, world: world) else {
        Issue.record("the buy button is not ready")
        return
    }
    #expect(price == 129_780)
    _ = try session.apply(model.buyCommand(), world: world).get()
    #expect(session.state.cash == Money(200_000.25 - 129_780))
    #expect(session.state.fleet[PlaneID("plane-2")]?.spec == model.spec)
}

// MARK: - The design on screen would chart (Systems Detail 4.5 item 7)

private func skymasterWorkshop(from airport: AirportID = newYork) throws -> (Workshop, World) {
    let world = try builtWorld()
    var shop = Workshop(airport: airport)
    shop.choose(type: skymaster, in: world)
    return (shop, world)
}

@Test func workshopWouldChartFromTheAirportItsRingIsOn() throws {
    let (shop, world) = try skymasterWorkshop()
    let state = GameState.newGame()
    let would = shop.wouldChart(on: state, world: world)
    #expect(would.contains(AirportID("CYQX")))  // a stock Skymaster charts Gander (4.5 golden)
    // The same list as the engine's preview of saving that design from that airport, nearest first.
    guard case let .design(preview) = Engine.preview(
        .saveDesign(Design(name: "x", spec: shop.spec)), on: state, world: world, alsoReached: [newYork])
    else { Issue.record("no design preview"); return }
    #expect(would == preview.wouldChart)
    // Nearest first: distances from New York never fall.
    let km = would.compactMap(world.airport).map {
        GreatCircle.distanceKm(from: world.airport(newYork)!.place, to: $0.place)
    }
    #expect(km == km.sorted())
}

@Test func theRingsAirportDecidesWhereTheWorkshopChartsFrom() throws {
    let (fromNewYork, world) = try skymasterWorkshop()
    let (fromLondon, _) = try skymasterWorkshop(from: AirportID("EGLL"))
    let state = GameState.newGame()
    #expect(fromNewYork.wouldChart(on: state, world: world) != fromLondon.wouldChart(on: state, world: world))
}

@Test func workshopWouldChartIsEmptyForTheDesignAlreadyFlown() throws {
    let world = try builtWorld()
    let shop = Workshop(airport: newYork)  // the stock Dakota the game starts with
    // After a new game the shell charts what the starting plane flies to (4.5 item 6).
    #expect(shop.wouldChart(on: Engine.charting(GameState.newGame(), world: world), world: world).isEmpty)
}

@Test func workshopWouldChartWithNoAirportIsEmpty() throws {
    var shop = Workshop(airport: nil)
    let world = try builtWorld()
    shop.choose(type: skymaster, in: world)
    #expect(shop.wouldChart(on: GameState.newGame(), world: world).isEmpty)
}

@Test func workshopPreviewNeverChangesTheState() throws {
    let (shop, world) = try skymasterWorkshop()
    let state = GameState.newGame()
    _ = shop.wouldChart(on: state, world: world)
    #expect(state == GameState.newGame())
}

@Test func chartedEventListsNewCitiesNearestFirstForEachChange() throws {
    let (shop, world) = try skymasterWorkshop()
    var state = GameState.newGame()
    state.reached.insert(newYork)
    let would = shop.wouldChart(on: state, world: world)
    let (_, events) = try Engine.apply(.saveDesign(Design(name: "Sky 1", spec: shop.spec)), to: state, world: world).get()
    #expect(events.contains(.charted(would)))
    #expect(events.filter { if case .charted = $0 { true } else { false } }.count == 1)
}
