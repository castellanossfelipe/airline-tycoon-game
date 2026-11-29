import Foundation
import JBGeo

public enum LandMaskFileError: Error, Equatable, Sendable {
    case notALandMask
    case unknownVersion(Int)
    case wrongSize
}

/// `landmask.bin`, as `tools/build_landmask.py` writes it: "JBLM", then the version, columns and
/// rows as little-endian 16-bit numbers, then the cells. The shell reads the bytes.
public enum LandMaskFile {
    private static let magic = Array("JBLM".utf8)
    private static let headerSize = 10
    private static let version = 1

    public static func decode(_ data: Data) throws -> LandMask {
        let bytes = [UInt8](data)
        guard bytes.count >= headerSize, bytes.starts(with: magic) else {
            throw LandMaskFileError.notALandMask
        }
        func number(at offset: Int) -> Int {
            Int(bytes[offset]) | Int(bytes[offset + 1]) << 8
        }
        guard number(at: 4) == version else { throw LandMaskFileError.unknownVersion(number(at: 4)) }
        guard let mask = LandMask(columns: number(at: 6), rows: number(at: 8),
                                  bits: Array(bytes.dropFirst(headerSize)))
        else { throw LandMaskFileError.wrongSize }
        return mask
    }
}
