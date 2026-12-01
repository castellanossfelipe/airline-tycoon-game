import Foundation
import Testing
import JBGeo
import JBWorld

// The built wind and airports against Systems Detail 2.4 and 4.4.

/// `wind_legs.json`, written by `tools/reference_wind.py` and never by this code.
private struct GoldenWinds: Decodable {
    struct Leg: Decodable, Sendable, CustomTestStringConvertible {
        let name: String
        let from: LatLon
        let to: LatLon
        let tailwindOutKmh: Double
        let tailwindBackKmh: Double

        var testDescription: String { name }
    }

    struct Ring: Decodable, Sendable, CustomTestStringConvertible {
        let name: String
        let centre: LatLon
        let rangeKm: Double
        let cruiseKmh: Double
        let bearingDeg: Int
        let distanceKm: Double

        var testDescription: String { "\(name) \(bearingDeg)" }
    }

    let legs: [Leg]
    let rings: [Ring]

    static let all: GoldenWinds = {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()  // JBWorldTests
            .deletingLastPathComponent()  // Tests
            .appendingPathComponent("Fixtures/wind_legs.json")
        // A file that cannot be read leaves nothing, which `theWindFixtureHasItsLegsAndRings` catches.
        return (try? JSONDecoder().decode(GoldenWinds.self, from: Data(contentsOf: url)))
            ?? GoldenWinds(legs: [], rings: [])
    }()
}

private func builtWind() throws -> WindGrid {
    try WindFile.decode(builtWorldFile("wind.bin"))
}

private func builtAirports() throws -> [Airport] {
    try AirportsFile.decode(builtWorldFile("airports.json"))
}

private func airport(_ code: String) throws -> LatLon {
    try #require(builtAirports().first { $0.id.code == code }).place
}

@Test func theBuiltWindReadsWesterlyAtGander() throws {
    #expect(try builtWind().wind(at: airport("CYQX")).eastKmh > 0)
}

@Test func theWindFixtureHasItsLegsAndRings() {
    #expect(GoldenWinds.all.legs.count == 12)
    #expect(GoldenWinds.all.rings.count == 12)
}

@Test(arguments: GoldenWinds.all.legs)
private func goldenTailwindMatchesTheReference(leg: GoldenWinds.Leg) throws {
    let tailwind = try LegTailwind(from: leg.from, to: leg.to, wind: builtWind())
    #expect(abs(tailwind.outKmh - leg.tailwindOutKmh) < 0.01)
    #expect(abs(tailwind.backKmh - leg.tailwindBackKmh) < 0.01)
}

@Test(arguments: GoldenWinds.all.rings)
private func goldenRingDistanceMatchesTheReference(ring: GoldenWinds.Ring) throws {
    let distances = try RangeRing.windDistancesKm(
        around: ring.centre, stillAirRangeKm: ring.rangeKm, cruiseKmh: ring.cruiseKmh, wind: builtWind())
    #expect(abs(distances[ring.bearingDeg / 5] - ring.distanceKm) < 0.01)
}

@Test func theWestboundNorthAtlanticHasAHeadwind() throws {
    let wind = try builtWind()
    let gander = try airport("CYQX"), shannon = try airport("EINN")
    #expect(Tailwind.kmh(from: shannon, to: gander, wind: wind) < 0)
    #expect(Tailwind.kmh(from: gander, to: shannon, wind: wind) > 0)
}

@Test func atGanderTheRingReachesFurtherEastThanWest() throws {
    let distances = try RangeRing.windDistancesKm(
        around: airport("CYQX"), stillAirRangeKm: 1_500, cruiseKmh: 270, wind: builtWind())
    #expect(distances[18] > distances[54])
}

/// The wind steps at each cell edge, so a bearing may have no distance that solves the equation
/// exactly. At every one the range still reaches, and 1 m further it has run out.
@Test func onTheRealWindEachRingDistanceIsWhereTheRangeRunsOut() throws {
    let wind = try builtWind()
    let airports = try builtAirports()
    #expect(airports.count == 61)
    var misses: [String] = []
    for airport in airports {
        let distances = RangeRing.windDistancesKm(
            around: airport.place, stillAirRangeKm: 1_500, cruiseKmh: 270, wind: wind)
        #expect(distances.count == 72)
        for (index, d) in distances.enumerated() {
            func reach(_ km: Double) -> Double {
                let tailwind = Tailwind.kmh(
                    from: airport.place, bearingDeg: Double(index) * 5, distanceKm: km, wind: wind)
                return 1_500 * (270 + tailwind) / 270
            }
            if !(reach(d) >= d && reach(d + 0.001) <= d + 0.001) {
                misses.append("\(airport.id.code) \(index * 5): \(d)")
            }
        }
    }
    #expect(misses.isEmpty, "\(misses)")
}
