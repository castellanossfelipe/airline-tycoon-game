/// An ocean, by its value in the ocean map (Systems Detail 2.2).
public enum Ocean: UInt8, Codable, Equatable, Sendable, CaseIterable {
    case atlantic = 1, pacific, indian, arctic, southern
}

/// Which ocean each cell of the world belongs to, in equal steps of latitude and longitude. For the
/// rules only.
public struct OceanMap: Codable, Equatable, Sendable {
    public let columns: Int
    public let rows: Int
    /// One value to a cell, row by row from the south, each from 180° west: an `Ocean`, or 0 for
    /// none.
    private let cells: [UInt8]

    /// Nil unless there is one value for every cell and each is an ocean or none.
    public init?(columns: Int, rows: Int, cells: [UInt8]) {
        guard columns > 0, rows > 0, cells.count == columns * rows,
              cells.allSatisfy({ $0 == 0 || Ocean(rawValue: $0) != nil })
        else { return nil }
        self.columns = columns
        self.rows = rows
        self.cells = cells
    }

    /// A decoded map is held to the same rule as a built one.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        guard let map = OceanMap(columns: try container.decode(Int.self, forKey: .columns),
                                 rows: try container.decode(Int.self, forKey: .rows),
                                 cells: try container.decode([UInt8].self, forKey: .cells))
        else {
            throw DecodingError.dataCorruptedError(
                forKey: .cells, in: container, debugDescription: "not one ocean for every cell")
        }
        self = map
    }

    /// The ocean of the cell holding the place, or nil for none.
    public func ocean(at place: LatLon) -> Ocean? {
        guard place.latDeg.isFinite, place.lonDeg.isFinite else { return nil }
        // The north pole is the far edge of the top row; longitude goes round.
        let row = min(max(Int((place.latDeg + 90) / 180 * Double(rows)), 0), rows - 1)
        let east = Int(((place.lonDeg + 180) / 360 * Double(columns)).rounded(.down))
        let column = (east % columns + columns) % columns
        return Ocean(rawValue: cells[row * columns + column])
    }
}
