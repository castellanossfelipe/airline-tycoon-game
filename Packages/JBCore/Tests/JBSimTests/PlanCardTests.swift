import JBGeo
import JBRules
import JBSim
import JBWorld
import Testing

// The card that says who, what, why and what next (the designer's phone test, 30 Nov 2026).

private let philadelphia = AirportID("KPHL")
private let bermuda = AirportID("TXKF")
private let strip = AirportID("SHRT")
private let one = PlaneID("plane-1")

private func plan(_ to: AirportID, types: [String] = ["dakota"], in world: World? = nil,
                  state: GameState? = nil) throws -> PlanCard {
    let world = try world ?? builtWorld()
    return try #require(PlanCard(from: newYork, to: to, plane: one, in: state ?? game(flying: types),
                                 world: world))
}

/// The built world with a 600 m strip near New York.
private func stripWorld() throws -> World {
    let built = try builtWorld()
    let field = Airport(id: strip, city: "Strip", name: "Strip", tags: [], latDeg: 41, lonDeg: -74,
                        elevationFt: 0, baseRunwayM: 600)
    return World(airports: built.allAirports + [field], planes: built.planes, wind: built.wind)
}

/// A new game in which the New York–Philadelphia route is flown already, by a second plane.
private func alreadyFlying() throws -> GameState {
    let state = game(flying: ["dakota", "dakota"])
    return try Engine.apply(.createRoute(stops: [newYork, philadelphia], planes: [PlaneID("plane-2")]),
                            to: state, world: builtWorld()).get().0
}

// S1.6c: with the diversion fields (Systems Detail 4.3); was 2 h 16 min with curated airports only.
private let bandReason = "2 h 5 min from an airport at its farthest."
// Systems Detail 4.3 (15 Dec 2026): the rule and the fix, once, in the player's own plane's words.
private let bandFix = "Two-engine planes like your Dakota must stay within 1 h of an airport. "
    + "A four-engine plane can fly this."

// The goldens. Never edit them to suit the code.

@Test func planCardGoldenBermudaDakota() throws {
    let card = try plan(bermuda)
    #expect(card.title == "New York → Bermuda")
    #expect(card.subtitle == "1,243 km · your Dakota")
    #expect(card.verdict == .fails)
    #expect(card.headline == "Your Dakota can't fly this.")
    #expect(card.failure == .band)
    #expect(card.reason == bandReason)
    #expect(card.rows == [
        PlanCard.Row(columnTitle: "To Bermuda", spare: "408 km", time: "4 h 29 min"),
        PlanCard.Row(columnTitle: "To New York", spare: "106 km", time: "5 h 25 min"),
    ])
    #expect(card.fix == bandFix)
    #expect(card.primary == .openWorkshop)
    #expect(!card.canChangePlane)
    #expect(card.spec == .startingDakota)
    #expect(card.engines == 2)
}

@Test func planCardGoldenPhiladelphiaDakota() throws {
    let card = try plan(philadelphia)
    #expect(card.title == "New York → Philadelphia")
    #expect(card.subtitle == "154 km · your Dakota")
    #expect(card.verdict == .works)
    #expect(card.headline == "Your Dakota can fly this.")
    #expect(card.failure == nil)
    #expect(card.reason == nil)
    #expect(card.rows == [
        PlanCard.Row(columnTitle: "To Philadelphia", spare: "1,135 km", time: "58 min"),
        PlanCard.Row(columnTitle: "To New York", spare: "1,557 km", time: "48 min"),
    ])
    #expect(card.fix == nil)
    #expect(card.primary == .openRoute)
}

@Test func planCardGoldenRangeFailure() throws {
    let card = try plan(london, in: testWorld)
    #expect(card.title == "New York → London")
    #expect(card.subtitle == "5,537 km · your Dakota")
    #expect(card.headline == "Your Dakota can't fly this.")
    #expect(card.failure == .range)
    #expect(card.reason == "It runs out of range 4,037 km short.")
    #expect(card.rows == [
        PlanCard.Row(columnTitle: "To London", spare: "−4,037 km", time: "20 h 48 min"),
        PlanCard.Row(columnTitle: "To New York", spare: "−4,037 km", time: "20 h 48 min"),
    ])
    #expect(card.fix == nil)
    #expect(card.primary == .openWorkshop)
}

@Test func planCardGoldenRunway() throws {
    let card = try plan(strip, in: stripWorld())
    #expect(card.headline == "Your Dakota can't fly this.")
    #expect(card.failure == .runway)
    #expect(card.reason == "The runway at Strip is too short for your Dakota.")
    // Nothing can leave the strip, so that direction has no range left to speak of.
    #expect(card.rows.map(\.columnTitle) == ["To Strip", "To New York"])
    #expect(card.rows.last?.spare == "—")
    #expect(card.fix == nil)
    #expect(card.primary == .openWorkshop)
}

