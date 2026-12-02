import Foundation
import JBGeo
import JBWorld

/// The diversion fields sorted by latitude, so a question like "is any field within an hour of
/// here?" looks only at the fields in a band of latitude (the distance between two places is never
/// less than their difference in latitude times the Earth's radius). The same answers as scanning
/// every field.
public struct DiversionFields: Sendable {
    private struct Entry: Sendable {
        var latDeg: Double
        var place: LatLon
    }
    private let entries: [Entry]

    public init(_ airports: [Airport]) {
        entries = airports.map { Entry(latDeg: $0.latDeg, place: $0.place) }
            .sorted { $0.latDeg < $1.latDeg }
    }

    /// Whether some field is within `radiusKm` of the place (inclusive).
    func anyWithin(_ radiusKm: Double, of place: LatLon) -> Bool {
        let windowDeg = radiusKm / Earth.radiusKm * 180 / .pi
        var low = 0
        var high = entries.count
        let from = place.latDeg - windowDeg
        while low < high {  // first entry at or above the window
            let middle = (low + high) / 2
            if entries[middle].latDeg < from { low = middle + 1 } else { high = middle }
        }
        let upTo = place.latDeg + windowDeg
        var index = low
        while index < entries.count, entries[index].latDeg <= upTo {
            if GreatCircle.distanceKm(from: place, to: entries[index].place) <= radiusKm { return true }
            index += 1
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
        let ends = [from.place, to.place]
        return GreatCircle.samples(from: from.place, to: to.place).allSatisfy { sample in
            ends.contains { GreatCircle.distanceKm(from: sample, to: $0) <= cruiseKmh }
                || fields.anyWithin(cruiseKmh, of: sample)
        }
    }
}
