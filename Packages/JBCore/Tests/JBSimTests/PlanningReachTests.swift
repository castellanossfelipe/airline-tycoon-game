import Foundation
import JBGeo
import JBRules
import JBSim
import JBWorld
import Testing

// Two different "just beyond" sets (Systems Detail 4.5 item 4 and the 16.2 table). Browsing uses the map-wide
// set of `Engine.chartingResult`: from any reached city, the best spec. Planning is relative to the selected
// airport and the plane there: in reach is an outbound margin of 0 or more, just beyond is -25% to 0 or
// blocked only by the band. Gander's 17.52 km gap from New York with the stock Dakota is from
// `charting_golden.json` (tools/reference_charting.py). Never edit the numbers to suit the code.

private let bermuda = AirportID("TXKF")
private let montreal = AirportID("CYUL")
private let shannon = AirportID("EINN")
private let skymaster = PlaneSpec(type: PlaneTypeID("skymaster"))

// MARK: - The planning sets

@Test func planningJustBeyondIsMeasuredFromTheSelectedAirportAndPlane() throws {
    let world = try builtWorld()
    // The stock Dakota at New York: Montreal in reach, Gander 17.52 km short, Bermuda blocked only by the band.
    let dakota = Engine.planningReach(from: newYork, spec: .startingDakota, world: world)
    #expect(dakota.inReach.contains(montreal))
    guard case .km(let gapKm)? = dakota.justBeyond[gander] else {
        Issue.record("Gander is not just beyond by km: \(String(describing: dakota.justBeyond[gander]))")
        return
    }
    // S1.6d: the gap is the worse way's, 510.7 km (the way back from Gander); was 17.52 km, outbound only.
    #expect(abs(gapKm - 510.7) <= 0.5)
    #expect(dakota.justBeyond[bermuda] == .band)
    #expect(dakota.justBeyond[shannon] == nil && !dakota.inReach.contains(shannon))
    // The selected airport is neither.
    #expect(!dakota.inReach.contains(newYork) && dakota.justBeyond[newYork] == nil)
    // The Skymaster at the same airport: Gander is in reach, so no longer just beyond.
    let four = Engine.planningReach(from: newYork, spec: skymaster, world: world)
    #expect(four.inReach.contains(gander))
    #expect(four.justBeyond[gander] == nil)
    // The Dakota from Montreal: New York, 522 km away, is in reach from there.
    let fromMontreal = Engine.planningReach(from: montreal, spec: .startingDakota, world: world)
    #expect(fromMontreal.inReach.contains(newYork))
}

@Test func aChartedCityCanBeJustBeyondWhilePlanning() throws {
    let world = try builtWorld()
    // The airline has charted Gander (say through a Skymaster design), so the map-wide set never lists it...
    var state = GameState.newGame()
    state.charted.insert(gander)
    #expect(Engine.chartingResult(of: state, world: world).justBeyond[gander] == nil)
    // ...but planning with the Dakota from New York, Gander is still just beyond (S1.6d: 510.7 km short the way back).
    let planning = Engine.planningReach(from: newYork, spec: .startingDakota, world: world)
    guard case .km? = planning.justBeyond[gander] else {
        Issue.record("Gander should be just beyond while planning: \(String(describing: planning.justBeyond[gander]))")
        return
    }
}

// MARK: - The gap's words

private let gapWords: [(Gap, String)] = [
    (Gap.km(340), "+340 km"),
    (Gap.km(339.2), "+340 km"),
    (Gap.km(0.2), "+1 km"),
    (Gap.km(1_340), "+1,340 km"),
]

@Test(arguments: gapWords)
func gapIsWordedRoundedUpAndGrouped(gap: Gap, text: String) {
    #expect(GapText.text(gap) == text)
}

