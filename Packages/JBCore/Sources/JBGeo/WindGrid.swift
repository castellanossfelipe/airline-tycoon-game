import Foundation

/// A wind, as the speed it blows to the east and to the north.
public struct Wind: Codable, Equatable, Sendable {
    public var eastKmh: Double
    public var northKmh: Double

    public init(eastKmh: Double, northKmh: Double) {
        self.eastKmh = eastKmh
        self.northKmh = northKmh
    }
}

/// The mean wind of each cell of the world, in equal steps of latitude and longitude (Systems
/// Detail 2.4). For the rules only.
public struct WindGrid: Codable, Equatable, Sendable {
    public let columns: Int
    public let rows: Int
    /// One wind to a cell, row by row from the south, each from 180° west.
    private let cells: [Wind]

    /// Nil unless there is one wind for every cell and each is a number.
    public init?(columns: Int, rows: Int, cells: [Wind]) {
        guard columns > 0, rows > 0, cells.count == columns * rows,
              cells.allSatisfy({ $0.eastKmh.isFinite && $0.northKmh.isFinite })
        else { return nil }
        self.columns = columns
        self.rows = rows
        self.cells = cells
    }

    /// No wind anywhere.
    public static let calm = WindGrid()

    private init() {
        columns = 1
        rows = 1
        cells = [Wind(eastKmh: 0, northKmh: 0)]
    }

    /// The wind of the cell holding the place, with no blending; calm for no place at all.
    public func wind(at place: LatLon) -> Wind {
        guard place.latDeg.isFinite, place.lonDeg.isFinite else { return Wind(eastKmh: 0, northKmh: 0) }
        // The north pole is the far edge of the top row; longitude goes round.
        let row = min(max(Int((place.latDeg + 90) / 180 * Double(rows)), 0), rows - 1)
        let east = Int(((place.lonDeg + 180) / 360 * Double(columns)).rounded(.down))
        let column = (east % columns + columns) % columns
        return cells[row * columns + column]
    }

    /// The speed of the strongest wind anywhere: no tailwind can be more.
    public var strongestKmh: Double {
        cells.map { hypot($0.eastKmh, $0.northKmh) }.max() ?? 0
    }

    /// A decoded grid is held to the same rule as a built one.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        guard let grid = WindGrid(columns: try container.decode(Int.self, forKey: .columns),
                                  rows: try container.decode(Int.self, forKey: .rows),
                                  cells: try container.decode([Wind].self, forKey: .cells))
        else {
            throw DecodingError.dataCorruptedError(
                forKey: .cells, in: container, debugDescription: "not one wind for every cell")
        }
        self = grid
    }
}
