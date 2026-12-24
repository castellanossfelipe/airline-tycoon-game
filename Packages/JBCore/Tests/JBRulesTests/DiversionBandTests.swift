import Foundation
import JBGeo
import JBRules
import JBWorld
import Testing

// Systems Detail 4.3 (diversion fields, 14 Dec 2026). The expected rows come from `charting_golden.json`
// (`tools/reference_charting.py`, an independent Python band over the same layer); never edit them.

private struct BandLeg: Decodable {
    var plane: String
    var from: String
    var to: String
    var broken: Bool
    var worstMinutes: Double
}

private func bandLegs() throws -> [BandLeg] {
    let url = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Fixtures/charting_golden.json")
    struct File: Decodable { var bandLegs: [BandLeg] }
    return try JSONDecoder().decode(File.self, from: Data(contentsOf: url)).bandLegs
}

/// The world as the app has it: built airports, planes and wind, and the diversion layer.
func worldWithLayer() throws -> (World, WindGrid) {
    let world = try World(
        airports: AirportsFile.decode(builtFile("airports.json")),
        planes: PlanesFile.decode(builtFile("planes_era3.json")),
        diversionFields: DiversionFieldsFile.decode(builtFile("diversion_fields.json")))
    return (world, try WindFile.decode(builtFile("wind.bin")))
}

private let dakotaCruiseKmh = 270.0

private func route(_ from: String, _ to: String, in world: World, wind: WindGrid) -> RouteResult {
    RouteRules.check(stops: [AirportID(from), AirportID(to)], stats: stats(rangeKm: 1_500, cruiseKmh: dakotaCruiseKmh),
                     engines: 2, world: world, wind: wind)
}

@Test func overlandLegsPassTheBandWithDiversionFields() throws {
    let (world, wind) = try worldWithLayer()
    let passes = try bandLegs().filter { !$0.broken }
    #expect(Set(passes.map(\.to)) == ["CYYZ", "KMDW", "KATL", "LSZH"])
    for leg in passes {
        let band = try #require(route(leg.from, leg.to, in: world, wind: wind).legs.first).band
        #expect(band.stretches.isEmpty, "\(leg.from) to \(leg.to)")
        #expect(band.worstMinutes == 0)
    }
}

@Test func oceanGapsStillBreakTheBand() throws {
    let (world, wind) = try worldWithLayer()
    let breaks = try bandLegs().filter(\.broken)
    #expect(Set(breaks.map(\.to)) == ["TXKF", "EINN", "EGPK"])
    for leg in breaks {
        let band = try #require(route(leg.from, leg.to, in: world, wind: wind).legs.first).band
        #expect(!band.stretches.isEmpty, "\(leg.from) to \(leg.to)")
        #expect(abs(band.worstMinutes - leg.worstMinutes) < 0.05, "\(leg.from) to \(leg.to): \(band.worstMinutes)")
    }
}

@Test func theBandGoldensWereWorkedForAStockDakota() throws {
    #expect(try bandLegs().allSatisfy { $0.plane == "dakota" })
}

@Test func newYorkStockDakotaChartsTorontoChicagoAndAtlantaThroughTheBand() throws {
    let (world, wind) = try worldWithLayer()
    let result = Charting.compute(reached: [AirportID("KLGA")], specs: [.startingDakota], world: world, wind: wind)
    for code in ["CYYZ", "KMDW", "KATL"] {
        #expect(result.charted.contains(AirportID(code)), "\(code)")
    }
    #expect(result.justBeyond[AirportID("TXKF")] == .band)
}

@Test func diversionFieldsAreNeverChartedOrJustBeyond() throws {
    let (world, wind) = try worldWithLayer()
    let fields = Set(world.diversionFields.map(\.id))
    let result = Charting.compute(
        reached: [AirportID("KLGA"), AirportID("EGLL")],
        specs: [.startingDakota, PlaneSpec(type: PlaneTypeID("skymaster"), tanks: PartID("ferry"))],
        world: world, wind: wind)
    #expect(result.charted.map(\.code).allSatisfy { !fields.contains($0) })
    #expect(result.justBeyond.keys.map(\.code).allSatisfy { !fields.contains($0) })
}

// MARK: - The index is built once, with the world

