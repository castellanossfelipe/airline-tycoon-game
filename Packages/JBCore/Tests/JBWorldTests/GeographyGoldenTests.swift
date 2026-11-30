import Foundation
import Testing
import JBGeo
import JBWorld

// The built maps and airports against Systems Detail 2.1 and 2.2.

/// A leg of `geography_legs.json`, written by `tools/reference_geography.py` and never by this code.
struct GoldenLeg: Decodable, Sendable, CustomTestStringConvertible {
    let name: String
    let from: LatLon
    let to: LatLon
    let distanceKm: Double
    let sampleCount: Int
    let waterKm: Double
    let ocean: String?

    var testDescription: String { name }

    static let all: [GoldenLeg] = {
        struct File: Decodable { let legs: [GoldenLeg] }
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()  // JBWorldTests
            .deletingLastPathComponent()  // Tests
            .appendingPathComponent("Fixtures/geography_legs.json")
        // A file that cannot be read leaves no legs, which `theFixtureHasItsElevenLegs` catches.
        return (try? JSONDecoder().decode(File.self, from: Data(contentsOf: url)).legs) ?? []
    }()
}

private func landMask() throws -> LandMask {
    try LandMaskFile.decode(builtWorldFile("landmask.bin"))
}

private func oceanMap() throws -> OceanMap {
    try OceanMapFile.decode(builtWorldFile("oceans.bin"))
}

private func airport(_ code: String) throws -> LatLon {
    let airports = try AirportsFile.decode(builtWorldFile("airports.json"))
    return try #require(airports.first { $0.id.code == code }).place
}

@Test func theFixtureHasItsElevenLegs() {
    #expect(GoldenLeg.all.count == 11)
}

@Test(arguments: GoldenLeg.all)
func goldenLegMatchesTheReference(leg: GoldenLeg) throws {
    let distance = GreatCircle.distanceKm(from: leg.from, to: leg.to)
    #expect(abs(distance - leg.distanceKm) < 1)
    let samples = GreatCircle.samples(from: leg.from, to: leg.to)
    #expect(samples.count == leg.sampleCount)
    #expect(try LegGeography.overWaterKm(of: samples, mask: landMask()) == leg.waterKm)
    let ocean = try LegGeography.ocean(of: samples, mask: landMask(), oceans: oceanMap())
    #expect(ocean.map { "\($0)" } == leg.ocean)
}

/// The Hudson at the Tappan Zee is a 0.25° cell whose centre is in the river. Issue #23 expected
/// no water here.
@Test func newYorkMontrealHasOneWetSampleOnTheHudson() throws {
    let samples = try GreatCircle.samples(from: airport("KLGA"), to: airport("CYUL"))
    #expect(try LegGeography.overWaterKm(of: samples, mask: landMask()) == 25)
    let mask = try landMask()
    let wet = try #require(samples.first { !mask.isLand($0) })
    #expect(abs(wet.latDeg - 41.11) < 0.01 && abs(wet.lonDeg + 73.86) < 0.01)
}

@Test func newYorkBermudaIsOver95PercentWater() throws {
    let samples = try GreatCircle.samples(from: airport("KLGA"), to: airport("TXKF"))
    let water = try LegGeography.overWaterKm(of: samples, mask: landMask())
    #expect(water > 0.95 * Double(samples.count) * 25)
}

@Test func ganderShannonIsAllWaterMoreThan100KmFromEitherAirport() throws {
    let gander = try airport("CYQX"), shannon = try airport("EINN")
    let mask = try landMask()
    let crossing = GreatCircle.samples(from: gander, to: shannon).filter {
        GreatCircle.distanceKm(from: gander, to: $0) > 100
            && GreatCircle.distanceKm(from: $0, to: shannon) > 100
    }
    #expect(crossing.count > 100)
    #expect(crossing.filter { mask.isLand($0) }.isEmpty)
}

@Test(arguments: [
    ("mid-Atlantic", 45.0, -40.0, Ocean.atlantic),
    ("mid-Pacific", 10.0, -160.0, .pacific),
    ("south of India", -10.0, 78.0, .indian),
    ("north of Svalbard", 82.0, 15.0, .arctic),
    ("65° south", -65.0, 0.0, .southern),
    ("Caribbean", 15.0, -75.0, .atlantic),
    ("Gulf of Mexico", 25.0, -90.0, .atlantic),
    ("Mediterranean", 35.0, 18.0, nil),
    ("Black Sea", 43.0, 35.0, nil),
    ("Caspian", 42.0, 50.5, nil),
])
func seaReadsItsOcean(name: String, latDeg: Double, lonDeg: Double, ocean: Ocean?) throws {
    let place = LatLon(latDeg: latDeg, lonDeg: lonDeg)
    #expect(try !landMask().isLand(place))
    #expect(try oceanMap().ocean(at: place) == ocean)
}
