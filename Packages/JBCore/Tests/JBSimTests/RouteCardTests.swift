import JBGeo
import JBRules
import JBSim
import JBWorld
import Testing

// The route card's words (issue #46, step 7).

private let philadelphia = AirportID("KPHL")
private let bermuda = AirportID("TXKF")
private let one = PlaneID("plane-1")

private func card(_ to: AirportID, types: [String] = ["dakota"], in world: World? = nil,
                  state: GameState? = nil) throws -> RouteCard {
    let world = try world ?? builtWorld()
    return try #require(RouteCard(from: newYork, to: to, plane: one, in: state ?? game(flying: types),
                                  world: world))
}

// The three goldens. Distances, margins and times were worked with `tools/reference_wind.py` before
// this code was written. Never edit them to suit the code.

@Test func theCardForBermudaWithTheDakotaNamesTheBandAndTheMinutes() throws {
    let card = try card(bermuda)
    #expect(card.title == "New York → Bermuda")
    #expect(card.lines == ["1,243 km · +32% · 4 h 29 min", "1,243 km · +8% · 5 h 25 min"])
    // S1.6c: with the diversion fields (Systems Detail 4.3); was 76 min with curated airports only.
    // Said as the figure from an airport, as the plan card says it (Systems Detail 4.3, Words).
    #expect(card.consequence == "2 h 5 min from an airport")
    #expect(!card.canOpen)
}

@Test func theCardForBermudaWithTheSkymasterWorks() throws {
    let card = try card(bermuda, types: ["skymaster"])
    #expect(card.lines == ["1,243 km · +194% · 3 h 31 min", "1,243 km · +152% · 4 h 2 min"])
    #expect(card.consequence == "Works both ways")
    #expect(card.canOpen)
    #expect(card.spec.type == PlaneTypeID("skymaster"))
    #expect(card.engines == 4)
}

@Test func theCardForPhiladelphiaWithTheDakotaWorks() throws {
    let card = try card(philadelphia)
    #expect(card.title == "New York → Philadelphia")
    #expect(card.lines == ["154 km · +739% · 58 min", "154 km · +1013% · 48 min"])
    #expect(card.consequence == "Works both ways")
    #expect(card.canOpen)
}

/// London is 5,537 km from New York in `testWorld`, which has no wind: 4,037 km past the Dakota.
@Test func aLineThatFallsShortShowsTheGapInKilometresRoundedUp() throws {
    let card = try card(london, in: testWorld)
    let distance = GreatCircle.distanceKm(from: try #require(testWorld.airport(newYork)).place,
                                          to: try #require(testWorld.airport(london)).place)
    #expect(abs(distance - 5_536.7) < 0.1)
    #expect(card.lines == ["5,537 km · −4,037 km · 20 h 48 min", "5,537 km · −4,037 km · 20 h 48 min"])
    #expect(card.consequence == "Out of range from New York to London by 4,037 km")
    #expect(!card.canOpen)
}

@Test func aShortRunwayIsNamedOnItsLineAndAsTheConsequence() throws {
    let built = try builtWorld()
    let strip = Airport(id: AirportID("SHRT"), city: "Strip", name: "Strip", tags: [], latDeg: 41,
                        lonDeg: -74, elevationFt: 0, baseRunwayM: 600)
    let world = World(airports: built.allAirports + [strip], planes: built.planes)
    let card = try card(strip.id, in: world)
    #expect(card.lines.last?.contains("· runway too short ·") == true)
    #expect(card.consequence == "Runway too short at Strip")
    #expect(!card.canOpen)
}

@Test func aRouteYouAlreadyFlyCannotBeOpenedAndSaysSo() throws {
    var state = game(flying: ["dakota", "dakota"])
    state = try Engine.apply(.createRoute(stops: [philadelphia, newYork], planes: [PlaneID("plane-2")]),
                             to: state, world: builtWorld()).get().0
    let card = try card(philadelphia, state: state)
    #expect(card.title == "New York → Philadelphia")
    #expect(card.lines == [])
    #expect(card.consequence == "You already fly this route")
    #expect(!card.canOpen)
}

@Test(arguments: [(["dakota"], false), (["dakota", "skymaster"], true)])
func changePlaneIsOfferedOnlyWithAnotherIdlePlane(types: [String], offered: Bool) throws {
    #expect(try card(philadelphia, types: types).canChangePlane == offered)
}
