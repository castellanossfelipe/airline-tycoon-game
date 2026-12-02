import Foundation
import JBGeo
import JBWorld

/// The diversion fields in a grid of 2-degree cells, so that "is any field within an hour of here?"
/// looks only at the cells the circle can touch, not at every field. The same answers as scanning
/// them all.
public struct DiversionFields: Sendable {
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
        let cellOf = airports.map { Self.row($0.latDeg) * Self.columns + Self.column($0.lonDeg) }
        var starts = [Int](repeating: 0, count: Self.rows * Self.columns + 1)
        for cell in cellOf { starts[cell + 1] += 1 }
        for cell in 1..<starts.count { starts[cell] += starts[cell - 1] }
        var next = starts
        var places = [LatLon](repeating: LatLon(latDeg: 0, lonDeg: 0), count: airports.count)
        for (airport, cell) in zip(airports, cellOf) {
            places[next[cell]] = airport.place
            next[cell] += 1
        }
        self.starts = starts
        self.places = places
        self.vectors = places.map(\.unitVector)
    }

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
    static func within(_ radiusKm: Double, cosRadius: Double, here: Vector3, there: Vector3,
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
    func candidates(within radiusKm: Double, of place: LatLon) -> [Int] {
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

    /// Whether the point is within `radiusKm` of one of these fields. Its place is made only if a
    /// field is too close to the edge for the dot product to settle.
    func anyWithin(_ radiusKm: Double, of place: @autoclosure () -> LatLon, at here: Vector3,
                   among candidates: [Int], cosRadius: Double) -> Bool {
        for index in candidates
        where isWithin(index, of: place(), at: here, radiusKm: radiusKm, cosRadius: cosRadius) {
            return true
        }
        return false
    }
}

extension BandRules {
    /// Whether the leg keeps inside the band: the answer of `check(...)` having no stretch, found
    /// the fast way, stopping at the first sample out of the band.
    public static func holds(from: Airport, to: Airport, cruiseKmh: Double, engines: Int,
                             fields: DiversionFields) -> Bool {
        guard engines == 2, cruiseKmh > 0 else { return true }
        let sampler = LegSampler(from: from.place, to: to.place)
        // A leg that is no longer than two bands has every sample within a band of one end.
        if sampler.lengthKm / 2 < cruiseKmh - 1e-6 { return true }
        // Only the fields within a band of some point of the leg matter: those within half the
        // leg and a band of its middle. Found once, not once per sample.
        let middle = sampler.sample(sampler.count / 2)
        let nearby = fields.candidates(within: sampler.lengthKm / 2 + cruiseKmh, of: middle)
        let cosRadius = cos(cruiseKmh / Earth.radiusKm)
        let fromVector = from.place.unitVector
        let toVector = to.place.unitVector
        // Made one at a time from the middle outward: a leg breaks the band mostly in its middle,
        // and the first sample out ends the check.
        let count = sampler.count
        for step in 0..<(2 * count) {
            let index = count / 2 + (step.isMultiple(of: 2) ? step / 2 : -(step + 1) / 2)
            guard (0..<count).contains(index) else { continue }
            let here = sampler.vector(index)
            let sample = { sampler.sample(index) }
            let covered = DiversionFields.within(cruiseKmh, cosRadius: cosRadius, here: here, there: fromVector,
                                                 place: sample(), fieldPlace: from.place)
                || DiversionFields.within(cruiseKmh, cosRadius: cosRadius, here: here, there: toVector,
                                          place: sample(), fieldPlace: to.place)
                || fields.anyWithin(cruiseKmh, of: sample(), at: here, among: nearby, cosRadius: cosRadius)
            if !covered { return false }
        }
        return true
    }
}
