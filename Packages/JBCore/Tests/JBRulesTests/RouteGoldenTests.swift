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

// MARK: - Lines (S1.5c)
// Distances are `geography_legs.json`'s and tailwinds `wind_legs.json`'s (`tools/reference_geography.py`
// and `tools/reference_wind.py`). A stock Skymaster reaches 3,400 km at 360 km/h (the Bermuda numbers
// above): 3,400 x (360 + tailwind) / 360. Never edit them to suit the code.

private struct FixtureLeg: Decodable {
    let name: String
    let distanceKm: Double?
    let tailwindOutKmh: Double?
}

private func distanceKm(_ leg: String) throws -> Double {
    let found = try fixture("geography_legs.json", leg)
    return try #require(found.distanceKm)
}

private func tailwindKmh(_ leg: String) throws -> Double {
    let found = try fixture("wind_legs.json", leg)
    return try #require(found.tailwindOutKmh)
}

private func fixture(_ file: String, _ leg: String) throws -> FixtureLeg {
    struct File: Decodable { let legs: [FixtureLeg] }
    let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Fixtures/\(file)")
    let legs = try JSONDecoder().decode(File.self, from: Data(contentsOf: url)).legs
    return try #require(legs.first { $0.name == leg })
}

private func skymasterReachKm(tailwindKmh: Double) -> Double { 3_400 * (360 + tailwindKmh) / 360 }

@Test func newYorkGanderShannonDrawnInOneDragGivesTheHandWorkedLegs() throws {
    let world = try World(airports: AirportsFile.decode(builtFile("airports.json")),
                          planes: PlanesFile.decode(builtFile("planes_era3.json")))
    // The drag: touch New York, pause on Gander, lift on Shannon, on a globe turned to the Atlantic.
    let viewport = GlobeViewport(width: 390, height: 844, globeRadius: 187)
    let camera = GlobeCamera(centre: LatLon(latDeg: 50, lonDeg: -40))
    let ids = ["KLGA", "CYQX", "EINN"].map { AirportID($0) }
    var among: [PickCandidate<String>] = []
    for id in ids {
        let airport = try #require(world.airport(id))
        among.append(PickCandidate(id: id.code, place: airport.place, weight: 1))
    }
    func screen(_ code: String) throws -> ScreenPoint {
        let candidate = try #require(among.first { $0.id == code })
        return try #require(camera.screenPoint(of: candidate.place, in: viewport))
    }
    let newYork = try screen("KLGA"), gander = try screen("CYQX"), shannon = try screen("EINN")
    var drawing = try #require(RouteDrawing(touch: newYork, selected: "KLGA", among: among,
                                            camera: camera, viewport: viewport))
    drawing.pinsOnPause = true  // The #50 dwell golden runs under `-lineGesture dwell` (S1.5d).
    drawing = drawing.steer(to: gander, among: among, camera: camera, viewport: viewport)
    #expect(drawing.hold(for: RouteDrawing<String>.dwellSeconds) == .pinned("CYQX"))
    drawing = drawing.steer(to: shannon, among: among, camera: camera, viewport: viewport)
    let stops = try #require(drawing.lift()).stops.map { AirportID($0) }
    #expect(stops == ids)

    let result = try check(stops.map(\.code), type: "skymaster")
    try #require(result.legs.count == 2)
    let toGander = try distanceKm("New York to Gander")
    let toShannon = try distanceKm("Gander to Shannon")
    let windOne = try tailwindKmh("New York to Gander")
    let windTwo = try tailwindKmh("Gander to Shannon")
    let one = result.legs[0], two = result.legs[1]
    #expect(abs(one.out.distanceKm - toGander) < 0.3)
    #expect(abs(two.out.distanceKm - toShannon) < 0.3)
    #expect(abs(one.out.effectiveRangeKm - skymasterReachKm(tailwindKmh: windOne)) < 1)
    #expect(abs(one.back.effectiveRangeKm - skymasterReachKm(tailwindKmh: -windOne)) < 1)
    #expect(abs(two.out.effectiveRangeKm - skymasterReachKm(tailwindKmh: windTwo)) < 1)
    #expect(abs(two.back.effectiveRangeKm - skymasterReachKm(tailwindKmh: -windTwo)) < 1)
    // Only Shannon back to Gander breaks, into the westerlies.
    #expect(one.out.works && one.back.works && two.out.works)
    #expect(!two.back.works)
    #expect(!result.works)
}

