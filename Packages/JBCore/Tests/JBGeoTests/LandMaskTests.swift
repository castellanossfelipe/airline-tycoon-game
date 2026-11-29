import Testing
import JBGeo

/// Four columns of 90° and two rows of 90°: bit 0 is the south-western cell, bit 7 the north-eastern.
private func mask(_ bits: UInt8) throws -> LandMask {
    try #require(LandMask(columns: 4, rows: 2, bits: [bits]))
}

@Test(arguments: [
    (-45.0, -135.0, 0), (-45.0, 45.0, 2), (45.0, -135.0, 4), (45.0, 135.0, 7),
])
func landMaskLooksUpTheCellHoldingThePlace(latDeg: Double, lonDeg: Double, bit: Int) throws {
    let place = LatLon(latDeg: latDeg, lonDeg: lonDeg)
    #expect(try mask(1 << bit).isLand(place))
    #expect(try !mask(~(1 << bit)).isLand(place))
}

@Test(arguments: [
    (-90.0, -180.0, 0),
    // The north pole belongs to the top row, and 180° east is 180° west.
    (90.0, -180.0, 4), (-45.0, 180.0, 0), (-45.0, 190.0, 0), (-45.0, -190.0, 3),
])
func landMaskCoversThePolesAndTheAntimeridian(latDeg: Double, lonDeg: Double, bit: Int) throws {
    #expect(try mask(1 << bit).isLand(LatLon(latDeg: latDeg, lonDeg: lonDeg)))
}

@Test(arguments: [(4, 2, 0), (4, 2, 2), (0, 2, 0), (4, 0, 0)])
func landMaskNeedsOneBitForEveryCell(columns: Int, rows: Int, bytes: Int) {
    #expect(LandMask(columns: columns, rows: rows, bits: Array(repeating: 0, count: bytes)) == nil)
}
