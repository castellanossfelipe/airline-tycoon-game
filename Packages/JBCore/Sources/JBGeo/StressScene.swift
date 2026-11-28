import Foundation

/// What gate G0's stress scene puts on the globe. Temporary: goes away at S0.4.
public enum StressScene {
    public struct Arc: Codable, Equatable, Sendable {
        public var from: LatLon
        public var to: LatLon

        public init(from: LatLon, to: LatLon) {
            self.from = from
            self.to = to
        }
    }

    public static let arcs: [Arc] = []

    private static let columns = 5
    private static let rows = 8

    /// Places for the labels of one view, worked out once when it is chosen, so that they then turn
    /// with the globe: a grid over the part of the screen the globe fills, each place nudged off it.
    public static func labelPlaces(for camera: GlobeCamera, in viewport: GlobeViewport) -> [LatLon] {
        // Kept in from the screen's sides, so a sway does not carry many off it, and inside the
        // globe: the corners are 0.96 of its radius out.
        let radius = viewport.globeRadius * camera.zoom
        let halfWidth = min(viewport.width / 2 - 40, radius * 0.6)
        let halfHeight = min(viewport.height / 2 - 40, radius * 0.75)
        let cellWidth = halfWidth * 2 / Double(columns)
        let cellHeight = halfHeight * 2 / Double(rows)

        return (0..<columns * rows).compactMap { index in
            let column = Double(index % columns)
            let row = Double(index / columns)
            // The nudge is up to a quarter of a cell, and the same every time.
            let x = -halfWidth + cellWidth * (column + 0.5 + 0.25 * sin(Double(index) * 2.4))
            let y = -halfHeight + cellHeight * (row + 0.5 + 0.25 * cos(Double(index) * 3.7))
            return camera.place(at: ScreenPoint(x: viewport.width / 2 + x, y: viewport.height / 2 + y),
                                in: viewport)
        }
    }
}