@Test func planCardAlreadyFlying() throws {
    let card = try plan(philadelphia, state: alreadyFlying())
    #expect(card.title == "New York → Philadelphia")
    #expect(card.subtitle == "154 km · your Dakota")
    #expect(card.verdict == .fails)
    #expect(card.headline == "You already fly this route.")
    #expect(card.failure == .alreadyFlying)
    #expect(card.reason == nil)
    #expect(card.rows == [])
    #expect(card.fix == nil)
    #expect(card.primary == .none)
}

@Test func planCardBandFixWordsWhenNoFourEngineTypeIsAvailable() throws {
    let built = try builtWorld()
    var planes = built.planes
    for index in planes.types.indices where planes.types[index].engines > 2 {
        planes.types[index].available = false
    }
    let world = World(airports: built.allAirports, planes: planes, wind: built.wind)
    #expect(try plan(bermuda, in: world).fix
        == bandFix + " None you can build yet.")
}

/// Systems Detail 4.3: the hour a twin may be from a field, and what the leg goes beyond it.
@Test func planCardTimeFromLandIsSixtyPlusBandMinutes() throws {
    #expect(PlanCard.bandLimitMinutes == 60)
    let world = try builtWorld()
    guard case let .route(route) = Engine.preview(.createRoute(stops: [newYork, bermuda], planes: [one]),
                                                  on: .newGame(), world: world) else {
        Issue.record("no preview")
        return
    }
    // S1.6c: with the diversion fields (Systems Detail 4.3); was 2 h 16 min with curated airports only.
    #expect(Int((60 + route.worstBandMinutes).rounded(.up)) == 2 * 60 + 5)
    // S1.6c: with the diversion fields (Systems Detail 4.3); was 2 h 16 min with curated airports only.
    #expect(try plan(bermuda).chip == "Bermuda · 2 h 5 min from an airport")
}

@Test(arguments: [
    (AirportID("TXKF"), "dakota"), (AirportID("TXKF"), "skymaster"), (AirportID("KPHL"), "dakota"),
])
func planCardNeverDisagreesWithRouteCard(to: AirportID, type: String) throws {
    let world = try builtWorld()
    let state = game(flying: [type])
    let old = try #require(RouteCard(from: newYork, to: to, plane: one, in: state, world: world))
    let new = try plan(to, state: state)
    #expect(old.canOpen == (new.primary == .openRoute))
    #expect(old.canOpen == (new.failure == nil))
    #expect(old.consequence.hasSuffix("from an airport") == (new.failure == .band))
}

@Test func planCardChipTexts() throws {
    #expect(try plan(philadelphia).chip == "Philadelphia · In reach · 1,135 km spare")
    // S1.6c: with the diversion fields (Systems Detail 4.3); was 2 h 16 min with curated airports only.
    #expect(try plan(bermuda).chip == "Bermuda · 2 h 5 min from an airport")
    #expect(try plan(london, in: testWorld).chip == "London · 4,037 km out of range")
    #expect(try plan(strip, in: stripWorld()).chip == "Strip · Runway too short")
    #expect(try plan(philadelphia, state: alreadyFlying()).chip == "Philadelphia · Already flying")
}

@Test func negativeSpareUsesTrueMinusSign() throws {
    let spare = try #require(plan(london, in: testWorld).rows.first?.spare)
    #expect(spare.first == "\u{2212}")
    #expect(!spare.contains("-"))
}

// MARK: - Lines (S1.5c): the card for three stops or more

private let shannon = AirportID("EINN")
private let boston = AirportID("KBOS")

private func line(_ stops: [AirportID], types: [String] = ["skymaster"], maxStops: Int = 6) throws -> PlanCard {
    try #require(PlanCard(stops: stops, plane: one, in: game(flying: types), world: builtWorld(),
                          maxStops: maxStops))
}

@Test func aThreeStopCardNamesEveryCityInOrder() throws {
    #expect(try line([newYork, gander, shannon]).title == "New York → Gander → Shannon")
}

/// One pair of rows for each leg, in route order, each naming both its ends. Fixture distances:
/// 1,764.116 and 3,178.912 km (4,943 together); the last row is the 188.2 km gap, rounded up.
@Test func aThreeStopCardGivesBothDirectionsOfEveryLeg() throws {
    let card = try line([newYork, gander, shannon])
    #expect(card.subtitle == "4,943 km · your Skymaster")
    #expect(card.rows.map(\.columnTitle) == [
        "New York → Gander", "Gander → New York", "Gander → Shannon", "Shannon → Gander",
    ])
    #expect(card.rows.dropLast().allSatisfy { !$0.spare.contains("\u{2212}") })
    #expect(card.rows.last?.spare == "\u{2212}189 km")
}

