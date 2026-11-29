import Foundation
import JBGeo

public enum LandMaskFileError: Error, Equatable, Sendable {
    case notALandMask
    case unknownVersion(Int)
    case wrongSize
}

public enum LandMaskFile {
    public static func decode(_ data: Data) throws -> LandMask {
        throw LandMaskFileError.notALandMask
    }
}
