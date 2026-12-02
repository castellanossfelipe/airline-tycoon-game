import Foundation

/// How much the wind helps along a leg, in km/h; a headwind is negative (Systems Detail 2.4).
public enum Tailwind {
    /// Places of a leg the wind is read at.
    static let sampleCount = 20

    /// Flying the great circle from `start` to `end`.
    public static func kmh(from start: LatLon, to end: LatLon, wind: WindGrid) -> Double {
        let a = start.unitVector
        let b = end.unitVector
        return mean(from: a, heading: GreatCircle.direction(from: a, to: b), angle: a.angle(to: b),
                    wind: wind)
    }

    /// Flying `distanceKm` along the great circle that leaves `start` on `bearingDeg` from north.
    public static func kmh(from start: LatLon, bearingDeg: Double, distanceKm: Double,
                           wind: WindGrid) -> Double {
        let bearing = bearingDeg * .pi / 180
        let heading = start.northVector * cos(bearing) + start.eastVector * sin(bearing)
        return mean(from: start.unitVector, heading: heading, angle: distanceKm / Earth.radiusKm,
                    wind: wind)
    }

    /// The mean, over the places at fractions (i + 0.5) / 20, of the wind along the direction of
    /// travel there. 0 for a leg of zero length.
    private static func mean(from a: Vector3, heading: Vector3, angle: Double,
                             wind: WindGrid) -> Double {
        let lengthKm = angle * Earth.radiusKm
        guard lengthKm > GreatCircle.zeroLengthKm, lengthKm.isFinite else { return 0 }
        var total = 0.0
        for i in 0..<sampleCount {
            let turned = angle * (Double(i) + 0.5) / Double(sampleCount)
            let place = LatLon(a * cos(turned) + heading * sin(turned))
            // The direction of travel turns along the way.
            let ahead = heading * cos(turned) - a * sin(turned)
            let air = wind.wind(at: place)
            total += air.eastKmh * ahead.dot(place.eastVector)
                + air.northKmh * ahead.dot(place.northVector)
        }
        return total / Double(sampleCount)
    }
}

/// A leg's tailwind in each direction.
public struct LegTailwind: Codable, Equatable, Sendable {
    public var outKmh: Double
    public var backKmh: Double

    /// The way back meets the same 20 places flown the other way, so it is the opposite.
    public init(from start: LatLon, to end: LatLon, wind: WindGrid) {
        outKmh = Tailwind.kmh(from: start, to: end, wind: wind)
        backKmh = -outKmh
    }
}