@Test func aLegThePlaneCannotFlyBreaksOnlyThatLegAndTheCardNamesIt() throws {
    let card = try line([newYork, gander, shannon])
    #expect(card.verdict == .fails)
    #expect(card.failure == .range)
    #expect(card.reason == "Shannon → Gander runs out of range 189 km short.")
    #expect(card.primary == .openWorkshop)
    #expect(card.chip == "Shannon · 189 km out of range")
}

/// The Dakota falls short on several directions; only the worst is named: Shannon back to Gander,
/// 3,178.9 km against 1,500 x (270 - 43.3374) / 270 = 1,259.2 km.
@Test func theConsequenceNamesTheWorstFailureOnly() throws {
    let card = try line([newYork, gander, shannon], types: ["dakota"])
    #expect(card.reason == "Shannon → Gander runs out of range 1,920 km short.")
}

@Test func aThreeStopChipUsesTheSmallestSpareAcrossAllLegs() throws {
    let card = try line([newYork, philadelphia, boston], types: ["dakota"])
    #expect(card.verdict == .works)
    func km(_ text: String) -> Int? { Int(text.filter(\.isNumber)) }
    let smallest = try #require(card.rows.min { (km($0.spare) ?? 0) < (km($1.spare) ?? 0) })
    #expect(card.chip == "Boston · In reach · \(smallest.spare) spare")
}

@Test func aFourthStopIsRefusedAtMaxStopsThreeAndTheCardSaysSo() throws {
    let world = try builtWorld()
    #expect(PlanCard(stops: [newYork, philadelphia, boston, gander], plane: one, in: game(flying: ["skymaster"]),
                     world: world, maxStops: 3) == nil)
    #expect(PlanCard.limitChip(maxStops: 3) == "A line holds 3 stops")
}

@Test func aTwoStopRouteStillMakesTheSameCardAsBefore() throws {
    let before = try plan(bermuda, types: ["skymaster"])
    #expect(try line([newYork, bermuda]) == before)
}

// MARK: - The chip while a handle is dragged (S1.5d phone check)

private func fingerChip(_ stops: [AirportID], at index: Int, types: [String] = ["dakota"]) throws -> String? {
    PlanCard.fingerChip(stops: stops, at: index, plane: one, in: game(flying: types), world: try builtWorld())
}

/// New York to Shannon with the leg over Gander: the chip names Gander and the worse of New York–Gander
/// and Gander–Shannon. For the Dakota that is Shannon back to Gander, 1,920 km short (the fixture gap
/// of `theConsequenceNamesTheWorstFailureOnly`).
@Test func theChipNamesTheCityUnderTheFingerDuringALegDrag() throws {
    #expect(try fingerChip([newYork, gander, shannon], at: 1) == "Gander · 1,920 km out of range")
    #expect(try fingerChip([newYork, gander, shannon], at: 1, types: ["skymaster"])
        == "Gander · 189 km out of range")
}

/// Only the legs that touch the city count: at the tip it is the last leg alone, at the start the first.
@Test func theChipCountsOnlyTheLegsThatTouchTheCity() throws {
    let skymaster = ["skymaster"]
    #expect(try fingerChip([newYork, gander, shannon], at: 2, types: skymaster) == "Shannon · 189 km out of range")
    let firstLeg = try line([newYork, gander])
    let spare = try #require(firstLeg.chip.components(separatedBy: " · ").last)
    #expect(try fingerChip([newYork, gander, shannon], at: 0, types: skymaster) == "New York · In reach · \(spare)")
}

@Test func theChipOfAnEndBarDragNamesTheNewTip() throws {
    // Dakota, New York → Philadelphia → Boston: the card's own chip for the tip.
    let card = try line([newYork, philadelphia, boston], types: ["dakota"])
    #expect(try fingerChip([newYork, philadelphia, boston], at: 2) != nil)
    #expect(try fingerChip([newYork, philadelphia, boston], at: 2)?.hasPrefix("Boston · In reach") == true)
    #expect(card.verdict == .works)
}

@Test func noChipForAnIndexOffTheLine() throws {
    #expect(try fingerChip([newYork, gander], at: 5) == nil)
}

// The chip is worded from the legs that touch the city alone, never from the route's first failure.

private func fingerChipInStripWorld(_ stops: [AirportID], at index: Int) throws -> String? {
    PlanCard.fingerChip(stops: stops, at: index, plane: one, in: game(flying: ["dakota"]), world: try stripWorld())
}

