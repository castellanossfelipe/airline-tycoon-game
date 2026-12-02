import Foundation
import JBGeo
import JBRules
import JBWorld
import Testing

// Systems Detail 4.5 (the charted map). Golden rows come from `charting_golden.json`; never edit
// the numbers to suit the code.

@Test func startCityIsCharted() throws {
    let start = field("KLGA", lat: 40.78, lon: -73.87)
    let world = World(airports: [start])
    let result = Charting.compute(
        reached: [start.id], specs: [], world: world, wind: try uniformWind())
    #expect(result.charted == [start.id])
}

// MARK: - Golden (charting_golden.json, tools/reference_charting.py)

private struct GoldenLeg: Decodable {
    var plane: String
    var from: String
    var to: String
    var status: String
    var distanceKm: Double
    var gapKm: Double
}

private func golden(plane: String, to: String) throws -> GoldenLeg {
    let url = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Fixtures/charting_golden.json")
    struct File: Decodable { var legs: [GoldenLeg] }
    let legs = try JSONDecoder().decode(File.self, from: Data(contentsOf: url)).legs
    return try #require(legs.first { $0.plane == plane && $0.to == to })
}

private func builtWorld() throws -> (World, WindGrid) {
    let planes = try PlanesFile.decode(builtFile("planes_era3.json"))
    let world = try World(airports: AirportsFile.decode(builtFile("airports.json")), planes: planes)
    return (world, try WindFile.decode(builtFile("wind.bin")))
}

@Test func newYorkStockDakotaChartsMontreal() throws {
    let leg = try golden(plane: "dakota", to: "CYUL")
    #expect(leg.status == "charted")
    let (world, wind) = try builtWorld()
    let result = Charting.compute(
        reached: [AirportID(leg.from)], specs: [.startingDakota], world: world, wind: wind)
    #expect(result.charted.contains(AirportID(leg.to)))
}

@Test func newYorkStockDakotaLeavesGanderJustBeyond() throws {
    let leg = try golden(plane: "dakota", to: "CYQX")
    #expect(leg.status == "justBeyond")
    let (world, wind) = try builtWorld()
    let result = Charting.compute(
        reached: [AirportID(leg.from)], specs: [.startingDakota], world: world, wind: wind)
    let gander = AirportID(leg.to)
    #expect(!result.charted.contains(gander))
    guard case .km(let gapKm)? = result.justBeyond[gander] else {
        Issue.record("Gander is not just beyond by km: \(String(describing: result.justBeyond[gander]))")
        return
    }
    // The fixture's numbers, with a small tolerance, so a wind or leg change shows here.
    #expect(abs(gapKm - leg.gapKm) <= 0.5)
    let from = try #require(world.airport(AirportID(leg.from)))
    let to = try #require(world.airport(gander))
    #expect(abs(GreatCircle.distanceKm(from: from.place, to: to.place) - leg.distanceKm) <= 0.5)
}

private func charting(_ leg: GoldenLeg, spec: PlaneSpec) throws -> (ChartingResult, World) {
    let (world, wind) = try builtWorld()
    return (Charting.compute(reached: [AirportID(leg.from)], specs: [spec], world: world, wind: wind), world)
}

@Test func newYorkStockDakotaLeavesBermudaJustBeyondForTheBand() throws {
    let leg = try golden(plane: "dakota", to: "TXKF")
    #expect(leg.status == "justBeyond")
    let (result, world) = try charting(leg, spec: .startingDakota)
    let bermuda = AirportID(leg.to)
    #expect(!result.charted.contains(bermuda))
    #expect(result.justBeyond[bermuda] == .band)
    #expect(leg.gapKm == 0)
    let from = try #require(world.airport(AirportID(leg.from)))
    let to = try #require(world.airport(bermuda))
    #expect(abs(GreatCircle.distanceKm(from: from.place, to: to.place) - leg.distanceKm) <= 0.5)
}

@Test func newYorkStockDakotaLeavesShannonUncharted() throws {
    let leg = try golden(plane: "dakota", to: "EINN")
    #expect(leg.status == "uncharted")
    let (result, _) = try charting(leg, spec: .startingDakota)
    #expect(!result.charted.contains(AirportID(leg.to)))
    #expect(result.justBeyond[AirportID(leg.to)] == nil)
}

