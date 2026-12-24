import JBGeo
import JBRules
import JBSim
import JBWorld
import Testing

// The selected airport, the planning plane and what may be drawn (issue #46, steps 5 and 8 to 10).

private let philadelphia = AirportID("KPHL")
private let one = PlaneID("plane-1")
private let two = PlaneID("plane-2")
private let three = PlaneID("plane-3")

private let builtTestWorld = try! builtWorld()

extension Planning {
    /// S1.6d: a tap is judged with the game and the world; these tests tap with a new game's Dakota.
    fileprivate mutating func tap(_ picked: AirportID?) {
        tap(picked, in: .newGame(), world: builtTestWorld)
    }
}

private func planning(_ selected: AirportID? = newYork) -> Planning {
    var planning = Planning()
    planning.select(selected)
    return planning
}

@Test func aSecondTapOnAnotherAirportOnlySelectsIt() {
    var planning = planning()
    planning.tap(london)
    #expect(planning.selected == london)
    #expect(planning.destination == nil)
}

@Test func aTapOnNoAirportDeselectsAndShutsTheCard() {
    var planning = planning()
    planning.finish(.init(from: newYork, to: philadelphia))
    #expect(planning.destination == philadelphia)
    // S1.6d: an empty tap keeps the line up (16.3 item 6), so the card stays; was: deselected and shut the card.
    planning.tap(nil)
    #expect(planning.selected == newYork)
    #expect(planning.destination == philadelphia)
    // With no line up it still deselects.
    planning.dismissCard()
    planning.tap(nil)
    #expect(planning.selected == nil)
}

@Test func shuttingTheCardKeepsTheAirportSelected() {
    var planning = planning()
    planning.finish(.init(from: newYork, to: philadelphia))
    planning.dismissCard()
    #expect(planning.selected == newYork)
    #expect(planning.destination == nil)
}

@Test func thePlanningPlaneIsTheOldestIdleOne() throws {
    var state = game(flying: ["dakota", "dakota", "dakota"])
    #expect(planning().plane(in: state) == one)
    state = try Engine.apply(.createRoute(stops: [newYork, philadelphia], planes: [one]), to: state,
                             world: builtWorld()).get().0
    #expect(planning().plane(in: state) == two)
}

@Test func changePlaneStepsThroughTheIdlePlanesInPurchaseOrderAndWraps() {
    let state = game(flying: ["dakota", "skymaster", "dakota"])
    var planning = planning()
    var seen: [PlaneID?] = [planning.plane(in: state)]
    for _ in 0..<3 {
        planning.changePlane(in: state)
        seen.append(planning.plane(in: state))
    }
    #expect(seen == [one, two, three, one])
}

@Test func withOneIdlePlaneChangePlaneDoesNothing() {
    let state = GameState.newGame()
    var planning = planning()
    planning.changePlane(in: state)
    #expect(planning.plane(in: state) == one)
}

@Test func aChosenPlaneThatIsNoLongerIdleGivesWayToTheOldestIdle() throws {
    var state = game(flying: ["dakota", "dakota"])
    var planning = planning()
    planning.changePlane(in: state)
    state = try Engine.apply(.createRoute(stops: [newYork, philadelphia], planes: [two]), to: state,
                             world: builtWorld()).get().0
    #expect(planning.plane(in: state) == one)
}

@Test func withNoIdlePlaneNothingCanBeDrawnAndTheAirportCardSaysWhy() throws {
    let state = try gameWithARoute()
    let planning = planning()
    #expect(planning.plane(in: state) == nil)
    #expect(planning.drawableAirport(in: state, workshopUp: false) == nil)
    #expect(planning.message(in: state) == "All your planes are flying. Buy one in the workshop.")
    #expect(planning.command(to: gander, in: state) == nil)
}

@Test func drawingIsFromTheSelectedAirportAndOffInTheWorkshopOrWithNothingSelected() {
    let state = GameState.newGame()
    #expect(planning().drawableAirport(in: state, workshopUp: false) == newYork)
    #expect(planning().drawableAirport(in: state, workshopUp: true) == nil)
    #expect(planning(nil).drawableAirport(in: state, workshopUp: false) == nil)
    #expect(planning().message(in: state) == nil)
}

@Test func theCommandFliesThePlanningPlaneFromTheSelectedAirport() {
    let state = GameState.newGame()
    #expect(planning().command(to: london, in: state) == .createRoute(stops: [newYork, london], planes: [one]))
    #expect(planning(nil).command(to: london, in: state) == nil)
}

