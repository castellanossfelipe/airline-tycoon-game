import Foundation
import Testing
import JBGeo
import JBWorld

/// "JBWD", version 1, 2 columns, 1 row, then u and v for each cell as little-endian Float32:
/// (1.5, -2) and (0, 100).
private let small: [UInt8] = [
    0x4A, 0x42, 0x57, 0x44, 1, 0, 2, 0, 1, 0,
    0, 0, 0xC0, 0x3F, 0, 0, 0, 0xC0,
    0, 0, 0, 0, 0, 0, 0xC8, 0x42,
]

@Test func decodesTheWindHeaderAndCells() throws {
    let grid = try WindFile.decode(Data(small))
    #expect(grid == WindGrid(columns: 2, rows: 1, cells: [
        Wind(eastKmh: 1.5, northKmh: -2), Wind(eastKmh: 0, northKmh: 100),
    ]))
}

@Test func theBuiltWindFileHasACellForEveryFiveDegrees() throws {
    let grid = try WindFile.decode(builtWorldFile("wind.bin"))
    #expect(grid.columns == 72)
    #expect(grid.rows == 36)
}

private let badFiles: [([UInt8], WindFileError)] = [
    // Too short for a header, and the ocean map's name.
    (Array(small[0..<9]), .notAWindGrid),
    (changed(2, to: [0x4F]), .notAWindGrid),
    (changed(4, to: [2]), .unknownVersion(2)),
    // A byte short, a byte too many, and no columns.
    (Array(small.dropLast()), .wrongSize),
    (small + [0], .wrongSize),
    (Array(changed(6, to: [0])[0..<10]), .wrongSize),
    // A NaN east wind and an infinite north wind.
    (changed(10, to: [0, 0, 0xC0, 0x7F]), .notANumber),
    (changed(22, to: [0, 0, 0x80, 0x7F]), .notANumber),
]

/// `small` with the bytes from `index` replaced.
private func changed(_ index: Int, to new: [UInt8]) -> [UInt8] {
    var bytes = small
    bytes.replaceSubrange(index..<index + new.count, with: new)
    return bytes
}

@Test(arguments: badFiles)
func badWindBytesAreRejected(bytes: [UInt8], expected: WindFileError) {
    #expect(throws: expected) { try WindFile.decode(Data(bytes)) }
}
