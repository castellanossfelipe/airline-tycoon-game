import Foundation
import JBGeo

/// A large or medium landplane airport that is never drawn, named or picked. It only counts as a
/// place to divert to in the 60-minute band.
public struct DiversionField: Codable, Equatable, Sendable {
    public var id: String
    public var latDeg: Double
    public var lonDeg: Double

    public init(id: String, latDeg: Double, lonDeg: Double) {
        self.id = id
        self.latDeg = latDeg
        self.lonDeg = lonDeg
    }

    public var place: LatLon { LatLon(latDeg: latDeg, lonDeg: lonDeg) }
}

/// `diversion_fields.json`, as `tools/build_world.py` writes it.
public enum DiversionFieldsFile {
    public static func decode(_ data: Data) throws -> [DiversionField] {
        do {
            return try JSONDecoder().decode([DiversionField].self, from: data)
        } catch let error as DecodingError {
            if case let .keyNotFound(key, context) = error, context.codingPath.count == 1,
               let entry = context.codingPath[0].intValue {
                throw AirportsFileError.missingField(key.stringValue, entry: entry)
            }
            throw error
        }
    }
}