@Test func justBeyondShowsKmGapBeforeBand() throws {
    // Gander is out of range: kilometres (17.52 rounds up to 18). Bermuda is in range, blocked only by the band.
    let world = try builtWorld()
    let reach = Engine.planningReach(from: newYork, spec: .startingDakota, world: world)
    // S1.6d: "+511 km", the worse way's gap; was "+18 km", outbound only.
    #expect(reach.justBeyond[gander].flatMap(GapText.text) == "+511 km")
    // S1.6c: the band has no word (Systems Detail 4.3); was "band".
    #expect(reach.justBeyond[bermuda].flatMap(GapText.text) == nil)
    #expect(reach.justBeyond[bermuda] == .band)
}

// MARK: - Which just-beyond cities are named

private let gaps: [AirportID: Gap] = [
    AirportID("AAAA"): .km(500), AirportID("BBBB"): .band, AirportID("CCCC"): .km(120),
    AirportID("DDDD"): .km(340), AirportID("EEEE"): .km(120),
]

@Test func planningNamesTakeKmGapsOnlySmallestFirst() {
    // Smallest km gap first, ties by ID, at most three. A band-only city is never named while planning.
    let named = JustBeyondNames.choose(gaps, planning: true)
    // S1.6c: the band has no number and is not named; was ["BBBB", "CCCC", "EEEE"] with the band first.
    #expect(named.map(\.id.code) == ["CCCC", "EEEE", "DDDD"])
    #expect(named.map(\.text) == ["+120 km", "+120 km", "+340 km"])
}

@Test func aBandOnlyCityIsNotNamedWhilePlanningEvenWithRoomToSpare() {
    let few: [AirportID: Gap] = [AirportID("AAAA"): .band, AirportID("BBBB"): .km(50)]
    #expect(JustBeyondNames.choose(few, planning: true).map(\.id.code) == ["BBBB"])
    #expect(JustBeyondNames.choose([AirportID("AAAA"): .band], planning: true).isEmpty)
}

@Test func bandOnlyCitySortsAfterEveryKmGap() {
    let named = JustBeyondNames.choose(gaps.merging([AirportID("FFFF"): .band]) { a, _ in a }, planning: false)
    #expect(named.map(\.id.code) == ["CCCC", "EEEE", "DDDD", "AAAA", "BBBB", "FFFF"])
}

@Test func browsingJustBeyondNameHasNoNumber() {
    // The label layout's cap of twelve decides how many are named; the cap of three is for planning only.
    // S1.6c: band-only cities last, were first; browsing offers every just-beyond city, without a number.
    let named = JustBeyondNames.choose(gaps, planning: false)
    #expect(named.map(\.id.code) == ["CCCC", "EEEE", "DDDD", "AAAA", "BBBB"])
    #expect(named.allSatisfy { $0.text == nil })
}

// MARK: - Pick weights (16.3 item 1)

@Test func pickWeightWhileBrowsingIs1_5ForYourCitiesAndJustBeyondAndOtherwise1_0() throws {
    let state = try gameWithARoute()
    let beyond: Set<AirportID> = [gander]
    #expect(state.pickWeight(of: newYork, inReach: [], justBeyond: beyond) == 1.5)
    #expect(state.pickWeight(of: london, inReach: [], justBeyond: beyond) == 1.5)
    #expect(state.pickWeight(of: gander, inReach: [], justBeyond: beyond) == 1.5)
    #expect(state.pickWeight(of: montreal, inReach: [], justBeyond: beyond) == 1.0)
}

@Test func pickWeightWhilePlanningIs1_5ForYourCitiesInReachAndJustBeyondAndOtherwise1_0() throws {
    let state = try gameWithARoute()
    let reach: Set<AirportID> = [montreal]
    let beyond: Set<AirportID> = [gander]
    #expect(state.pickWeight(of: newYork, inReach: reach, justBeyond: beyond) == 1.5)
    #expect(state.pickWeight(of: montreal, inReach: reach, justBeyond: beyond) == 1.5)
    #expect(state.pickWeight(of: gander, inReach: reach, justBeyond: beyond) == 1.5)
    #expect(state.pickWeight(of: bermuda, inReach: reach, justBeyond: beyond) == 1.0)
}
