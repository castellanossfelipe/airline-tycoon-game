import Foundation
import JBGeo

/// The diversion fields in a grid of 2-degree cells, so that "is any field within an hour of here?"
/// looks only at the cells the circle can touch, not at every field. The same answers as scanning
/// them all.
public struct DiversionFields: Equatable, Sendable {
    private static let cellDeg = 2.0
    private static let rows = 90
    private static let columns = 180
    /// Widens every window so a field exactly on the edge, or off it by rounding, is still looked at.
    private static let windowSlackDeg = 1e-9
    /// A field this much inside or outside the circle, as a dot product, needs no exact distance.
    private static let dotSlack = 1e-9

    /// The fields of cell `c` are `places[starts[c]..<starts[c + 1]]`.
    private let starts: [Int]
    private let places: [LatLon]
    private let vectors: [Vector3]

    public init(_ airports: [Airport]) {
        self.init(places: airports.map(\.place))
    }

    public init(places allPlaces: [LatLon]) {
        let airports = allPlaces
        let cellOf = airports.map { Self.row($0.latDeg) * Self.columns + Self.column($0.lonDeg) }
        var starts = [Int](repeating: 0, count: Self.rows * Self.columns + 1)
        for cell in cellOf { starts[cell + 1] += 1 }
        for cell in 1..<starts.count { starts[cell] += starts[cell - 1] }
        var next = starts
        var places = [LatLon](repeating: LatLon(latDeg: 0, lonDeg: 0), count: airports.count)
        for (place, cell) in zip(airports, cellOf) {
            places[next[cell]] = place
            next[cell] += 1
        }
        self.starts = starts
        self.places = places
        self.vectors = places.map(\.unitVector)
    }

    /// How many places the index holds.
    public var count: Int { places.count }

    private static func row(_ latDeg: Double) -> Int {
        min(max(Int(((latDeg + 90) / cellDeg).rounded(.down)), 0), rows - 1)
    }

    private static func column(_ lonDeg: Double) -> Int {
        let raw = Int(((lonDeg + 180) / cellDeg).rounded(.down))
        return (raw % columns + columns) % columns
    }

    /// The cells a circle of this radius around the place can touch: rows, then the columns from
    /// `first` (wrapping round the globe), `count` of them.
    private func window(_ radiusKm: Double, of place: LatLon) -> (rows: ClosedRange<Int>, first: Int, count: Int) {
        let radiusDeg = radiusKm / Earth.radiusKm * 180 / .pi + Self.windowSlackDeg
        let rows = Self.row(place.latDeg - radiusDeg)...Self.row(place.latDeg + radiusDeg)
        // A circle that holds a pole reaches every longitude; elsewhere it spans this much of it.
        // (When the circle holds a pole, the ratio is 1 or more, and so is not below 1.)
        var lonSpanDeg = 180.0
        let ratio = sin(radiusDeg * .pi / 180) / cos(place.latDeg * .pi / 180)
        if ratio < 1 { lonSpanDeg = min(180, asin(ratio) * 180 / .pi + Self.windowSlackDeg) }
        let first = Int(((place.lonDeg - lonSpanDeg + 180) / Self.cellDeg).rounded(.down))
        let last = Int(((place.lonDeg + lonSpanDeg + 180) / Self.cellDeg).rounded(.down))
        return (rows, first, min(last - first + 1, Self.columns))
    }

    /// Whether a point (its unit vector `here`) is within `radiusKm` of a field's place (its unit
    /// vector `there`). The dot product settles all but the fields right on the edge; the exact
    /// distance, from the point's place made only then, settles those.
    public static func within(_ radiusKm: Double, cosRadius: Double, here: Vector3, there: Vector3,
                       place: @autoclosure () -> LatLon, fieldPlace: LatLon) -> Bool {
        let dot = here.x * there.x + here.y * there.y + here.z * there.z
        if dot >= cosRadius + dotSlack { return true }
        if dot < cosRadius - dotSlack { return false }
        return GreatCircle.distanceKm(from: place(), to: fieldPlace) <= radiusKm
    }

    private func isWithin(_ index: Int, of place: @autoclosure () -> LatLon, at here: Vector3,
                          radiusKm: Double, cosRadius: Double) -> Bool {
        Self.within(radiusKm, cosRadius: cosRadius, here: here, there: vectors[index], place: place(),
                    fieldPlace: places[index])
    }

    /// Whether some field is within `radiusKm` of the place (inclusive).
    public func anyWithin(_ radiusKm: Double, of place: LatLon) -> Bool {
        let window = window(radiusKm, of: place)
        let here = place.unitVector
        let cosRadius = cos(radiusKm / Earth.radiusKm)
        for row in window.rows {
            for step in 0..<window.count {
                let cell = row * Self.columns + ((window.first + step) % Self.columns + Self.columns) % Self.columns
                for index in starts[cell]..<starts[cell + 1]
                where isWithin(index, of: place, at: here, radiusKm: radiusKm, cosRadius: cosRadius) {
                    return true
                }
            }
        }
        return false
    }

    /// Every field that might be within `radiusKm` of the place: a superset, cheap to find.
    public func candidates(within radiusKm: Double, of place: LatLon) -> [Int] {
        let window = window(radiusKm, of: place)
        var found: [Int] = []
        for row in window.rows {
            for step in 0..<window.count {
                let cell = row * Self.columns + ((window.first + step) % Self.columns + Self.columns) % Self.columns
                found.append(contentsOf: starts[cell]..<starts[cell + 1])
            }
        }
        return found
    }

    /// The distance to the nearest place, looked for in rings that double from `startKm`.
    public func nearestKm(of place: LatLon, startingAtKm startKm: Double) -> Double? {
        guard !places.isEmpty else { return nil }
        var radius = max(startKm, 1)
        while true {
            let found = candidates(within: radius, of: place).map { GreatCircle.distanceKm(from: place, to: places[$0]) }
            if let nearest = found.min(), nearest <= radius { return nearest }
            if radius > Earth.radiusKm * .pi { return found.min() }
            radius *= 2
        }
    }

    /// Whether the point is within `radiusKm` of one of these fields. Its place is made only if a
    /// field is too close to the edge for the dot product to settle.
    public func anyWithin(_ radiusKm: Double, of place: @autoclosure () -> LatLon, at here: Vector3,
                   among candidates: [Int], cosRadius: Double) -> Bool {
        for index in candidates
        where isWithin(index, of: place(), at: here, radiusKm: radiusKm, cosRadius: cosRadius) {
            return true
        }
        return false
    }
}
