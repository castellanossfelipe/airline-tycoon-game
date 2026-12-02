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

/// Over the same four columns: Atlantic under the land, then no ocean, Pacific and Indian.
private func oceans() throws -> OceanMap {
    try #require(OceanMap(columns: 4, rows: 1, cells: [1, 0, 2, 3]))
}

private func ocean(_ counts: [Int]) throws -> Ocean? {
    try LegGeography.ocean(of: samples(counts), mask: mask(), oceans: oceans())
}

@Test(arguments: [
    // 1,000 km of an ocean is not enough; one sample more is.
    ([0, 0, 40, 0], nil), ([0, 0, 41, 0], Ocean.pacific),
    // Each ocean is counted on its own.
    ([0, 0, 30, 30], nil),
    // The most samples win.
    ([0, 0, 41, 42], .indian), ([0, 0, 50, 42], .pacific),
    // Land samples read no ocean, and water of no ocean does not outvote one.
    ([90, 0, 0, 0], nil), ([0, 90, 41, 0], .pacific),
])
func aLegsOceanIsTheOneWithMostSamplesAndOver1000Km(counts: [Int], expected: Ocean?) throws {
    #expect(try ocean(counts) == expected)
}

@Test func aTieGoesToTheLowerMapValue() throws {
    #expect(try ocean([0, 0, 41, 41]) == .pacific)
}