@Test func theRingIsThePlanningPlanesWithTheTakeoffAtTheSelectedAirport() throws {
    let built = try builtWorld()
    let strip = Airport(id: AirportID("SHRT"), city: "Strip", name: "Strip", tags: [], latDeg: 41,
                        lonDeg: -74, elevationFt: 0, baseRunwayM: 800)
    let world = World(airports: built.allAirports + [strip], planes: built.planes, wind: built.wind)
    // 800 m for a 1,000 m need: the range is multiplied by 0.8.
    #expect(planning(strip.id).ringKm(in: .newGame(), world: world) == RangeRing.windDistancesKm(
        around: strip.place, stillAirRangeKm: 1_200, cruiseKmh: 270, wind: world.wind))
    #expect(planning(nil).ringKm(in: .newGame(), world: world) == [])
    #expect(try planning().ringKm(in: gameWithARoute(), world: world) == [])
}

// The scripted flow: the plan's UI flow test, without the app.

/// A phone with the whole globe in view, centred on New York.
private struct Hand {
    let world: World
    let viewport = GlobeViewport(width: 390, height: 844, globeRadius: 187)
    var camera: GlobeCamera
    var line: RouteDrawing<AirportID>
    let candidates: [PickCandidate<AirportID>]

    init(world: World, selected: AirportID) throws {
        self.world = world
        let place = try #require(world.airport(selected)).place
        camera = GlobeCamera(centre: place)
        candidates = world.allAirports.map { PickCandidate(id: $0.id, place: $0.place, weight: 1) }
        let touch = try #require(camera.screenPoint(of: place, in: viewport))
        line = try #require(RouteDrawing(touch: touch, selected: selected, among: candidates, camera: camera,
                                         viewport: viewport))
    }

    mutating func move(to finger: ScreenPoint) {
        _ = line.move(to: finger, among: candidates, camera: camera, viewport: viewport)
    }

    func onScreen(_ id: AirportID) throws -> ScreenPoint? {
        camera.screenPoint(of: try #require(world.airport(id)).place, in: viewport)
    }
}

@Test func oneThumbDrawsNewYorkToSydneyAndSeesTheGap() throws {
    let sydney = AirportID("YSSY")
    var hand = try Hand(world: builtWorld(), selected: newYork)
    #expect(try hand.onScreen(sydney) == nil)

    // Down and to the left, near the rim, and held there.
    let held = ScreenPoint(x: 195 - 164, y: 422 + 90)
    hand.move(to: held)
    var frames = 0
    while try hand.onScreen(sydney) == nil, frames < 600 {
        EdgeTurn.turn(&hand.camera, finger: held, in: hand.viewport, seconds: 1.0 / 60)
        hand.move(to: held)
        frames += 1
    }
    let there = try #require(try hand.onScreen(sydney))
    hand.move(to: there)
    #expect(hand.line.snap == sydney)
    let plan = try #require(hand.line.lift())
    #expect(plan == RouteDrawing.Plan(from: newYork, to: sydney))

    var planning = planning()
    planning.finish(plan)
    let command = try #require(planning.command(to: plan.to, in: .newGame()))
    guard case let .route(route) = Engine.preview(command, on: .newGame(), world: hand.world) else {
        Issue.record("no preview")
        return
    }
    #expect(!route.works)
    #expect(try #require(route.worstGapKm) > 10_000)
}

