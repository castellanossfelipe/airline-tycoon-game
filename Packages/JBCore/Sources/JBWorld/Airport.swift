import Foundation
import JBGeo

/// An airport's ICAO code. Saves store it, so it never changes.
public struct AirportID: Codable, Hashable, Sendable {
    public let code: String

    public init(_ code: String) {
        self.code = code
    }

    public init(from decoder: any Decoder) throws {
        code = try decoder.singleValueContainer().decode(String.self)
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(code)
    }
}

/// A role tag, by its letter (Airports doc, "Role tags").
public enum AirportTag: String, Codable, Sendable {
    case s = "S", h = "H", x = "X", g = "G", i = "I", b = "B", r = "R", w = "W"
}

public struct Airport: Codable, Equatable, Sendable {
    public var id: AirportID
    public var city: String
    public var name: String
    public var tags: [AirportTag]
    public var latDeg: Double
    public var lonDeg: Double
    public var elevationFt: Int

    public init(id: AirportID, city: String, name: String, tags: [AirportTag], latDeg: Double, lonDeg: Double,
                elevationFt: Int) {
        self.id = id
        self.city = city
        self.name = name
        self.tags = tags
        self.latDeg = latDeg
        self.lonDeg = lonDeg
        self.elevationFt = elevationFt
    }

    public var place: LatLon { LatLon(latDeg: latDeg, lonDeg: lonDeg) }
}

public enum AirportsFileError: Error, Equatable, Sendable, CustomStringConvertible {
    /// `entry` counts from 0 in the file's array.
    case missingField(String, entry: Int)

    public var description: String {
        switch self {
        case let .missingField(field, entry): "airports.json: entry \(entry) has no \"\(field)\""
        }
    }
}

/// `airports.json`, as `tools/build_world.py` writes it. The shell reads the bytes.
public enum AirportsFile {
    public static func decode(_ data: Data) throws -> [Airport] {
        do {
            return try JSONDecoder().decode([Airport].self, from: data)
        } catch let error as DecodingError {
            throw missingField(in: error) ?? error
        }
    }

    /// A field that is absent, or there as null.
    private static func missingField(in error: DecodingError) -> (any Error)? {
        let path: [any CodingKey]
        switch error {
        case let .keyNotFound(key, context): path = context.codingPath + [key]
        case let .valueNotFound(_, context): path = context.codingPath
        default: return nil
        }
        // The path is the entry's place in the array, then the field.
        guard path.count == 2, let entry = path[0].intValue else { return nil }
        return AirportsFileError.missingField(path[1].stringValue, entry: entry)
    }
}
