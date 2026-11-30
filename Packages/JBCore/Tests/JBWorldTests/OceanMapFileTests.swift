import Foundation
import Testing
import JBGeo
import JBWorld

/// "JBOC", version 1, 3 columns, 2 rows, one byte to a cell.
private let small: [UInt8] = [0x4A, 0x42, 0x4F, 0x43, 1, 0, 3, 0, 2, 0, 0, 1, 2, 3, 4, 5]

@Test func decodesTheOceanMapHeaderAndCells() throws {
    let map = try OceanMapFile.decode(Data(small))
    #expect(map == OceanMap(columns: 3, rows: 2, cells: [0, 1, 2, 3, 4, 5]))
}

@Test func theBuiltOceanMapHasACellForEveryDegree() throws {
    let map = try OceanMapFile.decode(builtWorldFile("oceans.bin"))
    #expect(map.columns == 360)
    #expect(map.rows == 180)
}

private let badFiles: [([UInt8], OceanMapFileError)] = [
    // Too short for a header, and the land mask's name.
    (Array(small[0..<9]), .notAnOceanMap),
    (changed(2, to: 0x4C), .notAnOceanMap),
    (changed(4, to: 2), .unknownVersion(2)),
    // A cell short, and one too many.
    (Array(small.dropLast()), .wrongSize),
    (changed(16, to: 0), .wrongSize),
    // Unset, and a value that names no ocean.
    (changed(10, to: 255), .unknownOcean),
    (changed(15, to: 6), .unknownOcean),
]

/// `small` with one byte replaced, or added at the end.
private func changed(_ index: Int, to byte: UInt8) -> [UInt8] {
    var bytes = small
    if index < bytes.count { bytes[index] = byte } else { bytes.append(byte) }
    return bytes
}

@Test(arguments: badFiles)
func badOceanMapBytesAreRejected(bytes: [UInt8], expected: OceanMapFileError) {
    #expect(throws: expected) { try OceanMapFile.decode(Data(bytes)) }
}