/// The strip's runway is too short, which is the route's first failure; Gander–Shannon, the leg that
/// touches Shannon, is out of range for the Dakota (1,920 km, as in `theConsequenceNamesTheWorstFailureOnly`).
@Test func theChipIgnoresAFailureOnALegThatDoesNotTouchTheCity() throws {
    let stops = [strip, newYork, gander, shannon]
    #expect(try fingerChipInStripWorld(stops, at: 3) == "Shannon · 1,920 km out of range")
}

@Test func theChipNamesARunwayFailureAtTheCityOrItsNeighbours() throws {
    #expect(try fingerChipInStripWorld([strip, newYork], at: 1) == "New York · Runway too short")
    #expect(try fingerChipInStripWorld([strip, newYork], at: 0) == "Strip · Runway too short")
}

/// A leg's own band minutes: the Bermuda leg is 2 h 5 min from land, as its card says.
@Test func theChipNamesTheBandOfALegThatTouchesTheCity() throws {
    // S1.6c: with the diversion fields (Systems Detail 4.3); was 2 h 16 min with curated airports only.
    #expect(try fingerChip([newYork, bermuda], at: 1) == "Bermuda · 2 h 5 min from an airport")
}

/// A band failure on the far leg does not colour a city whose legs are fine.
@Test func theChipIgnoresABandFailureOnALegThatDoesNotTouchTheCity() throws {
    let found = try fingerChip([newYork, philadelphia, bermuda], at: 0, types: ["skymaster"])
    let chip = try #require(found)
    #expect(chip.hasPrefix("New York · In reach"))
}

/// New York touches a leg that leaves the strip (runway too short) and one that is out of range; the gap is
/// worded first. Its size is the card's own for New York–Gander.
@Test func theChipWordsTheRangeGapBeforeARunwayFailure() throws {
    let card = try fingerChipCard([newYork, gander])
    let gap = try #require(card.chip.components(separatedBy: " · ").last)
    #expect(try fingerChipInStripWorld([strip, newYork, gander], at: 1) == "New York · \(gap)")
}

private func fingerChipCard(_ stops: [AirportID]) throws -> PlanCard {
    try line(stops, types: ["dakota"])
}

/// The legs that touch New York are Philadelphia–New York (no band problem) and New York–Bermuda (2 h 5 min):
/// the band named is the worse of them.
@Test func theChipNamesTheWorstBandOfTheLegsThatTouchTheCity() throws {
    // S1.6c: with the diversion fields (Systems Detail 4.3); was 2 h 16 min with curated airports only.
    #expect(try fingerChip([philadelphia, newYork, bermuda], at: 1) == "New York · 2 h 5 min from an airport")
}


@Test func cardSaysTheRuleOnce() throws {
    let card = try plan(bermuda)
    let fix = try #require(card.fix)
    let reason = try #require(card.reason)
    #expect(fix.contains("must stay within 1 h of an airport"))
    #expect(!reason.contains("A four-engine plane"))
    #expect(!reason.contains("1 h of an airport"))
    let everything = [card.headline, reason, fix, card.chip].joined(separator: " ")
    #expect(everything.components(separatedBy: "four-engine plane").count - 1 == 1)
}

@Test func bandFigureAgreesAcrossCardChipAndCaption() throws {
    let card = try plan(bermuda)
    #expect(card.reason?.hasPrefix("2 h 5 min from an airport") == true)
    #expect(card.chip.hasSuffix("2 h 5 min from an airport"))
}

/// The words the player can see, for the cases the band touches. S1.6c: no "band", no "from land",
/// no "twin" (players don't know the word), no "60-minute".
@Test func noPlayerFacingStringFromJBSimSaysBandOrFromLandOrTwin() throws {
    let world = try builtWorld()
    var strings: [String] = []
    for type in ["dakota", "skymaster"] {
        for to in [bermuda, AirportID("CYQX"), AirportID("EINN"), philadelphia] {
            let card = try plan(to, types: [type])
            strings += [card.headline, card.chip, card.reason ?? "", card.fix ?? "", card.subtitle]
            if let route = RouteCard(from: newYork, to: to, plane: one, in: game(flying: [type]), world: world) {
                strings += [route.consequence]
            }
        }
    }
    strings += [try #require(PlanCard.fingerChip(stops: [newYork, bermuda], at: 1, plane: one,
                                                 in: game(flying: ["dakota"]), world: world))]
    strings += [GapText.text(.km(340)) ?? ""]
    for text in strings {
        for word in ["band", "from land", "twin", "60-minute", "Too far from land"] {
            #expect(!text.lowercased().contains(word.lowercased()), "\"\(text)\" says \(word)")
        }
    }
}

@Test func gapTextNeverReturnsAWordForTheBand() {
    #expect(GapText.text(.band) == nil)
    #expect(GapText.text(.km(340)) == "+340 km")
    #expect(GapText.text(.km(339.2)) == "+340 km")
    #expect(GapText.text(.km(0.0001)) == "+1 km")
}
