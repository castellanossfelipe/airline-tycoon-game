/// A point in the unit disc: x right, y up. Depth is positive on the near side.
public struct ProjectedPoint: Codable, Equatable, Sendable {
    public var x: Double
    public var y: Double
    public var depth: Double

    public init(x: Double, y: Double, depth: Double) {
        self.x = x
        self.y = y
        self.depth = depth
    }
}

/// The globe seen from far away, looking straight down at `centre`, north up.
public struct OrthographicProjection: Codable, Equatable, Sendable {
    public var centre: LatLon

    public init(centre: LatLon) {
        self.centre = centre
    }

    public func project(_ point: LatLon) -> ProjectedPoint {
        project(point.unitVector)
    }

    public func project(_ v: Vector3) -> ProjectedPoint {
        // The view's three axes, in globe coordinates: right, up and towards the viewer.
        ProjectedPoint(x: v.dot(centre.eastVector), y: v.dot(centre.northVector), depth: v.dot(centre.unitVector))
    }
}

/// The view's three axes in globe coordinates, worked out once to project many points: the same
/// projection as `OrthographicProjection`, without the trigonometry for each point.
public struct OrthographicAxes: Codable, Equatable, Sendable {
    public let right: Vector3
    public let up: Vector3
    public let towards: Vector3

    public init(centre: LatLon) {
        right = centre.eastVector
        up = centre.northVector
        towards = centre.unitVector
    }

    public func project(_ v: Vector3) -> ProjectedPoint {
        ProjectedPoint(x: v.dot(right), y: v.dot(up), depth: v.dot(towards))
    }
}

extension OrthographicProjection {
    public var axes: OrthographicAxes { OrthographicAxes(centre: centre) }
}
