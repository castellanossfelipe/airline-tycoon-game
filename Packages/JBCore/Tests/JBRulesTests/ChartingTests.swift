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
