import Foundation
import JBGeo

public struct AirportID: Codable, Equatable, Sendable {
    public init(_ code: String) {}
}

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
    public var place: LatLon { LatLon(latDeg: 0, lonDeg: 0) }
}

public enum AirportsFileError: Error, Equatable, CustomStringConvertible {
    case missingField(String, entry: Int)
    public var description: String { "" }
}

public enum AirportsFile {
    public static func decode(_ data: Data) throws -> [Airport] { [] }
}
