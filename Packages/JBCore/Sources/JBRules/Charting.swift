import JBGeo
import JBWorld

/// What the airline's reach shows on the map (Systems Detail 4.5).
/// How far a just-beyond city lies past the airline's reach.
public enum Gap: Equatable, Sendable {
    /// Short of range by this many km.
    case km(Double)
    /// In range, blocked only by the 60-minute band.
    case band
}

public struct ChartingResult: Equatable, Sendable {
    public var charted: Set<AirportID>
    /// Never stored: recomputed from the reached cities and the reach set.
    public var justBeyond: [AirportID: Gap] = [:]
}

public enum Charting {
    /// An airport is charted when a spec flies the leg out of a reached city with margin 0 or more,
    /// the runway allows it and, for a twin, the band holds (4.5 item 3). Reached cities are charted.
    public static func compute(reached: Set<AirportID>, specs: [PlaneSpec], world: World,
                               wind: WindGrid) -> ChartingResult {
        let fields = world.allAirports
        let flyers: [(stats: DesignStats, engines: Int)] = specs.compactMap { spec in
            guard let stats = DesignRules.stats(of: spec, in: world.planes),
                  let type = world.planes.type(spec.type) else { return nil }
            return (stats, type.engines)
        }
        var charted = reached
        for start in reached.compactMap(world.airport) {
            for target in fields where !charted.contains(target.id) {
                let reaches = flyers.contains { flyer in
                    let leg = LegRules.check(from: start, to: target, stats: flyer.stats, wind: wind)
                    guard leg.works else { return false }
                    return BandRules.check(from: start, to: target, cruiseKmh: flyer.stats.cruiseKmh,
                                           engines: flyer.engines, diversionFields: fields)
                        .stretches.isEmpty
                }
                if reaches { charted.insert(target.id) }
            }
        }
        return ChartingResult(charted: charted)
    }
}
