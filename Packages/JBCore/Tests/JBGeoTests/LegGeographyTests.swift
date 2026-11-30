import Foundation
import Testing
import JBGeo

/// Four columns of 90° along the equator's two sides. The land mask has the first column as land.
private func mask() throws -> LandMask {
    try #require(LandMask(columns: 4, rows: 1, bits: [0b0001]))
}

/// A place in column 0 to 3: only column 0 is land.
private func place(_ column: Int) -> LatLon {
    LatLon(latDeg: 0, lonDeg: -135 + 90 * Double(column))
}

private func samples(_ counts: [Int]) -> [LatLon] {
    counts.enumerated().flatMap { column, count in Array(repeating: place(column), count: count) }
}

@Test(arguments: [([0, 0, 0, 0], 0.0), ([7, 0, 0, 0], 0.0), ([3, 1, 0, 0], 25.0), ([5, 2, 4, 1], 175.0)])
func overWaterKmIs25ForEachWaterSample(counts: [Int], km: Double) throws {
    #expect(try LegGeography.overWaterKm(of: samples(counts), mask: mask()) == km)
}
