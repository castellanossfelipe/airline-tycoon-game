/// Which cells of the world are land (Systems Detail 2.2), in equal steps of latitude and longitude.
/// For the rules only; the globe draws the coastline.
public struct LandMask: Codable, Equatable, Sendable {
    public let columns: Int
    public let rows: Int
    /// One bit to a cell, row by row from the south, each from 180° west, the lowest bit of a byte
    /// first.
    private let bits: [UInt8]

    /// Nil unless there is one bit for every cell, with at most a byte's spare ones.
    public init?(columns: Int, rows: Int, bits: [UInt8]) {
        guard columns > 0, rows > 0, bits.count == (columns * rows + 7) / 8 else { return nil }
        self.columns = columns
        self.rows = rows
        self.bits = bits
    }

    /// A decoded mask is held to the same rule as a built one.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        guard let mask = LandMask(columns: try container.decode(Int.self, forKey: .columns),
                                  rows: try container.decode(Int.self, forKey: .rows),
                                  bits: try container.decode([UInt8].self, forKey: .bits))
        else {
            throw DecodingError.dataCorruptedError(
                forKey: .bits, in: container, debugDescription: "not one bit for every cell")
        }
        self = mask
    }

    /// Whether the cell holding the place is land.
    public func isLand(_ place: LatLon) -> Bool {
        guard place.latDeg.isFinite, place.lonDeg.isFinite else { return false }
        // The north pole is the far edge of the top row; longitude goes round.
        let row = min(max(Int((place.latDeg + 90) / 180 * Double(rows)), 0), rows - 1)
        let east = Int(((place.lonDeg + 180) / 360 * Double(columns)).rounded(.down))
        let column = (east % columns + columns) % columns
        let index = row * columns + column
        return bits[index / 8] >> (index % 8) & 1 == 1
    }
}
