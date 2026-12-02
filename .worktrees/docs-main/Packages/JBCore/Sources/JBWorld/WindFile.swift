import Foundation
import JBGeo

public enum WindFileError: Error, Equatable, Sendable {
    case notAWindGrid
    case unknownVersion(Int)
    case wrongSize
    case notANumber
}

/// `wind.bin`, as `tools/build_wind.py` writes it: "JBWD", then the version, columns and rows as
/// little-endian 16-bit numbers, then each cell's east and north wind in km/h as little-endian
/// Float32. The shell reads the bytes.
public enum WindFile {
    private static let magic = Array("JBWD".utf8)
    private static let headerSize = 10
    private static let cellSize = 8
    private static let version = 1

    public static func decode(_ data: Data) throws -> WindGrid {
        let bytes = [UInt8](data)
        guard bytes.count >= headerSize, bytes.starts(with: magic) else {
            throw WindFileError.notAWindGrid
        }
        func number(at offset: Int) -> Int {
            Int(bytes[offset]) | Int(bytes[offset + 1]) << 8
        }
        func speed(at offset: Int) -> Double {
            let bits = (0..<4).reduce(UInt32(0)) { $0 | UInt32(bytes[offset + $1]) << (8 * $1) }
            return Double(Float(bitPattern: bits))
        }
        guard number(at: 4) == version else { throw WindFileError.unknownVersion(number(at: 4)) }
        let columns = number(at: 6), rows = number(at: 8)
        guard columns > 0, rows > 0, bytes.count - headerSize == columns * rows * cellSize else {
            throw WindFileError.wrongSize
        }
        let cells = stride(from: headerSize, to: bytes.count, by: cellSize).map {
            Wind(eastKmh: speed(at: $0), northKmh: speed(at: $0 + 4))
        }
        guard let grid = WindGrid(columns: columns, rows: rows, cells: cells) else {
            throw WindFileError.notANumber
        }
        return grid
    }
}
