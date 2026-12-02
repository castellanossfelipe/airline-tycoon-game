import Foundation
import Testing
import JBGeo
import JBWorld

@Test func builtLandMaskSaysGanderIsLandAndTheMidAtlanticIsWater() throws {
    let mask = try LandMaskFile.decode(builtWorldFile("landmask.bin"))
    #expect(mask.columns == 1440)
    #expect(mask.rows == 720)
    #expect(mask.isLand(LatLon(latDeg: 48.94, lonDeg: -54.57)))
    #expect(!mask.isLand(LatLon(latDeg: 45, lonDeg: -40)))
}

/// "JBLM", version 1, 4 columns, 2 rows, one byte of cells.
private let small: [UInt8] = [0x4A, 0x42, 0x4C, 0x4D, 1, 0, 4, 0, 2, 0, 0b0000_0001]

@Test func decodesTheHeaderAndTheCells() throws {
    let mask = try LandMaskFile.decode(Data(small))
    #expect(mask == LandMask(columns: 4, rows: 2, bits: [1]))
}

private let badFiles: [([UInt8], LandMaskFileError)] = [
    // Too short for a header, and another file's first byte.
    (Array(small[0..<9]), .notALandMask),
    (changed(0, to: 0), .notALandMask),
    (changed(4, to: 2), .unknownVersion(2)),
    // A byte of cells short, and one too many.
    (Array(small[0..<10]), .wrongSize),
    (changed(11, to: 0), .wrongSize),
]

/// `small` with one byte replaced, or added at the end.
private func changed(_ index: Int, to byte: UInt8) -> [UInt8] {
    var bytes = small
    if index < bytes.count { bytes[index] = byte } else { bytes.append(byte) }
    return bytes
}

@Test(arguments: badFiles)
func badLandMaskBytesAreRejected(bytes: [UInt8], expected: LandMaskFileError) {
    #expect(throws: expected) { try LandMaskFile.decode(Data(bytes)) }
}
