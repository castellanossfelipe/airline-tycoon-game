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
