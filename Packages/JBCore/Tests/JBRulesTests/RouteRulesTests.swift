import JBGeo
import JBRules
import JBWorld
import Testing

// Systems Detail 4.1 to 4.3, over a whole route.

/// On the equator: `a` to `b` is 1,111.949 km due east, `b` to `c` 333.585 km.
private let a = AirportID("AAAA"), b = AirportID("BBBB"), c = AirportID("CCCC")
private let world = World(airports: [field("AAAA", lon: 0), field("BBBB", lon: 10), field("CCCC", lon: 13)])
private let longKm = 6_371 * 10 * Double.pi / 180

private func route(_ stops: [AirportID], rangeKm: Double = 1_500, engines: Int = 4, windEastKmh: Double = 0,
                   in world: World = world) throws -> RouteResult {
    try RouteRules.check(stops: stops, stats: stats(rangeKm: rangeKm), engines: engines, world: world,
                         wind: uniformWind(eastKmh: windEastKmh))
}

@Test func aRouteWorksOnlyIfEveryLegWorksBothWays() throws {
    #expect(try route([a, b]).works)
    // 1,320 km of range out and 1,080 km back.
    let oneWay = try route([a, b], rangeKm: 1_200, windEastKmh: 27)
    let leg = try #require(oneWay.legs.first)
    #expect(leg.out.works)
    #expect(!leg.back.works)
    #expect(!oneWay.works)
}

@Test func aTwinOutOfTheBandDoesNotWorkHoweverGoodTheMargin() throws {
    let result = try route([a, b], engines: 2)
    let leg = try #require(result.legs.first)
    #expect(leg.out.works && leg.back.works)
    #expect(leg.band.stretches.count == 1)
    #expect(!result.works)
}

@Test func everyAirportOfTheWorldIsADiversionField() throws {
    let withIsland = World(airports: [field("AAAA", lon: 0), field("BBBB", lon: 10), field("MIDL", lon: 5)])
    let result = try route([a, b], engines: 2, in: withIsland)
    // 270 km round each of three fields 556 km apart still leaves two gaps.
    #expect(result.legs.first?.band.stretches.count == 2)
}

@Test func threeStopsGiveTwoLegsEachWithAResultBothWays() throws {
    let result = try route([a, b, c])
    #expect(result.legs.map(\.out.from) == [a, b])
    #expect(result.legs.map(\.out.to) == [b, c])
    #expect(result.legs.map(\.back.from) == [b, c])
    #expect(result.legs.map(\.back.to) == [a, b])
}

@Test func theWorstMarginIsTheLowestOfAllAndTheWorstGapIsItsOwn() throws {
    let result = try route([c, b, a], rangeKm: 1_000, windEastKmh: 27)
    // The long leg into the wind: 900 km of range.
    #expect(abs(try #require(result.worstMargin) - (900 / longKm - 1)) < 1e-9)
    #expect(abs(try #require(result.worstGapKm) - (longKm - 900)) < 1e-6)
}

@Test func aDirectionThatCannotTakeOffFailsTheRouteAndHasNoMargin() throws {
    let strip = World(airports: [field("AAAA", lon: 0, runwayM: 600), field("BBBB", lon: 10)])
    let result = try route([a, b], in: strip)
    #expect(!result.works)
    #expect(result.legs.first?.out.unusableAt == a)
    // The margin left is the way in.
    #expect(abs(try #require(result.worstMargin) - (1_500 / longKm - 1)) < 1e-9)
}

@Test(arguments: [
    [], [a], [a, a], [a, b, a], [a, AirportID("ZZZZ")],
])
func tooFewStopsARepeatedAirportOrAnUnknownOneGivesAPlainNo(stops: [AirportID]) throws {
    let result = try route(stops)
    #expect(!result.works)
    #expect(result.legs.isEmpty)
    #expect(result.worstMargin == nil)
    #expect(result.worstGapKm == nil)
}
