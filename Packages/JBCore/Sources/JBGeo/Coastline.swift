import Foundation

/// A point of the coast and the lowest level of detail that draws it.
public struct CoastlinePoint: Codable, Equatable, Sendable {
    public var place: LatLon
    public var level: Int

    public init(_ place: LatLon, level: Int) {
        self.place = place
        self.level = level
    }
}

/// A short run of coast, ready to draw: its points at each level as unit vectors, worked out once,
/// and a circle on the globe that holds them all (Systems Detail 16.6).
public struct CoastlineChunk: Codable, Equatable, Sendable {
    /// Levels 0, 1 and 2.
    static let levelCount = 3

    private let pointsByLevel: [[Vector3]]
    public let middle: Vector3
    /// The angle from `middle` to the farthest point, in radians.
    public let radius: Double

    public init(_ points: [CoastlinePoint]) {
        let vectors = points.map { (vector: $0.place.unitVector, level: $0.level) }
        pointsByLevel = (0..<Self.levelCount).map { level in
            vectors.filter { $0.level <= level }.map(\.vector)
        }
        let middle = vectors.reduce(Vector3(x: 0, y: 0, z: 0)) { $0 + $1.vector }.normalized
        self.middle = middle
        radius = vectors.map { middle.angle(to: $0.vector) }.max() ?? 0
    }

    /// The points this level draws: its own and those of the coarser levels.
    public func points(atLevel level: Int) -> [Vector3] {
        pointsByLevel[min(max(level, 0), Self.levelCount - 1)]
    }

    /// Whether the circle can show: some of it is on the near side, and its middle, projected, is
    /// no farther from the screen than the circle's straight-line radius. Projecting never pulls
    /// two places farther apart, so nothing visible is missed.
    /// The build's point budget counts by this same rule (`tools/tests/test_coastlines.py`).
    func canTouchScreen(_ axes: OrthographicAxes, viewport: GlobeViewport, zoom: Double) -> Bool {
        guard axes.towards.angle(to: middle) <= .pi / 2 + radius else { return false }
        let globeRadius = viewport.globeRadius * zoom
        let projected = axes.project(middle)
        let beyondX = max(abs(projected.x * globeRadius) - viewport.width / 2, 0)
        let beyondY = max(abs(projected.y * globeRadius) - viewport.height / 2, 0)
        return hypot(beyondX, beyondY) <= globeRadius * 2 * sin(radius / 2)
    }
}

/// The whole coast, in chunks, with the zoom each level of detail starts at.
public struct Coastline: Codable, Equatable, Sendable {
    public var minZooms: [Double]
    public var chunks: [CoastlineChunk]

    public init(minZooms: [Double], chunks: [CoastlineChunk]) {
        self.minZooms = minZooms
        self.chunks = chunks
    }

    /// The finest level that has started by this zoom.
    public func level(forZoom zoom: Double) -> Int {
        minZooms.lastIndex { $0 <= zoom } ?? 0
    }

    /// The lines to draw for this view: the level for the zoom, and only the chunks that can show.
    public func visibleLines(camera: GlobeCamera, viewport: GlobeViewport) -> [[Vector3]] {
        let level = level(forZoom: camera.zoom)
        let axes = OrthographicProjection(centre: camera.centre).axes
        return chunks.compactMap { chunk in
            let points = chunk.points(atLevel: level)
            guard !points.isEmpty, chunk.canTouchScreen(axes, viewport: viewport, zoom: camera.zoom)
            else { return nil }
            return points
        }
    }
}

/// `coastlines.json`, as `tools/build_coastlines.py` writes it. The shell reads the bytes.
public struct CoastlineFile: Decodable, Sendable {
    public let coastline: Coastline

    private struct Level: Decodable {
        var minZoom: Double
    }

    private enum CodingKeys: String, CodingKey {
        case levels, lines
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let levels = try container.decode([Level].self, forKey: .levels)
        let lines = try container.decode([[[Double]]].self, forKey: .lines)
        let chunks = try lines.map { line in
            CoastlineChunk(try line.map { point in
                // Each point is [lon, lat, level].
                guard point.count == 3 else {
                    throw DecodingError.dataCorruptedError(
                        forKey: .lines, in: container, debugDescription: "a point is not [lon, lat, level]")
                }
                return CoastlinePoint(LatLon(latDeg: point[1], lonDeg: point[0]), level: Int(point[2]))
            })
        }
        coastline = Coastline(minZooms: levels.map(\.minZoom), chunks: chunks)
    }
}
