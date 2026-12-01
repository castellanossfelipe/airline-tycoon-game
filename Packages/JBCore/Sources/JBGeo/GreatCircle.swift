import Foundation

/// The shortest path over the sphere between two places.
public enum GreatCircle {
    /// Longest step between two points of an arc. [tune]
    static let maxStepDeg = 1.0

    /// Longest gap between two samples of a leg (Systems Detail 2.1).
    public static let sampleSpacingKm = 25.0

    /// A leg this short or shorter has zero length. One place written two ways, such as 180° east
    /// and west, measures a hair over 0.
    static let zeroLengthKm = 1e-6

    /// Systems Detail 2.1: how many places a leg of this length is sampled at.
    public static func sampleCount(distanceKm: Double) -> Int {
        guard distanceKm > zeroLengthKm else { return 0 }
        return Int((distanceKm / sampleSpacingKm).rounded(.up))
    }

    /// The places a leg is sampled at: sample i of n at fraction (i + 0.5) / n.
    public static func samples(from start: LatLon, to end: LatLon) -> [LatLon] {
        let count = sampleCount(distanceKm: distanceKm(from: start, to: end))
        return (0..<count).map { i in
            place(from: start, to: end, fraction: (Double(i) + 0.5) / Double(count))
        }
    }

    /// Evenly spaced points from `start` to `end`, both included.
    public static func arc(from start: LatLon, to end: LatLon) -> [Vector3] {
        let a = start.unitVector
        let b = end.unitVector
        let total = atan2(a.cross(b).length, a.dot(b))
        if total == 0 { return [a] }
        let count = Int((total / (maxStepDeg * .pi / 180)).rounded(.up))
        // `towards` is the direction at `a`, a quarter turn along the path to `b`.
        let towards = direction(from: a, to: b)
        let middle = (1..<count).map { i in
            let turned = total * Double(i) / Double(count)
            return a * cos(turned) + towards * sin(turned)
        }
        return [a] + middle + [b]
    }

    /// The points of the path between two distances along it from `start`.
    public static func part(from start: LatLon, to end: LatLon, fromKm: Double, toKm: Double) -> [Vector3] {
        let length = distanceKm(from: start, to: end)
        guard length > zeroLengthKm else { return [] }
        return arc(from: place(from: start, to: end, fraction: fromKm / length),
                   to: place(from: start, to: end, fraction: toKm / length))
    }

    /// Systems Detail 2.1.
    public static func distanceKm(from start: LatLon, to end: LatLon) -> Double {
        start.unitVector.angle(to: end.unitVector) * Earth.radiusKm
    }

    /// The place `fraction` of the way along the path: 0 is `start`, 1 is `end`.
    public static func place(from start: LatLon, to end: LatLon, fraction: Double) -> LatLon {
        let a = start.unitVector
        let b = end.unitVector
        let turned = a.angle(to: b) * min(max(fraction, 0), 1)
        if turned == 0 { return start }
        return LatLon(a * cos(turned) + direction(from: a, to: b) * sin(turned))
    }

    /// The heading at `a` of the path to `b`, as a direction along the ground.
    static func direction(from a: Vector3, to b: Vector3) -> Vector3 {
        let across = b - a * a.dot(b)
        if across.length > 1e-9 { return across.normalized }
        // `b` is opposite `a`, so every direction leads there. Head north, or towards x from a pole.
        let north = Vector3(x: 0, y: 0, z: 1)
        let axis = abs(a.z) < 0.9 ? north : Vector3(x: 1, y: 0, z: 0)
        return (axis - a * a.dot(axis)).normalized
    }
}
