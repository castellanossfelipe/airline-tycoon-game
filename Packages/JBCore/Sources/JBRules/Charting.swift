import Foundation
import JBGeo
import JBWorld

/// What the airline's reach shows on the map (Systems Detail 4.5).
/// How far a just-beyond city lies past the airline's reach.
public enum Gap: Codable, Equatable, Sendable {
    /// Short of range by this many km.
    case km(Double)
    /// In range, blocked only by the 60-minute band.
    case band
}

public struct ChartingResult: Codable, Equatable, Sendable {
    public var charted: Set<AirportID>
    /// Never stored: recomputed from the reached cities and the reach set.
    public var justBeyond: [AirportID: Gap]

    public init(charted: Set<AirportID>, justBeyond: [AirportID: Gap] = [:]) {
        self.charted = charted
        self.justBeyond = justBeyond
    }
}

public enum Charting {
    /// [tune] Systems Detail 4.5 item 4: a leg short by up to this share of the distance is just beyond.
    static let justBeyondMargin = -0.25
    /// The margin is a quotient of floating-point numbers, so a leg exactly 25% short can come out a
    /// hair under -0.25 on one platform and a hair over on another. Comparing within this fixed
    /// tolerance makes exactly -25% just beyond everywhere.
    static let marginTolerance = 1e-9

    /// An airport is charted when a spec flies the leg out of a reached city with margin 0 or more,
    /// the runway allows it and, for a twin, the band holds (4.5 item 3). Reached cities are charted.
    /// Just beyond: not charted, with an outbound margin from -25% to 0 or blocked only by the band
    /// (item 4); its gap is the smallest over reached cities and specs. `charted` is what the map
    /// already shows: it is kept, and those cities are not checked again.
    public static func compute(reached: Set<AirportID>, charted: Set<AirportID> = [], specs: [PlaneSpec], world: World,
                               wind: WindGrid) -> ChartingResult {
        let diversion = DiversionFields(world.allAirports)
        let strongest = wind.strongestKmh
        // `farthestKm` is the longest leg that can still be just beyond: the range stretched by the
        // strongest wind, less the margin (item 9). Past it the full check cannot say yes.
        let flyers: [(stats: DesignStats, engines: Int, farthestKm: Double)] = specs.compactMap { spec in
            guard let stats = DesignRules.stats(of: spec, in: world.planes),
                  let type = world.planes.type(spec.type) else { return nil }
            let longest = stats.rangeKm * (stats.cruiseKmh + strongest) / stats.cruiseKmh
            return (stats, type.engines, longest / (1 + justBeyondMargin - marginTolerance))
        }.sorted { $0.engines > $1.engines }  // no band to check for four engines: try them first
        let longestFarthestKm = flyers.map(\.farthestKm).max() ?? 0
        // For each reached city: its place as a vector, and what each design takes off with there.
        // (Kept in plain arrays: the loop below runs 90,000 times and must not copy airports.)
        let starts = reached.compactMap(world.airport)
        let startVectors = starts.map { $0.place.unitVector }
        let startTakeoffs = starts.map { start in flyers.map { RunwayFactor.at(start, for: $0.stats) } }
        // Past this angle no design can reach; as a dot product it needs no trigonometry to test.
        let cosFarthest = cos(min(longestFarthestKm / Earth.radiusKm, .pi))
        // A city charted before stays charted whatever the reach set is now, and is never just
        // beyond (4.5 item 3: charting is permanent). It also needs no leg check.
        var result = ChartingResult(charted: reached.union(charted))
        for target in world.allAirports where !result.charted.contains(target.id) {
            var best: Gap?
            let there = target.place.unitVector
            search: for startIndex in starts.indices {
                let here = startVectors[startIndex]
                // The slack keeps a city right on the edge for the exact check below.
                let dot = here.x * there.x + here.y * there.y + here.z * there.z
                guard dot >= cosFarthest - 1e-9 else { continue }
                let start = starts[startIndex]
                let takeoffs = startTakeoffs[startIndex]
                let distanceKm = GreatCircle.distanceKm(from: start.place, to: target.place)
                guard distanceKm <= longestFarthestKm else { continue }
                // The wind along the leg is the same for every design and costs the most to find, so
                // it is found only if some design's answer depends on it.
                var tailwind: Double?
                // The band depends on the leg and the cruise speed only, so a leg is checked once per
                // speed, not once per design.
                var bandHolds: [Double: Bool] = [:]
                for (flyerIndex, flyer) in flyers.enumerated() where distanceKm <= flyer.farthestKm {
                    // No tailwind is stronger than the strongest wind of the grid, so a leg is in
                    // reach with the worst of it, or out of the just-beyond band even with the best.
                    let takeoff = takeoffs[flyerIndex]
                    func marginWith(_ windKmh: Double) -> Double {
                        LegRules.effectiveRangeKm(stats: flyer.stats, takeoff: takeoff, tailwindKmh: windKmh)
                            / distanceKm - 1
                    }
                    guard takeoff != .unusable, marginWith(strongest) >= justBeyondMargin - marginTolerance else {
                        continue
                    }
                    let margin: Double
                    var gapKm = 0.0
                    if marginWith(-strongest) >= 0 {
                        margin = 0
                    } else {
                        if tailwind == nil {
                            tailwind = Tailwind.kmh(from: start.place, to: target.place, wind: wind)
                        }
                        let leg = LegRules.check(from: start, to: target, stats: flyer.stats,
                                                 distanceKm: distanceKm, tailwindKmh: tailwind ?? 0)
                        guard let real = leg.margin, real >= justBeyondMargin - marginTolerance else { continue }
                        margin = real
                        gapKm = leg.gapKm ?? 0
                    }
                    let gap: Gap
                    if margin >= 0 {
                        let cruise = flyer.stats.cruiseKmh
                        let holds = bandHolds[cruise] ?? BandRules.holds(
                            from: start, to: target, cruiseKmh: cruise, engines: flyer.engines,
                            fields: diversion)
                        bandHolds[cruise] = holds
                        if holds {
                            result.charted.insert(target.id)
                            best = nil
                            break search
                        }
                        gap = .band
                    } else {
                        gap = .km(gapKm)
                    }
                    best = smaller(best, gap)
                }
            }
            if let best { result.justBeyond[target.id] = best }
        }
        return result
    }

    /// A km gap beats the band, whichever city it comes from: a number is something the player can
    /// act on (Opus, 2 Dec 2026). The band shows only when no leg has a km gap. The smallest km wins.
    private static func smaller(_ current: Gap?, _ other: Gap) -> Gap {
        switch (current, other) {
        case (nil, _): return other
        case (.band?, _): return other
        case (_, .band): return current ?? other
        case (.km(let a)?, .km(let b)): return .km(min(a, b))
        }
    }
}
