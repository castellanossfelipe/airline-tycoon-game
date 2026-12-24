import JBGeo
import JBWorld

/// A part of a leg out of the band: the first and last uncovered samples, in km from the departure.
public struct BandStretch: Equatable, Sendable {
    public var fromKm: Double
    public var toKm: Double
}

public struct BandResult: Equatable, Sendable {
    public var stretches: [BandStretch]
    /// How much more than an hour the worst sample is from its nearest field; 0 in the band.
    public var worstMinutes: Double
}

/// A twin stays within an hour's still-air flying of a field (Systems Detail 4.3).
public enum BandRules {
    /// Every field given counts as open to landplanes.
    public static func check(from: Airport, to: Airport, cruiseKmh: Double, engines: Int,
                             diversionFields: [Airport]) -> BandResult {
        var result = BandResult(stretches: [], worstMinutes: 0)
        guard engines == 2, cruiseKmh > 0 else { return result }
        let bandKm = cruiseKmh  // one hour of flying
        // The leg's own two airports count, whether or not the list has them.
        let places = (diversionFields + [from, to]).map(\.place)
        let samples = GreatCircle.samples(from: from.place, to: to.place)
        let spacing = GreatCircle.distanceKm(from: from.place, to: to.place) / Double(samples.count)
        var farthestKm = 0.0
        var open: BandStretch?
        for (index, sample) in samples.enumerated() {
            let nearest = places.map { GreatCircle.distanceKm(from: sample, to: $0) }.min() ?? 0
            if nearest > bandKm {
                let along = (Double(index) + 0.5) * spacing
                open = BandStretch(fromKm: open?.fromKm ?? along, toKm: along)
                farthestKm = max(farthestKm, nearest)
            } else if let stretch = open {
                result.stretches.append(stretch)
                open = nil
            }
        }
        if let open { result.stretches.append(open) }
        if farthestKm > 0 { result.worstMinutes = (farthestKm - bandKm) / cruiseKmh * 60 }
        return result
    }

    /// The same answer as `check(... diversionFields:)` over a list, from the index the world holds.
    /// A sample is covered if some field is within the band; only a sample that is not needs its
    /// nearest field, found by rings that double.
    public static func check(from: Airport, to: Airport, cruiseKmh: Double, engines: Int,
                             fields: DiversionFields) -> BandResult {
        var result = BandResult(stretches: [], worstMinutes: 0)
        guard engines == 2, cruiseKmh > 0 else { return result }
        let bandKm = cruiseKmh
        let ends = [from.place, to.place]
        let samples = GreatCircle.samples(from: from.place, to: to.place)
        let spacing = GreatCircle.distanceKm(from: from.place, to: to.place) / Double(samples.count)
        var farthestKm = 0.0
        var open: BandStretch?
        for (index, sample) in samples.enumerated() {
            let covered = fields.anyWithin(bandKm, of: sample)
                || ends.contains { GreatCircle.distanceKm(from: sample, to: $0) <= bandKm }
            if !covered {
                let endNearest = ends.map { GreatCircle.distanceKm(from: sample, to: $0) }.min() ?? bandKm
                let nearest = min(endNearest, fields.nearestKm(of: sample, startingAtKm: bandKm * 2) ?? endNearest)
                let along = (Double(index) + 0.5) * spacing
                open = BandStretch(fromKm: open?.fromKm ?? along, toKm: along)
                farthestKm = max(farthestKm, nearest)
            } else if let stretch = open {
                result.stretches.append(stretch)
                open = nil
            }
        }
        if let open { result.stretches.append(open) }
        if farthestKm > 0 { result.worstMinutes = (farthestKm - bandKm) / cruiseKmh * 60 }
        return result
    }
}
