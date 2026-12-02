import Foundation
import JBGeo

public enum OceanMapFileError: Error, Equatable, Sendable {
    case notAnOceanMap
    case unknownVersion(Int)
    case wrongSize
    case unknownOcean
}

/// `oceans.bin`, as `tools/build_oceans.py` writes it: "JBOC", then the version, columns and rows as
/// little-endian 16-bit numbers, then one byte to a cell. The shell reads the bytes.
public enum OceanMapFile {
    private static let magic = Array("JBOC".utf8)
    private static let headerSize = 10
    private static let version = 1

    public static func decode(_ data: Data) throws -> OceanMap {
        let bytes = [UInt8](data)
        guard bytes.count >= headerSize, bytes.starts(with: magic) else {
            throw OceanMapFileError.notAnOceanMap
        }
        func number(at offset: Int) -> Int {
            Int(bytes[offset]) | Int(bytes[offset + 1]) << 8
        }
        guard number(at: 4) == version else { throw OceanMapFileError.unknownVersion(number(at: 4)) }
        let columns = number(at: 6), rows = number(at: 8)
        let cells = Array(bytes.dropFirst(headerSize))
        guard columns > 0, rows > 0, cells.count == columns * rows else {
            throw OceanMapFileError.wrongSize
        }
        guard let map = OceanMap(columns: columns, rows: rows, cells: cells) else {
            throw OceanMapFileError.unknownOcean
        }
        return map
    }
}
