import Foundation
import JBGeo
import JBRules
import JBSim
import JBWorld
import Testing

// Systems Detail 4.2 and 4.4: the take-off in the workshop.

private let here = AirportID("AAAA")

private func world(runwayM: Double, elevationFt: Int = 0) throws -> World {
    World(airports: [Airport(id: here, city: "Here", name: "Here", tags: [], latDeg: 40, lonDeg: -70,
                             elevationFt: elevationFt, baseRunwayM: runwayM)],
          planes: try builtPlanes())
}

private func wind() throws -> WindGrid {
    let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()  // JBSimTests
        .deletingLastPathComponent()  // Tests
        .deletingLastPathComponent()  // JBCore
        .deletingLastPathComponent()  // Packages
        .deletingLastPathComponent()
    return try WindFile.decode(Data(contentsOf: root.appendingPathComponent("App/Resources/World/wind.bin")))
}

/// The ring of the starting Dakota there, and the ring of that still-air range.
private func rings(runwayM: Double, stillAirRangeKm: Double) throws -> (shown: [Double], expected: [Double]) {
    let world = try world(runwayM: runwayM)
    var model = Workshop(airport: here)
    model.updateRing(in: world, wind: try wind())
    let centre = try #require(world.airport(here)).place
    return (model.ringKm, RangeRing.windDistancesKm(
        around: centre, stillAirRangeKm: stillAirRangeKm, cruiseKmh: 270, wind: try wind()))
}

@Test func whereTheDesignTakesOffInFullTheRingIsThatOfItsStillAirRange() throws {
    let ring = try rings(runwayM: 2_000, stillAirRangeKm: 1_500)
    #expect(ring.shown == ring.expected)
}

@Test func aLighterTakeOffShrinksTheStillAirRangeOfTheRingByTheFactor() throws {
    // 850 m for a need of 1,000 m.
    let ring = try rings(runwayM: 850, stillAirRangeKm: 1_500 * 0.85)
    #expect(ring.shown == ring.expected)
}

@Test func whereTheDesignCannotTakeOffTheRingIsAllZeros() throws {
    var model = Workshop(airport: here)
    model.updateRing(in: try world(runwayM: 600), wind: try wind())
    #expect(model.ringKm == Array(repeating: 0, count: 72))
}

@Test(arguments: [
    (2_000.0, "Runway ok"),
    (850, "Lighter: range ×0.85"),
    // Rounded down, so that a lighter take-off never reads as the whole range.
    (998, "Lighter: range ×0.99"),
    (700, "Lighter: range ×0.70"),
    (600, "Runway too short here"),
])
func theRunwayLineSaysWhatTheTakeOffCosts(runwayM: Double, line: String) throws {
    #expect(try Workshop(airport: here).runwayLine(in: world(runwayM: runwayM)) == line)
}

@Test func aLongSpanSkymasterTakesOffALittleLighterAtMadridsHeight() throws {
    let world = try world(runwayM: 2_000, elevationFt: 1_998)
    var model = Workshop(airport: here)
    model.choose(type: PlaneTypeID("skymaster"), in: world)
    #expect(model.runwayLine(in: world) == "Runway ok")
    model.choose(PartID("long-span"), for: .wings, in: world)
    #expect(model.runwayLine(in: world) == "Lighter: range ×0.97")
}

@Test func withNoAirportThereIsNoRunwayLine() throws {
    #expect(try Workshop(airport: nil).runwayLine(in: world(runwayM: 2_000)) == nil)
}
