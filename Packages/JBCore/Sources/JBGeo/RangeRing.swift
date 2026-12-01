import Foundation

/// The places a given distance from a centre.
public enum RangeRing {
    /// Bearing between two points of a ring. [tune]
    static let bearingStepDeg = 2.0

    /// Bearing between two distances of a wind-shaped ring (Systems Detail 4.4).
    static let windBearingStepDeg = 5.0
    /// Halvings of the bisection (Systems Detail 4.4).
    static let bisectionSteps = 40

    /// Systems Detail 4.4: how far the range reaches on each of 72 bearings, clockwise from north.
    ///
    /// A distance d is where `stillAirRangeKm x (cruiseKmh + tailwind of d km) / cruiseKmh` runs
    /// out. The wind steps at each cell edge, so that may equal d nowhere; the result is then a
    /// distance the range still reaches, with the range run out 1 m further. All 0 without a range
    /// and a speed.
    public static func windDistancesKm(around centre: LatLon, stillAirRangeKm range: Double,
                                       cruiseKmh cruise: Double, wind: WindGrid) -> [Double] {
        let bearings = stride(from: 0.0, to: 360, by: windBearingStepDeg)
        // The search starts between 0 and the range stretched by the strongest wind of the grid.
        let longest = range * (cruise + wind.strongestKmh) / cruise
        guard range > 0, cruise > 0, longest.isFinite else { return bearings.map { _ in 0 } }
        return bearings.map { bearing in
            var reached = 0.0, beyond = longest
            for _ in 0..<bisectionSteps {
                let middle = (reached + beyond) / 2
                let tailwind = Tailwind.kmh(
                    from: centre, bearingDeg: bearing, distanceKm: middle, wind: wind)
                if range * (cruise + tailwind) / cruise >= middle {
                    reached = middle
                } else {
                    beyond = middle
                }
            }
            // A leg of no length meets no wind, so a headwind of the cruise speed or more still
            // "reaches" that far, which is nowhere.
            return reached > GreatCircle.zeroLengthKm ? reached : 0
        }
    }

    /// The points of a wind-shaped ring: `distancesKm[i]` from `centre` on the bearing of that
    /// index, closed on itself. Nothing for no distances.
    public static func points(around centre: LatLon, distancesKm: [Double]) -> [Vector3] {
        let north = centre.northVector
        let east = centre.eastVector
        let middle = centre.unitVector
        let points = distancesKm.enumerated().map { index, distanceKm in
            let bearing = Double(index) * windBearingStepDeg * .pi / 180
            let heading = north * cos(bearing) + east * sin(bearing)
            let angle = distanceKm / Earth.radiusKm
            return middle * cos(angle) + heading * sin(angle)
        }
        return points + points.prefix(1)
    }

    /// The ground radius of a ring that looks `screenPt` points in radius at the middle of the
    /// screen at this zoom.
    public static func radiusKm(screenPt: Double, zoom: Double, viewport: GlobeViewport) -> Double {
        screenPt / (viewport.globeRadius * zoom) * Earth.radiusKm
    }

    /// Points clockwise from due north of `centre`.
    public static func points(around centre: LatLon, radiusKm: Double) -> [Vector3] {
        if radiusKm <= 0 { return [centre.unitVector] }
        let north = centre.northVector
        let east = centre.eastVector
        let middle = centre.unitVector
        let angle = min(radiusKm / Earth.radiusKm, .pi)
        let points = stride(from: 0.0, to: 360, by: bearingStepDeg).map { bearingDeg in
            let bearing = bearingDeg * .pi / 180
            let heading = north * cos(bearing) + east * sin(bearing)
            return middle * cos(angle) + heading * sin(angle)
        }
        // Repeat the first point, not bearing 360, so the ends match exactly.
        return points + points.prefix(1)
    }
}
