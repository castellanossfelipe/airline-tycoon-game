import Foundation

/// A rectangle on the screen, in points.
public struct ScreenRect: Codable, Equatable, Sendable {
    public var x: Double
    public var y: Double
    public var width: Double
    public var height: Double

    public init(x: Double, y: Double, width: Double, height: Double) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }
}

/// The round face of the globe on the screen.
public struct ScreenDisc: Codable, Equatable, Sendable {
    public var centre: ScreenPoint
    public var radius: Double

    public init(centre: ScreenPoint, radius: Double) {
        self.centre = centre
        self.radius = radius
    }
}

/// Where the handles of a drawn line are and which one a touch takes (Systems Detail 16.3 item 5).
extension RouteDrawing {
    /// Where the end bar sits, or nil if there is no room or the line holds `maxStops` already.
    public static func endBar(tip: ScreenPoint, direction: ScreenPoint, disc: ScreenDisc, card: ScreenRect?,
                              screen: ScreenRect, stopCount: Int, maxStops: Int) -> ScreenPoint? {
        guard stopCount < maxStops else { return nil }
        let length = hypot(direction.x, direction.y)
        guard length > 0 else { return nil }
        return ScreenPoint(x: tip.x + direction.x / length * endBarOffsetPt,
                           y: tip.y + direction.y / length * endBarOffsetPt)
    }
}