@Test func theSameFlowToPhiladelphiaOpensTheRoute() throws {
    var hand = try Hand(world: builtWorld(), selected: newYork)
    hand.move(to: try #require(try hand.onScreen(philadelphia)))
    let plan = try #require(hand.line.lift())
    var planning = planning()
    planning.finish(plan)
    let command = try #require(planning.command(to: plan.to, in: .newGame()))
    guard case let .route(route) = Engine.preview(command, on: .newGame(), world: hand.world) else {
        Issue.record("no preview")
        return
    }
    #expect(route.works)
    let (state, _) = try Engine.apply(command, to: .newGame(), world: hand.world).get()
    #expect(state.routes.values.first?.stops == [newYork, philadelphia])
}

// A tap while a route card is up (S1.5b).

/// New York selected, with the card up for the route to Philadelphia.
private func cardUp() -> Planning {
    var planning = planning()
    planning.finish(.init(from: newYork, to: philadelphia))
    return planning
}

@Test func aTapOnAnotherAirportWithACardUpReaimsTheCard() {
    var planning = cardUp()
    planning.tap(london)
    // S1.6d: the tap goes on from the last good stop (Philadelphia) and is tried there; was: it replaced the
    // end, giving New York–London.
    #expect(planning.selected == newYork)
    #expect(planning.destination == london)
    #expect(planning.stops == [newYork, philadelphia, london])
}

@Test func aTapOnTheSelectedAirportWithACardUpKeepsTheCard() {
    var planning = cardUp()
    planning.tap(newYork)
    #expect(planning.selected == newYork)
    #expect(planning.destination == philadelphia)
}

@Test func aTapOnTheDestinationWithACardUpChangesNothing() {
    var planning = cardUp()
    planning.tap(philadelphia)
    // S1.6d: a tap on the last stop takes it out, and on a two-stop line that closes the card and leaves the
    // start selected; was: it changed nothing.
    #expect(planning.destination == nil)
    #expect(planning.selected == newYork)
}

@Test func reaimingKeepsTheChosenPlane() {
    let state = game(flying: ["dakota", "skymaster", "dakota"])
    var planning = planning()
    planning.changePlane(in: state)
    planning.finish(.init(from: newYork, to: philadelphia))
    planning.tap(london)
    // S1.6d: London goes on from Philadelphia; it is still the end, and the chosen plane stays.
    #expect(planning.destination == london)
    #expect(planning.plane(in: state) == two)
}

@Test func aTapAfterTheCardIsShutSelectsAgain() {
    var planning = cardUp()
    planning.dismissCard()
    planning.tap(london)
    #expect(planning.selected == london)
    #expect(planning.destination == nil)
}

// MARK: - Lines (S1.5c)

private let shannon = AirportID("EINN")
private let boston = AirportID("KBOS")

private func lineUp() -> Planning {
    var planning = planning()
    planning.finish(.init(from: newYork, to: shannon, via: [gander]))
    return planning
}

@Test func createRouteWithThreeStopsOpensOneRouteWithThreeStops() throws {
    let state = game(flying: ["dakota"])
    var planning = planning()
    planning.finish(.init(from: newYork, to: boston, via: [philadelphia]))
    let command = try #require(planning.routeCommand(in: state))
    #expect(command == .createRoute(stops: [newYork, philadelphia, boston], planes: [one]))
    let (after, _) = try Engine.apply(command, to: state, world: builtWorld()).get()
    #expect(after.routes.count == 1)
    #expect(after.routes.values.first?.stops == [newYork, philadelphia, boston])
}

@Test func aFourthStopIsRefusedAtMaxStopsThree() throws {
    let state = game(flying: ["skymaster"])
    let stops = [newYork, philadelphia, boston, gander]
    let command = Command.createRoute(stops: stops, planes: [one])
    guard case let .refused(error) = Engine.preview(command, on: state, world: try builtWorld(), maxStops: 3)
    else { Issue.record("a fourth stop at maxStops 3 was not refused"); return }
    #expect(error == .tooManyStops)
    #expect(throws: CommandError.tooManyStops) {
        try Engine.apply(command, to: state, world: builtWorld(), maxStops: 3).get()
    }
}

@Test func aReversedLongLineIsTheSameRoute() throws {
    var state = game(flying: ["dakota", "dakota"])
    let world = try builtWorld()
    state = try Engine.apply(.createRoute(stops: [newYork, philadelphia, boston], planes: [one]),
                             to: state, world: world).get().0
    let reversed = Command.createRoute(stops: [boston, philadelphia, newYork], planes: [two])
    guard case let .refused(error) = Engine.preview(reversed, on: state, world: world)
    else { Issue.record("the reversed line was not refused"); return }
    #expect(error == .routeExists)
}

@Test func aTapOnAStopOfALongLineChangesNothing() {
    var planning = lineUp()
    let before = planning
    planning.tap(gander)
    #expect(planning == before)
}

@Test func aTapOnAnotherAirportReaimsOnlyTheLastStopOfALongLine() {
    var planning = lineUp()
    planning.tap(london)
    #expect(planning.stops == [newYork, gander, london])
}

// MARK: - The stops of a line live only as long as its card (S1.5d phone check)

private func lineWithStops() -> Planning {
    var planning = planning()
    planning.finish(.init(from: newYork, to: shannon, via: [gander]))
    return planning
}

@Test func dismissingTheCardClearsTheLinesStops() {
    var planning = lineWithStops()
    planning.dismissCard()
    #expect(planning.via.isEmpty)
    #expect(planning.stops.isEmpty)
}

@Test func deselectingClearsTheLinesStops() {
    var planning = lineWithStops()
    // S1.6d: an empty tap no longer deselects with a line up; `select(nil)` is the deselect that remains. Was `tap(nil)`.
    planning.select(nil)
    #expect(planning.via.isEmpty)
}

@Test func selectingAnotherAirportAfterTheCardWasShutLeavesNoStopsLit() {
    var planning = lineWithStops()
    planning.dismissCard()
    planning.tap(london)
    #expect(planning.selected == london)
    #expect(planning.via.isEmpty)
}

@Test func reaimingTheCardKeepsTheLinesStops() {
    var planning = lineWithStops()
    planning.tap(london)
    #expect(planning.destination == london)
    #expect(planning.via == [gander])
}
