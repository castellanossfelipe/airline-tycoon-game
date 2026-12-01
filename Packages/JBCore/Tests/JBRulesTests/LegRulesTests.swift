import JBGeo
import JBRules
import JBWorld
import Testing

// Systems Detail 4.1 and 4.2.

/// Two fields on the equator, 10° apart: 1,111.949 km, due east from the first.
private let west = field("WEST", lon: 0)
private let east = field("EAST", lon: 10)
private let legKm = 6_371 * 10 * Double.pi / 180

private func leg(_ from: Airport, _ to: Airport, rangeKm: Double = 1_500, windEastKmh: Double = 0)
    throws -> LegResult {
    try LegRules.check(from: from, to: to, stats: stats(rangeKm: rangeKm),
                       wind: uniformWind(eastKmh: windEastKmh))
}

@Test func inStillAirTheMarginIsRangeOverDistanceLessOne() throws {
    let result = try leg(west, east)
    #expect(abs(result.distanceKm - legKm) < 1e-6)
    #expect(result.takeoff == .full)
    #expect(abs(try #require(result.margin) - (1_500 / legKm - 1)) < 1e-9)
    #expect(result.works)
}

@Test func aWindRaisesTheMarginOneWayAndLowersItTheOther() throws {
    let out = try leg(west, east, windEastKmh: 27)
    let back = try leg(east, west, windEastKmh: 27)
    // A tenth of the cruise speed.
    #expect(abs(out.effectiveRangeKm - 1_650) < 1e-6)
    #expect(abs(back.effectiveRangeKm - 1_350) < 1e-6)
    #expect(abs(try #require(out.margin) - (1_650 / legKm - 1)) < 1e-9)
    #expect(abs(try #require(back.margin) - (1_350 / legKm - 1)) < 1e-9)
}

@Test func theGapIsHowFarShortTheRangeFallsAndZeroInReach() throws {
    let short = try leg(west, east, rangeKm: 1_000)
    #expect(abs(try #require(short.gapKm) - (legKm - 1_000)) < 1e-6)
    #expect(!short.works)
    #expect(try leg(west, east).gapKm == 0)
}

@Test func aLighterTakeOffCanFailALegThatWouldOtherwiseWork() throws {
    var shortStrip = west
    shortStrip.baseRunwayM = 850
    #expect(try leg(west, east, rangeKm: 1_200).works)
    let lighter = try leg(shortStrip, east, rangeKm: 1_200)
    #expect(lighter.takeoff == .lighter(0.85))
    #expect(abs(lighter.effectiveRangeKm - 1_020) < 1e-9)
    #expect(!lighter.works)
}

@Test func anUnusableDepartureRunwayFailsTheLegAndNamesTheAirport() throws {
    var strip = west
    strip.baseRunwayM = 600
    let result = try leg(strip, east)
    #expect(result.takeoff == .unusable)
    #expect(result.unusableAt == AirportID("WEST"))
    #expect(result.margin == nil)
    #expect(result.gapKm == nil)
    #expect(!result.works)
    // Only take-off is checked, so flying in is fine.
    let back = try leg(east, strip)
    #expect(back.unusableAt == nil)
    #expect(back.works)
}

@Test func aHighFieldCanPassOneWayAndFailTheOther() throws {
    var high = east
    high.elevationFt = 5_000
    high.baseRunwayM = 1_000
    #expect(try leg(west, high, rangeKm: 1_200).works)
    #expect(try !leg(high, west, rangeKm: 1_200).works)
}

@Test func aHeadwindOfTheCruiseSpeedOrMoreLeavesNoRange() throws {
    let result = try leg(west, east, windEastKmh: -300)
    #expect(result.effectiveRangeKm == 0)
    #expect(result.margin == -1)
    #expect(abs(try #require(result.gapKm) - legKm) < 1e-6)
}
