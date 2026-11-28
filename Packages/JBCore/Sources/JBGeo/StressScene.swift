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

    /// New York to London first; then arcs over the antimeridian, near a pole and over 10,000 km,
    /// with several through the places the views look at.
    public static let arcs: [Arc] = {
        func place(_ latDeg: Double, _ lonDeg: Double) -> LatLon { LatLon(latDeg: latDeg, lonDeg: lonDeg) }
        let newYork = place(40.71, -74.01), london = place(51.51, -0.13), oslo = place(59.91, 10.75)
        let reykjavik = place(64.15, -21.94), tokyo = place(35.68, 139.69), sydney = place(-33.87, 151.21)
        let anchorage = place(61.22, -149.9), honolulu = place(21.31, -157.86), cairo = place(30.04, 31.24)
        let johannesburg = place(-26.2, 28.05), buenosAires = place(-34.6, -58.38), moscow = place(55.76, 37.62)
        let losAngeles = place(34.05, -118.24), bombay = place(19.08, 72.88), auckland = place(-36.85, 174.76)
        let pairs = [
            (newYork, london), (newYork, oslo), (newYork, reykjavik), (newYork, buenosAires),
            (newYork, losAngeles), (newYork, tokyo), (newYork, johannesburg),
            (london, johannesburg), (london, sydney), (london, bombay),
            (oslo, anchorage), (oslo, tokyo), (oslo, cairo), (reykjavik, moscow),
            (tokyo, honolulu), (sydney, honolulu), (auckland, losAngeles),
            (anchorage, tokyo), (cairo, bombay), (buenosAires, auckland),
        ]
        return pairs.map { Arc(from: $0.0, to: $0.1) }
    }()

    private static let columns = 5
    private static let rows = 8

    /// Every label place of one view. At zoom 1 the globe turns right round, so a second copy of
    /// the grid sits half way round it: 80 places, of which at least 55 are seen at any moment.
    public static func sceneLabelPlaces(for camera: GlobeCamera, in viewport: GlobeViewport) -> [LatLon] {
        let places = labelPlaces(for: camera, in: viewport)
        guard camera.zoom == 1 else { return places }
        return places + places.map {
            LatLon(latDeg: $0.latDeg, lonDeg: remainder($0.lonDeg + 180, 360))
        }
    }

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
