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
    #expect(card.consequence == "Outside the 60-minute band by 76 min")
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

// MARK: - Lines (S1.5c)

private let shannon = AirportID("EINN")

/// New York, Gander, Shannon, drawn as one line.
private func lineCard(types: [String] = ["skymaster"], stops: [AirportID]? = nil, maxStops: Int = 6,
                      state: GameState? = nil) throws -> RouteCard {
    try #require(RouteCard(stops: stops ?? [newYork, gander, shannon], plane: one,
                           in: state ?? game(flying: types), world: builtWorld(), maxStops: maxStops))
}

@Test func aThreeStopCardNamesEveryCityInOrder() throws {
    #expect(try lineCard().title == "New York → Gander → Shannon")
}

/// Distances are the fixture's: 1,764.116 km and 3,178.912 km.
@Test func aThreeStopCardGivesBothDirectionsOfEveryLeg() throws {
    let lines = try lineCard().lines
    #expect(lines.count == 4)
    #expect(lines[0].hasPrefix("1,764 km · +"))
    #expect(lines[1].hasPrefix("1,764 km · +"))
    #expect(lines[2].hasPrefix("3,179 km · +"))
    // Shannon back to Gander, into the westerlies: 3,400 km × (360 − 43.3374) / 360 = 2,990.7 km
    // of reach, 188.2 km short, rounded up.
    #expect(lines[3].hasPrefix("3,179 km · −189 km · "))
}

@Test func aLegThePlaneCannotFlyBreaksOnlyThatLegAndTheCardNamesIt() throws {
    let card = try lineCard()
    #expect(!card.lines[0].contains("−") && !card.lines[1].contains("−") && !card.lines[2].contains("−"))
    #expect(card.consequence == "Out of range from Shannon to Gander by 189 km")
    #expect(!card.canOpen)
}

/// The Dakota reaches 1,500 km, +44.3854 km/h of wind in 270 km/h of cruise: 1,746.6 km out of New
/// York, 17.5 km short of Gander, and further short on every later direction. The card names that
/// first one, rounded up, though Shannon back to Gander is the worst by far.
@Test func theConsequenceNamesTheFirstFailureOnly() throws {
    let card = try lineCard(types: ["dakota"])
    #expect(card.consequence == "Out of range from New York to Gander by 18 km")
    #expect(!card.canOpen)
}

@Test func aFourthStopIsRefusedAtMaxStopsThreeAndTheCardSaysSo() throws {
    let card = try lineCard(stops: [newYork, gander, shannon, london], maxStops: 3)
    #expect(card.consequence == "A line holds 3 stops")
    #expect(card.lines.isEmpty)
    #expect(!card.canOpen)
}

@Test func aTwoStopRouteStillMakesTheSameCardAsBefore() throws {
    let before = try card(bermuda, types: ["skymaster"])
    let line = try lineCard(types: ["skymaster"], stops: [newYork, bermuda])
    #expect(line == before)
}
