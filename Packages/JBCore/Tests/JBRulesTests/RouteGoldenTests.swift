import Foundation
import JBGeo
import JBRules
import JBWorld
import Testing

// Systems Detail 17, on the built data. The numbers were worked by hand from `airports.json` and
// `wind_legs.json` (+27.2019 km/h out, the opposite back) before this code was written (#44). Never
// edit them to suit the code.

private func check(_ stops: [String], type: String) throws -> RouteResult {
    let planes = try PlanesFile.decode(builtFile("planes_era3.json"))
    let world = try World(airports: AirportsFile.decode(builtFile("airports.json")), planes: planes)
    let id = PlaneTypeID(type)
    return try RouteRules.check(
        stops: stops.map { AirportID($0) },
        stats: #require(DesignRules.stats(of: PlaneSpec(type: id), in: planes)),
        engines: #require(planes.type(id)).engines,
        world: world, wind: WindFile.decode(builtFile("wind.bin")))
}

@Test func bermudaFromNewYorkIsInsideTheDakotasRangeButOutsideTheBand() throws {
    let result = try check(["KLGA", "TXKF"], type: "dakota")
    let leg = try #require(result.legs.first)
    #expect(abs(leg.out.distanceKm - 1_243.25) < 0.1)
    #expect(leg.out.takeoff == .full)
    #expect(leg.back.takeoff == .full)
    #expect(abs(leg.out.effectiveRangeKm - 1_651.12) < 0.1)
    #expect(abs(leg.back.effectiveRangeKm - 1_348.88) < 0.1)
    #expect(abs(try #require(leg.out.margin) - 0.3281) < 0.001)
    #expect(abs(try #require(result.worstMargin) - 0.0850) < 0.001)
    #expect(result.worstGapKm == 0)
    try #require(leg.band.stretches.count == 1)
    #expect(abs(leg.band.stretches[0].fromKm - 285.9) < 0.1)
    #expect(abs(leg.band.stretches[0].toKm - 957.3) < 0.1)
    #expect(abs(leg.band.worstMinutes - 75.38) < 0.1)
    #expect(!result.works)
}

@Test func aSkymasterMayFlyToBermuda() throws {
    let result = try check(["KLGA", "TXKF"], type: "skymaster")
    let leg = try #require(result.legs.first)
    #expect(abs(leg.out.effectiveRangeKm - 3_656.9) < 0.1)
    #expect(abs(leg.back.effectiveRangeKm - 3_143.1) < 0.1)
    #expect(leg.band.stretches.isEmpty)
    #expect(result.works)
}

@Test func aDakotaMayFlyFromNewYorkToPhiladelphia() throws {
    let result = try check(["KLGA", "KPHL"], type: "dakota")
    let leg = try #require(result.legs.first)
    #expect(abs(leg.out.distanceKm - 153.59) < 0.1)
    #expect(leg.band.stretches.isEmpty)
    #expect(result.works)
}
