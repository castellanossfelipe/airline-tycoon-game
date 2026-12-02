import JBGeo
import JBRules
import JBWorld
import Testing

// Systems Detail 4.3 and 2.1. Made-up fields on the equator, where a degree of longitude is 111.195 km.

private let kmPerDeg = 6_371 * Double.pi / 180
private let west = field("WEST", lon: 0)
/// 1,111.949 km from `west`: 45 samples, 24.71 km apart.
private let east = field("EAST", lon: 10)
private let step = 6_371 * 10 * Double.pi / 180 / 45

private func band(_ from: Airport = west, _ to: Airport = east, cruiseKmh: Double = 270, engines: Int = 2,
                  fields: [Airport] = [west, east]) -> BandResult {
    BandRules.check(from: from, to: to, cruiseKmh: cruiseKmh, engines: engines, diversionFields: fields)
}

@Test func aFourEnginePlaneHasNoStretchesHoweverFarFromLand() {
    let result = band(west, field("FAR", lon: 90), engines: 4, fields: [])
    #expect(result.stretches.isEmpty)
    #expect(result.worstMinutes == 0)
}

@Test func aTwinWithinTheBandAtEverySampleHasNoStretches() {
    // Half the leg is 556 km.
    let result = band(cruiseKmh: 600)
    #expect(result.stretches.isEmpty)
    #expect(result.worstMinutes == 0)
}

@Test func aSampleExactlyTheBandAwayIsCoveredAndAHairOverIsNot() throws {
    let samples = GreatCircle.samples(from: west.place, to: east.place)
    // The leg's two airports are the only fields.
    let farthest = try #require(samples.map {
        min(GreatCircle.distanceKm(from: $0, to: west.place), GreatCircle.distanceKm(from: $0, to: east.place))
    }.max())
    #expect(band(cruiseKmh: farthest, fields: []).stretches.isEmpty)
    #expect(band(cruiseKmh: farthest.nextDown, fields: []).stretches.count == 1)
}

@Test func theLegsOwnTwoAirportsCountAsFields() throws {
    // 270 km from each end covers samples 0 to 10 and 34 to 44.
    let result = band(fields: [])
    let stretch = try #require(result.stretches.first)
    #expect(result.stretches.count == 1)
    #expect(abs(stretch.fromKm - 11.5 * step) < 1e-6)
    #expect(abs(stretch.toKm - 33.5 * step) < 1e-6)
}

@Test func twoGapsGiveTwoStretches() throws {
    let middle = field("MIDL", lon: 5)
    let result = band(cruiseKmh: 200, fields: [west, middle, east])
    try #require(result.stretches.count == 2)
    // 200 km covers samples 0 to 7, 14 to 30 and 37 to 44.
    #expect(abs(result.stretches[0].fromKm - 8.5 * step) < 1e-6)
    #expect(abs(result.stretches[0].toKm - 13.5 * step) < 1e-6)
    #expect(abs(result.stretches[1].fromKm - 31.5 * step) < 1e-6)
    #expect(abs(result.stretches[1].toKm - 36.5 * step) < 1e-6)
}

@Test func aFieldInTheMiddleOfAGapClosesIt() {
    #expect(band(cruiseKmh: 300).stretches.count == 1)
    #expect(band(cruiseKmh: 300, fields: [west, field("MIDL", lon: 5), east]).stretches.isEmpty)
}

@Test func theWorstGapInMinutesIsTheFarthestSamplesDistancePastTheBand() {
    // The middle sample, 22, is the farthest: 5° from either end.
    #expect(abs(band().worstMinutes - (5 * kmPerDeg - 270) / 270 * 60) < 1e-6)
}

@Test func theMinutesGrowWithTheDistanceToTheNearestField() {
    let near = band(fields: [west, east, field("OFF1", lat: 3, lon: 5)])
    let far = band(fields: [west, east, field("OFF2", lat: 4, lon: 5)])
    #expect(near.worstMinutes > 0)
    #expect(far.worstMinutes > near.worstMinutes)
}

@Test func aLegAndItsReverseHaveTheSameBandCountedFromTheOtherEnd() throws {
    // Off the leg and off centre, so the gap is not symmetric.
    let fields = [west, east, field("SIDE", lat: 1, lon: 3)]
    let out = band(cruiseKmh: 200, fields: fields)
    let back = band(east, west, cruiseKmh: 200, fields: fields)
    let length = GreatCircle.distanceKm(from: west.place, to: east.place)
    #expect(!out.stretches.isEmpty)
    try #require(back.stretches.count == out.stretches.count)
    for (one, other) in zip(out.stretches, back.stretches.reversed()) {
        #expect(abs(one.fromKm - (length - other.toKm)) < 1e-6)
        #expect(abs(one.toKm - (length - other.fromKm)) < 1e-6)
    }
    #expect(abs(out.worstMinutes - back.worstMinutes) < 1e-6)
}