/// S1.5d: the line is built two ways, which must agree: draw New York–Gander and pull the end bar to
/// Shannon; or draw New York–Shannon and drop its leg on Gander. Same stops, same hand-worked legs.
@Test func newYorkGanderShannonByEndBarAndByLegGiveTheSameRoute() throws {
    let world = try World(airports: AirportsFile.decode(builtFile("airports.json")),
                          planes: PlanesFile.decode(builtFile("planes_era3.json")))
    let viewport = GlobeViewport(width: 390, height: 844, globeRadius: 187)
    let camera = GlobeCamera(centre: LatLon(latDeg: 50, lonDeg: -40))
    let codes = ["KLGA", "CYQX", "EINN"]
    var among: [PickCandidate<String>] = []
    for code in codes {
        let airport = try #require(world.airport(AirportID(code)))
        among.append(PickCandidate(id: code, place: airport.place, weight: 1))
    }
    func screen(_ code: String) throws -> ScreenPoint {
        let candidate = try #require(among.first { $0.id == code })
        return try #require(camera.screenPoint(of: candidate.place, in: viewport))
    }
    func steer(_ drawing: RouteDrawing<String>, to code: String) throws -> RouteDrawing<String> {
        drawing.steer(to: try screen(code), among: among, camera: camera, viewport: viewport)
    }
    // By the end bar: New York to Gander, then the bar to Shannon.
    var first = try #require(RouteDrawing(touch: screen("KLGA"), selected: "KLGA", among: among,
                                          camera: camera, viewport: viewport))
    first = try steer(first, to: "CYQX")
    let twoStops = try #require(first.lift()).stops
    #expect(twoStops == ["KLGA", "CYQX"])
    var byBar = try #require(RouteDrawing(editing: twoStops, target: .endBar, touch: screen("CYQX")))
    byBar = try steer(byBar, to: "EINN")
    // By a leg: New York to Shannon, then the leg onto Gander.
    var second = try #require(RouteDrawing(touch: screen("KLGA"), selected: "KLGA", among: among,
                                           camera: camera, viewport: viewport))
    second = try steer(second, to: "EINN")
    let direct = try #require(second.lift()).stops
    #expect(direct == ["KLGA", "EINN"])
    var byLeg = try #require(RouteDrawing(editing: direct, target: .leg(0), touch: screen("CYQX")))
    byLeg = try steer(byLeg, to: "CYQX")

    let stopsByBar = try #require(byBar.lift()).stops
    let stopsByLeg = try #require(byLeg.lift()).stops
    #expect(stopsByBar == codes)
    #expect(stopsByLeg == codes)
    // The card checks the same legs either way, and they are the hand-worked ones.
    let one = try check(stopsByBar, type: "skymaster")
    let two = try check(stopsByLeg, type: "skymaster")
    try #require(one.legs.count == 2 && two.legs.count == 2)
    for (a, b) in zip(one.legs, two.legs) {
        #expect(a.out.distanceKm == b.out.distanceKm && a.back.effectiveRangeKm == b.back.effectiveRangeKm)
    }
    let toGander = try distanceKm("New York to Gander")
    let toShannon = try distanceKm("Gander to Shannon")
    #expect(abs(one.legs[0].out.distanceKm - toGander) < 0.3)
    #expect(abs(one.legs[1].out.distanceKm - toShannon) < 0.3)
    #expect(one.works == two.works && !one.works)
    #expect(one.worstGapKm == two.worstGapKm)
}

@Test func shannonBackToGanderFallsShortWestboundByTheFixtureGap() throws {
    let distance = try distanceKm("Gander to Shannon")
    let wind = try tailwindKmh("Gander to Shannon")
    // 3,178.912 km against 3,400 x (360 - 43.3374) / 360 = 2,990.7 km: 188.2 km short.
    let gapKm = distance - skymasterReachKm(tailwindKmh: -wind)
    #expect(abs(gapKm - 188.2) < 0.1)
    let result = try check(["EINN", "CYQX"], type: "skymaster")
    let leg = try #require(result.legs.first)
    let outGap = try #require(leg.out.gapKm)
    let worst = try #require(result.worstGapKm)
    #expect(!leg.out.works)
    #expect(abs(outGap - gapKm) < 0.5)
    #expect(abs(worst - gapKm) < 0.5)
    #expect(leg.back.works)
}
