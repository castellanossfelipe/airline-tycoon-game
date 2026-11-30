import Foundation
import Testing
import JBGeo

/// Four columns of 90° and two rows of 90°, from the south-west: no ocean, then the five.
private func map() throws -> OceanMap {
    try #require(OceanMap(columns: 4, rows: 2, cells: [0, 1, 2, 3, 4, 5, 1, 2]))
}

@Test(arguments: [
    (-45.0, -135.0, nil), (-45.0, -45.0, Ocean.atlantic), (45.0, -135.0, .arctic), (45.0, 135.0, .pacific),
    // The north pole belongs to the top row, and 180° east is 180° west.
    (90.0, -135.0, .arctic), (-45.0, 180.0, nil), (-45.0, -190.0, .indian),
    (Double.nan, 0.0, nil), (0.0, Double.infinity, nil),
])
func oceanMapLooksUpTheCellHoldingThePlace(latDeg: Double, lonDeg: Double, ocean: Ocean?) throws {
    #expect(try map().ocean(at: LatLon(latDeg: latDeg, lonDeg: lonDeg)) == ocean)
}

@Test(arguments: [(4, 2, 7), (4, 2, 9), (0, 2, 0), (4, 0, 0)])
func oceanMapNeedsOneValueForEveryCell(columns: Int, rows: Int, count: Int) {
    #expect(OceanMap(columns: columns, rows: rows, cells: Array(repeating: 1, count: count)) == nil)
}

@Test func oceanMapSurvivesEncodingAndDecoding() throws {
    let before = try map()
    #expect(try JSONDecoder().decode(OceanMap.self, from: JSONEncoder().encode(before)) == before)
}

@Test func decodingAnOceanMapWithAnUnsetCellFails() {
    let data = Data(#"{"columns":1,"rows":1,"cells":[255]}"#.utf8)
    #expect(throws: DecodingError.self) { try JSONDecoder().decode(OceanMap.self, from: data) }
}
