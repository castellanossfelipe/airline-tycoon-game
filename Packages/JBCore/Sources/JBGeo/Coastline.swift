import Foundation

/// A point of the coast and the zoom it first appears at.
public struct CoastlinePoint: Codable, Equatable, Sendable {
    public var place: LatLon
    public var appearZoom: Double

    public init(_ place: LatLon, appearZoom: Double) {
        self.place = place
        self.appearZoom = appearZoom
    }
}

/// A short run of coast, ready to draw: its points as unit vectors, worked out once, the zoom each
/// appears at, and a circle on the globe that holds them all.
public struct CoastlineChunk: Codable, Equatable, Sendable {
    private let vectors: [Vector3]
    private let zooms: [Double]
    /// The zoom the chunk's island appears at: its earliest point's. Below the fade, nothing of it
    /// is drawn.
    public let appearZoom: Double
    /// From this zoom every point is drawn.
    private let fullZoom: Double
    public let middle: Vector3
    /// The angle from `middle` to the farthest point, in radians.
    public let radius: Double

    public init(_ points: [CoastlinePoint]) {
        let vectors = points.map(\.place.unitVector)
        self.vectors = vectors
        zooms = points.map(\.appearZoom)
        appearZoom = zooms.min() ?? .infinity
        fullZoom = zooms.max() ?? .infinity
        let middle = vectors.reduce(Vector3(x: 0, y: 0, z: 0), +).normalized
        self.middle = middle
        radius = vectors.map { middle.angle(to: $0) }.max() ?? 0
    }

    /// The points drawn at this zoom: those that have appeared. An island still fading in has the
    /// points it will appear with, so it is never drawn with fewer.
    public func points(atZoom zoom: Double) -> [Vector3] {
        let upTo = max(zoom, appearZoom)
        // The whole chunk is handed over as it is, without a copy.
        guard upTo < fullZoom else { return vectors }
        return vectors.indices.filter { zooms[$0] <= upTo }.map { vectors[$0] }
    }

    /// From 0 to 1 over a factor of `fadeFactor` in zoom, ending where the island appears.
    public func opacity(atZoom zoom: Double, fadeFactor: Double) -> Double {
        if zoom >= appearZoom { return 1 }
        if zoom * fadeFactor <= appearZoom { return 0 }
        return log(zoom * fadeFactor / appearZoom) / log(fadeFactor)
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

/// What to draw of one chunk.
public struct CoastlineLine: Codable, Equatable, Sendable {
    public var points: [Vector3]
    /// Below 1 only while its island fades in.
    public var opacity: Double

    public init(points: [Vector3], opacity: Double) {
        self.points = points
        self.opacity = opacity
    }
}

/// The whole coast, in chunks, with the factor of zoom an island fades in over.
public struct Coastline: Codable, Equatable, Sendable {
    public var fadeFactor: Double
    public var chunks: [CoastlineChunk]

    public init(fadeFactor: Double, chunks: [CoastlineChunk]) {
        self.fadeFactor = fadeFactor
        self.chunks = chunks
    }

    /// The lines to draw for this view: of each chunk that has appeared and can show, the points
    /// that have appeared.
    public func visibleLines(camera: GlobeCamera, viewport: GlobeViewport) -> [CoastlineLine] {
        let axes = OrthographicProjection(centre: camera.centre).axes
        return chunks.compactMap { chunk in
            // The cheap question first: most chunks of a wide view have nothing to draw yet.
            let opacity = chunk.opacity(atZoom: camera.zoom, fadeFactor: fadeFactor)
            guard opacity > 0, chunk.canTouchScreen(axes, viewport: viewport, zoom: camera.zoom)
            else { return nil }
            return CoastlineLine(points: chunk.points(atZoom: camera.zoom), opacity: opacity)
        }
    }
}

/// `coastlines.json`, as `tools/build_coastlines.py` writes it. The shell reads the bytes.
public struct CoastlineFile: Decodable, Sendable {
    public let coastline: Coastline

    private struct Detail: Decodable {
        var fullZoom: Double
        var zoomSteps: Int
        var fadeFactor: Double
    }

    private enum CodingKeys: String, CodingKey {
        case detail, lines
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let detail = try container.decode(Detail.self, forKey: .detail)
        let lines = try container.decode([[[Double]]].self, forKey: .lines)
        // A point's third value counts steps down from the full zoom to zoom 1, in equal ratios.
        let zooms = (0...max(detail.zoomSteps, 1)).map { step in
            pow(detail.fullZoom, Double(detail.zoomSteps - step) / Double(max(detail.zoomSteps, 1)))
        }
        let chunks = try lines.map { line in
            CoastlineChunk(try line.map { point in
                // Each point is [lon, lat, step].
                guard point.count == 3, let zoom = Int(exactly: point[2]).flatMap({ step in
                    zooms.indices.contains(step) ? zooms[step] : nil
                }) else {
                    throw DecodingError.dataCorruptedError(
                        forKey: .lines, in: container, debugDescription: "a point is not [lon, lat, step]")
                }
                return CoastlinePoint(LatLon(latDeg: point[1], lonDeg: point[0]), appearZoom: zoom)
            })
        }
        coastline = Coastline(fadeFactor: detail.fadeFactor, chunks: chunks)
    }
}
