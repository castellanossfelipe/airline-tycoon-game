import Foundation
import Testing
import JBGeo

/// 72 x 36 cells of 5°, each saying where it is: the east wind is its column, the north wind its row.
private func numbered() throws -> WindGrid {
    let cells = (0..<36).flatMap { row in
        (0..<72).map { column in Wind(eastKmh: Double(column), northKmh: Double(row)) }
    }
    return try #require(WindGrid(columns: 72, rows: 36, cells: cells))
}

@Test(arguments: [
    // Inside a cell, and on the south-west corner that belongs to it.
    (48.94, -54.57, 25, 27), (45, -55, 25, 27), (44.999, -55.001, 24, 26),
    // Negative longitudes and latitudes.
    (-33.9, -0.1, 35, 11), (0.1, 0.1, 36, 18),
    // Each side of the 180° seam, the seam itself written both ways, and longitudes past it.
    (10, 179.9, 71, 20), (10, -179.9, 0, 20), (10, 180, 0, 20), (10, -180, 0, 20),
    (10, 190, 2, 20), (10, -190, 70, 20), (10, 540, 0, 20),
    // Both poles: the north pole is the far edge of the top row.
    (90, 0, 36, 35), (89.9, 0, 36, 35), (-90, 0, 36, 0), (-89.9, -180, 0, 0),
])
func aPlaceReadsTheWindOfTheCellHoldingIt(latDeg: Double, lonDeg: Double, column: Int, row: Int) throws {
    let wind = try numbered().wind(at: LatLon(latDeg: latDeg, lonDeg: lonDeg))
    #expect(wind == Wind(eastKmh: Double(column), northKmh: Double(row)))
}

@Test(arguments: [(Double.nan, 0.0), (0, .nan), (.infinity, 0), (0, -.infinity)])
func aPlaceThatIsNoPlaceReadsCalm(latDeg: Double, lonDeg: Double) throws {
    let wind = try numbered().wind(at: LatLon(latDeg: latDeg, lonDeg: lonDeg))
    #expect(wind == Wind(eastKmh: 0, northKmh: 0))
}

@Test func windGridSurvivesEncodingAndDecoding() throws {
    let before = try numbered()
    #expect(try JSONDecoder().decode(WindGrid.self, from: JSONEncoder().encode(before)) == before)
}

@Test func decodingAWindGridWithACellMissingFails() {
    let data = Data(#"{"columns":2,"rows":1,"cells":[{"eastKmh":1,"northKmh":2}]}"#.utf8)
    #expect(throws: DecodingError.self) { try JSONDecoder().decode(WindGrid.self, from: data) }
}
