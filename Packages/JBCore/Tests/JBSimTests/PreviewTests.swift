import Foundation
import JBGeo
import JBRules
import JBSim
import JBWorld
import Testing

// `Engine.preview` and the refusals of `apply` (issue #46).

private let philadelphia = AirportID("KPHL")
private let bermuda = AirportID("TXKF")
private let west = AirportID("WEST")
private let east = AirportID("EAST")
private let one = PlaneID("plane-1")
private let two = PlaneID("plane-2")

/// Two airports on the equator 2,700 km apart, with the same wind everywhere; positive blows east.
private func equator(windEastKmh: Double = 0, westRunwayM: Double = 2_000) throws -> World {
    let legDeg = 2_700 / Earth.radiusKm * 180 / .pi
    func field(_ id: AirportID, _ lonDeg: Double, _ runwayM: Double) -> Airport {
        Airport(id: id, city: id.code, name: id.code, tags: [], latDeg: 0, lonDeg: lonDeg, elevationFt: 0,
                baseRunwayM: runwayM)
    }
    let wind = try #require(WindGrid(columns: 1, rows: 1, cells: [Wind(eastKmh: windEastKmh, northKmh: 0)]))
    return World(airports: [field(west, 0, westRunwayM), field(east, legDeg, 2_000)], planes: try builtPlanes(),
                 wind: wind)
}

private func open(_ stops: [AirportID], _ planes: [PlaneID]) -> Command {
    .createRoute(stops: stops, planes: planes)
}

private func preview(_ stops: [AirportID], _ planes: [PlaneID] = [one], in state: GameState = .newGame(),
                     world: World) throws -> RoutePreview {
    let answer = Engine.preview(open(stops, planes), on: state, world: world)
    guard case let .route(route) = answer else {
        Issue.record("no route preview: \(answer)")
        throw CancellationError()
    }
    return route
}

@Test func aFlyableRoutePreviewsAsWorkingWithOneResultPerLegPerDirection() throws {
    let route = try preview([newYork, philadelphia], world: builtWorld())
    #expect(route.works)
    #expect(route.reason == nil)
    #expect(route.plane == one)
    try #require(route.legs.count == 1)
    #expect(route.legs[0].out.from == newYork)
    #expect(route.legs[0].out.to == philadelphia)
    #expect(route.legs[0].back.from == philadelphia)
    #expect(route.legs[0].back.to == newYork)
}

/// The numbers are S1.4's, worked by hand before its code (Systems Detail 17).
@Test func bermudaWithTheDakotaIsInRangeButOutsideTheBand() throws {
    let route = try preview([newYork, bermuda], world: builtWorld())
    let leg = try #require(route.legs.first)
    #expect(abs(try #require(leg.out.margin) - 0.3281) < 0.001)
    #expect(abs(try #require(leg.back.margin) - 0.0850) < 0.001)
    #expect(abs(try #require(leg.back.spareKm) - (1_348.88 - 1_243.25)) < 0.1)
    #expect(abs(try #require(route.worstMargin) - 0.0850) < 0.001)
    #expect(route.worstGapKm == 0)
    try #require(leg.bandStretches.count == 1)
    // S1.6c: with the diversion fields (Systems Detail 4.3); was 75.38 with curated airports only.
    #expect(abs(route.worstBandMinutes - 64.325) < 0.1)
    #expect(!route.works)
    guard case let .band(minutes) = route.reason else {
        Issue.record("the reason is \(String(describing: route.reason))")
        return
    }
    #expect(minutes == route.worstBandMinutes)
}

@Test func bermudaWithTheSkymasterWorks() throws {
    let route = try preview([newYork, bermuda], in: game(flying: ["skymaster"]), world: builtWorld())
    #expect(route.works)
    #expect(route.legs.first?.bandStretches == [])
    #expect(route.worstBandMinutes == 0)
}

