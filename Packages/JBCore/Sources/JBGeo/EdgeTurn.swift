import Foundation

/// While a route is being drawn, a finger near the globe's rim or the screen edge turns the globe
/// toward it (Systems Detail 16.1 item 9).
public enum EdgeTurn {
    /// How far in from the rim or the edge the turning begins. [tune]
    static let zonePt = 44.0
    /// The turn at the rim or the edge and beyond it. [tune]
    static let fastestDegPerSecond = 60.0

    /// 0 at the zone's inner edge, growing evenly to the fastest at the rim or the screen edge.
    public static func degreesPerSecond(finger: ScreenPoint, zoom: Double, viewport: GlobeViewport) -> Double {
        let fromMiddle = hypot(finger.x - viewport.width / 2, finger.y - viewport.height / 2)
        let toRim = viewport.globeRadius * zoom - fromMiddle
        let toEdge = min(finger.x, viewport.width - finger.x, finger.y, viewport.height - finger.y)
        return fastestDegPerSecond * min(max((zonePt - min(toRim, toEdge)) / zonePt, 0), 1)
    }

    /// Turns the camera for `seconds` of the finger being there. Latitude stops at the poles.
    public static func turn(_ camera: inout GlobeCamera, finger: ScreenPoint, in viewport: GlobeViewport,
                            seconds: Double) {
        let rate = degreesPerSecond(finger: finger, zoom: camera.zoom, viewport: viewport)
        let dx = finger.x - viewport.width / 2
        // The screen's y points down.
        let dy = viewport.height / 2 - finger.y
        let distance = hypot(dx, dy)
        guard seconds > 0, seconds.isFinite, rate > 0, distance > 0 else { return }
        camera.move(latDeg: rate * seconds * dy / distance, lonDeg: rate * seconds * dx / distance)
    }
}