@Test func theWorldCarriesTheIndexOfCuratedAirportsAndFields() throws {
    let (world, _) = try worldWithLayer()
    #expect(world.diversionIndex.count == world.allAirports.count + world.diversionFields.count)
    #expect(world.diversionIndex.anyWithin(1, of: LatLon(latDeg: 40.78, lonDeg: -73.87)))  // a curated airport
    let field = try #require(world.diversionFields.first)
    #expect(world.diversionIndex.anyWithin(1, of: field.place))  // a field that is not curated
    #expect(!world.diversionIndex.anyWithin(300, of: LatLon(latDeg: -48, lonDeg: -123)))  // Point Nemo
}

@Test func aWorldWithoutTheLayerIndexesOnlyItsAirports() {
    let world = World(airports: [field("AAAA"), field("BBBB", lon: 10)])
    #expect(world.diversionFields.isEmpty)
    #expect(world.diversionIndex.count == 2)
}

@Test func theIndexIsNotPartOfTheWorldsEqualityOrItsCodableForm() throws {
    let (world, _) = try worldWithLayer()
    let copy = try JSONDecoder().decode(World.self, from: JSONEncoder().encode(world))
    #expect(copy == world)
    #expect(copy.diversionIndex.count == world.diversionIndex.count)
}

// MARK: - The index agrees with the linear scan

private func linearFields(_ world: World) -> [Airport] {
    world.allAirports + world.diversionFields.map {
        Airport(id: AirportID($0.id), city: "", name: "", tags: [], latDeg: $0.latDeg, lonDeg: $0.lonDeg, elevationFt: 0)
    }
}

@Test func indexedBandCheckMatchesTheLinearScan() throws {
    let (world, _) = try worldWithLayer()
    let linear = linearFields(world)
    let airports = world.allAirports
    var pairs = 0
    var broken = 0
    // A fixed spread of spread: every 9th pair in id order.
    var count = 0
    for (offset, from) in airports.enumerated() {
        for to in airports.dropFirst(offset + 1) {
            count += 1
            guard count % 9 == 0 else { continue }
            for (cruise, engines) in [(270.0, 2), (420.0, 2), (360.0, 4)] {
                let slow = BandRules.check(from: from, to: to, cruiseKmh: cruise, engines: engines, diversionFields: linear)
                let fast = BandRules.check(from: from, to: to, cruiseKmh: cruise, engines: engines,
                                           fields: world.diversionIndex)
                #expect(fast.stretches == slow.stretches, "\(from.id.code) to \(to.id.code) at \(cruise)")
                #expect(abs(fast.worstMinutes - slow.worstMinutes) < 1e-6, "\(from.id.code) to \(to.id.code)")
                pairs += 1
                if !slow.stretches.isEmpty { broken += 1 }
            }
        }
    }
    #expect(pairs > 500 && broken > 50 && pairs - broken > 50, "pairs \(pairs), broken \(broken)")
}

@Test func fastBandCheckAgreesWithTheFullCheckOnTheBuiltWorld() throws {
    let (world, _) = try worldWithLayer()
    let airports = world.allAirports
    var held = 0
    var broken = 0
    for from in airports.prefix(8) {
        for to in airports.dropFirst(20) {
            for cruise in [270.0, 450.0] {
                let full = BandRules.check(from: from, to: to, cruiseKmh: cruise, engines: 2,
                                           fields: world.diversionIndex).stretches.isEmpty
                let fast = BandRules.holds(from: from, to: to, cruiseKmh: cruise, engines: 2, fields: world.diversionIndex)
                #expect(fast == full, "\(from.id.code) to \(to.id.code) at \(cruise)")
                if full { held += 1 } else { broken += 1 }
            }
        }
    }
    #expect(held > 20 && broken > 20, "(\(held), \(broken))")
}

// MARK: - Speed

/// Not a budget yet: the pen runs this while drawing. Prints the best of five (release only).
@Test func routeCheckAcrossTheAtlanticWithTheLayerIsMeasured() throws {
    let (world, wind) = try worldWithLayer()
    let clock = ContinuousClock()
    var best = Duration.seconds(1_000)
    for _ in 0..<5 {
        var result: RouteResult?
        best = min(best, clock.measure {
            result = RouteRules.check(stops: [AirportID("KLGA"), AirportID("EGLL")], stats: stats(rangeKm: 6_000, cruiseKmh: 270),
                                      engines: 2, world: world, wind: wind)
        })
        #expect(result?.legs.first?.band.stretches.isEmpty == false)
    }
    print("route check New York to London with the layer, best of 5: \(best)")
}