@Test func aLegOutOfReachNamesTheLegTheDirectionAndTheGap() throws {
    // A Dakota into a 30 km/h wind: 1,500 x 240 / 270 of range back, 1,500 x 300 / 270 out.
    let route = try preview([west, east], world: equator(windEastKmh: 30))
    guard case let .range(from, to, gapKm) = route.reason else {
        Issue.record("the reason is \(String(describing: route.reason))")
        return
    }
    #expect(from == east)
    #expect(to == west)
    #expect(abs(gapKm - (2_700 - 1_500 * 240.0 / 270)) < 1e-6)
    #expect(route.worstGapKm == gapKm)
    #expect(try #require(route.legs.first?.back.spareKm) < 0)
}

@Test func aShortRunwayAtTheDepartureIsTheReasonEvenWhenTheRangeAlsoFails() throws {
    let route = try preview([west, east], world: equator(westRunwayM: 600))
    #expect(route.reason == .runway(west))
    #expect(route.legs.first?.out.margin == nil)
    #expect(route.legs.first?.out.spareKm == nil)
}

@Test func whenRangeAndBandBothFailTheReasonIsRange() throws {
    let route = try preview([west, east], world: equator())
    #expect(route.worstBandMinutes > 0)
    guard case .range = route.reason else {
        Issue.record("the reason is \(String(describing: route.reason))")
        return
    }
}

/// Systems Detail 5.1. The plane shown is the one that fails, or else has the least spare.
@Test(arguments: [
    (["dakota", "skymaster"], false, PlaneID("plane-1")),
    (["skymaster", "dakota"], false, PlaneID("plane-2")),
    (["skymaster", "skymaster"], true, PlaneID("plane-1")),
    (["seven-seas", "skymaster"], true, PlaneID("plane-2")),
])
func aRouteWithTwoPlanesWorksOnlyIfBothDoAndShowsTheWeaker(types: [String], works: Bool, shown: PlaneID) throws {
    let route = try preview([west, east], [one, two], in: game(flying: types), world: equator())
    #expect(route.works == works)
    #expect(route.plane == shown)
}

/// Systems Detail 5.2.
@Test func blockTimeIsDistanceOverGroundSpeedPlusTaxiAndClimbEachWay() throws {
    let route = try preview([west, east], in: game(flying: ["skymaster"]), world: equator(windEastKmh: 30))
    let leg = try #require(route.legs.first)
    #expect(abs(try #require(leg.out.blockTime).value - (2_700.0 / 390 + 0.3)) < 1e-9)
    #expect(abs(try #require(leg.back.blockTime).value - (2_700.0 / 330 + 0.3)) < 1e-9)
}

@Test func aHeadwindNoPlaneCanBeatGivesNoBlockTime() throws {
    let route = try preview([west, east], world: equator(windEastKmh: 300))
    #expect(route.legs.first?.back.blockTime == nil)
}

@Test func applyRefusesARouteTheDakotaCannotFlyWithPreviewsReasonAndChangesNothing() throws {
    let state = GameState.newGame()
    let reason = try #require(try preview([newYork, london], world: testWorld).reason)
    var session = GameSession(state: state)
    #expect(throws: CommandError.cannotFly(reason)) {
        try session.apply(open([newYork, london], [one]), world: testWorld).get()
    }
    #expect(session.state == state)
    #expect(session.routesOpened == 0)
}

private let sevenStops = [newYork, philadelphia, bermuda, AirportID("KBOS"), AirportID("KDCA"),
                          AirportID("CYUL"), AirportID("CYYZ")]

/// What is asked, with a name for the failure message.
private let table: [(String, [AirportID], [PlaneID])] = [
    ("works", [newYork, philadelphia], [one]),
    ("out of range", [newYork, london], [one]),
    ("short runway", [AirportID("SHRT"), newYork], [one]),
    ("outside the band", [newYork, bermuda], [one]),
    ("unknown airport", [newYork, AirportID("ZZZZ")], [one]),
    ("repeated city", [newYork, newYork], [one]),
    ("one stop", [newYork], [one]),
    ("seven stops", sevenStops, [one]),
    ("plane in use", [newYork, philadelphia], [two]),
    ("unknown design", [newYork, philadelphia], [PlaneID("plane-3")]),
    ("unknown plane", [newYork, philadelphia], [PlaneID("plane-9")]),
]