@Test func stockSkymasterDesignChartsGander() throws {
    let leg = try golden(plane: "skymaster", to: "CYQX")
    #expect(leg.status == "charted")
    let (result, _) = try charting(leg, spec: PlaneSpec(type: PlaneTypeID("skymaster")))
    #expect(result.charted.contains(AirportID(leg.to)))
    #expect(result.justBeyond[AirportID(leg.to)] == nil)
}

// MARK: - Made-up worlds on the equator, calm wind, stock catalog

private let kmPerDegree = 6_371 * Double.pi / 180
private let skymaster = PlaneSpec(type: PlaneTypeID("skymaster"))  // 3,400 km, four engines
private let skymasterExtraTanks = PlaneSpec(type: PlaneTypeID("skymaster"), tanks: PartID("extra"))  // 3,808 km

/// A field on the equator `km` east of the origin.
private func equator(_ code: String, km: Double, runwayM: Double = 2_000) -> Airport {
    field(code, lat: 0, lon: km / kmPerDegree, runwayM: runwayM)
}

private func chart(reached: [Airport], others: [Airport], specs: [PlaneSpec]) throws -> ChartingResult {
    let planes = try PlanesFile.decode(builtFile("planes_era3.json"))
    let world = World(airports: reached + others, planes: planes)
    return Charting.compute(reached: Set(reached.map(\.id)), specs: specs, world: world,
                            wind: try uniformWind())
}

@Test func justBeyondGapIsTheSmallestOverReachedCitiesAndSpecs() throws {
    // Target 3,900 km from A and 4,100 km from B. A standard Skymaster is 500 and 700 km short,
    // one with extra tanks 92 and 292 km short.
    let target = equator("TTTT", km: 3_900)
    let result = try chart(reached: [equator("AAAA", km: 0), equator("BBBB", km: -200)],
                           others: [target], specs: [skymaster, skymasterExtraTanks])
    guard case .km(let gap)? = result.justBeyond[target.id] else {
        Issue.record("not just beyond by km: \(String(describing: result.justBeyond[target.id]))")
        return
    }
    #expect(abs(gap - 92) <= 0.5)
}

@Test(arguments: [(-0.24, true), (-0.25, true), (-0.26, false)])
func justBeyondEdgeIsMinusTwentyFivePercent(margin: Double, isJustBeyond: Bool) throws {
    let target = equator("TTTT", km: 3_400 / (1 + margin))
    let result = try chart(reached: [equator("AAAA", km: 0)], others: [target], specs: [skymaster])
    #expect(!result.charted.contains(target.id))
    #expect((result.justBeyond[target.id] != nil) == isJustBeyond)
}

@Test func runwayBlockedLegIsNotJustBeyond() throws {
    let target = equator("TTTT", km: 3_600)  // 200 km out of range
    // The control: with a long enough runway at the start the city is just beyond.
    let open = try chart(reached: [equator("AAAA", km: 0)], others: [target], specs: [skymaster])
    #expect(open.justBeyond[target.id] != nil)
    // A Skymaster needs 1,600 m; 1,000 m is under 70% of that, so it cannot leave at all.
    let short = try chart(reached: [equator("AAAA", km: 0, runwayM: 1_000)], others: [target],
                          specs: [skymaster])
    #expect(short.justBeyond[target.id] == nil)
    #expect(!short.charted.contains(target.id))
}

@Test func chartedCityIsNeverJustBeyond() throws {
    // 200 km beyond a standard Skymaster, inside one with extra tanks.
    let target = equator("TTTT", km: 3_600)
    let result = try chart(reached: [equator("AAAA", km: 0)], others: [target],
                           specs: [skymaster, skymasterExtraTanks])
    #expect(result.charted.contains(target.id))
    #expect(result.justBeyond[target.id] == nil)
}

@Test func twinBandBreakOnlyIsJustBeyond() throws {
    let dakota = PlaneSpec.startingDakota  // 1,500 km, twin: every point within 270 km of a field
    let target = equator("TTTT", km: 1_000)
    let alone = try chart(reached: [equator("AAAA", km: 0)], others: [target], specs: [dakota])
    #expect(alone.justBeyond[target.id] == .band)
    #expect(!alone.charted.contains(target.id))
    // With fields along the way the band holds and the city is charted.
    let stepping = [equator("MID1", km: 330), equator("MID2", km: 660)]
    let held = try chart(reached: [equator("AAAA", km: 0)], others: [target] + stepping, specs: [dakota])
    #expect(held.charted.contains(target.id))
    #expect(held.justBeyond[target.id] == nil)
}