/// The built world and one short strip; plane-2 is flying and plane-3 is of no known type.
private func tableCase() throws -> (GameState, World) {
    let built = try builtWorld()
    let strip = Airport(id: AirportID("SHRT"), city: "Strip", name: "Strip", tags: [], latDeg: 41, lonDeg: -74,
                        elevationFt: 0, baseRunwayM: 600)
    let world = World(airports: built.allAirports + [strip], planes: built.planes, wind: built.wind)
    var state = game(flying: ["dakota", "dakota", "concorde"])
    state = try Engine.apply(open([bermuda, AirportID("KBOS")], []), to: state, world: world).get().0
    let busy = RouteID("route-1")
    state.routes[busy]?.planes = [two]
    return (state, world)
}

@Test(arguments: table)
func previewSaysWorksExactlyWhenApplySucceeds(name: String, stops: [AirportID], planes: [PlaneID]) throws {
    let (state, world) = try tableCase()
    let command = open(stops, planes)
    let answer = Engine.preview(command, on: state, world: world)
    let applied = Engine.apply(command, to: state, world: world)
    let refusal: CommandError? = switch applied {
    case .success: nil
    case let .failure(error): error
    }
    switch answer {
    case let .route(route):
        #expect(refusal == route.reason.map { CommandError.cannotFly($0) }, "\(name)")
    case let .refused(error):
        #expect(refusal == error, "\(name)")
    case .notPreviewed, .design:
        Issue.record("\(name) was not previewed")
    }
    #expect((refusal == nil) == (name == "works"), "\(name)")
}

@Test(arguments: [[newYork, london], [london, newYork]], [[], [one]])
func theSameStopsInEitherOrderAreRefusedAsARouteThatExists(stops: [AirportID], planes: [PlaneID]) throws {
    let (state, _) = try Engine.apply(open([newYork, london], []), to: .newGame(), world: testWorld).get()
    #expect(Engine.preview(open(stops, planes), on: state, world: testWorld) == .refused(.routeExists))
    var session = GameSession(state: state)
    #expect(throws: CommandError.routeExists) { try session.apply(open(stops, planes), world: testWorld).get() }
    #expect(session.state == state)
}

@Test func aRouteWithNoPlanesStillOpensHoweverFar() throws {
    let route = try preview([newYork, london], [], world: testWorld)
    #expect(route.works)
    #expect(route.plane == nil)
    #expect(route.legs == [])
    let (state, _) = try Engine.apply(open([newYork, london], []), to: .newGame(), world: testWorld).get()
    #expect(state.routes.count == 1)
}

@Test(arguments: [
    Command.buyPlane(DesignID("design-1"), name: ""),
])
func everyOtherCommandIsNotPreviewed(command: Command) throws {
    #expect(Engine.preview(command, on: .newGame(), world: try planeWorld()) == .notPreviewed)
}

@Test func savingADesignPreviewsWhatItWouldChart() throws {
    let world = try builtWorld()
    let command = Command.saveDesign(design("Sky", "skymaster"))
    let state = GameState.newGame()
    let answer = Engine.preview(command, on: state, world: world)
    guard case let .design(preview) = answer else {
        Issue.record("not a design preview: \(answer)")
        return
    }
    let (applied, _) = try Engine.apply(command, to: state, world: world).get()
    #expect(Set(preview.wouldChart) == applied.charted.subtracting(state.charted))
    #expect(preview.wouldChart.contains(AirportID("CYQX")))
    // `alsoReached` counts too: Shannon shows from Gander while Gander is selected.
    let planning = Engine.preview(command, on: state, world: world, alsoReached: [AirportID("CYQX")])
    guard case let .design(withGander) = planning else {
        Issue.record("not a design preview: \(planning)")
        return
    }
    #expect(withGander.wouldChart.contains(AirportID("EINN")))
    #expect(!preview.wouldChart.contains(AirportID("EINN")))
}
