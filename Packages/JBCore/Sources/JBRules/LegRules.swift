import JBGeo
import JBWorld

/// One leg flown one way by one design (Systems Detail 4.1).
public struct LegResult: Equatable, Sendable {
    public var from: AirportID
    public var to: AirportID
    public var distanceKm: Double
    /// At the departure airport.
    public var takeoff: RunwayFactor
    /// Still-air range with this direction's wind and the take-off applied; 0 where it cannot take off.
    public var effectiveRangeKm: Double

    /// The airport whose runway is too short to leave from; nil if there is none.
    public var unusableAt: AirportID? { takeoff == .unusable ? from : nil }

    /// Effective range over distance, less 1; nil where the design cannot take off.
    public var margin: Double? { takeoff == .unusable ? nil : effectiveRangeKm / distanceKm - 1 }

    /// How far short the range falls, 0 in reach; nil where the design cannot take off.
    public var gapKm: Double? { takeoff == .unusable ? nil : max(0, distanceKm - effectiveRangeKm) }

    public var works: Bool { margin.map { $0 >= 0 } ?? false }
}

public enum LegRules {
    public static func check(from: Airport, to: Airport, stats: DesignStats, wind: WindGrid) -> LegResult {
        check(from: from, to: to, stats: stats,
              distanceKm: GreatCircle.distanceKm(from: from.place, to: to.place),
              tailwindKmh: Tailwind.kmh(from: from.place, to: to.place, wind: wind))
    }

    /// The same check when the leg's distance and tailwind are already known: they depend on the two
    /// airports only, so many designs can share them.
    public static func check(from: Airport, to: Airport, stats: DesignStats, distanceKm: Double,
                             tailwindKmh tailwind: Double) -> LegResult {
        let takeoff = RunwayFactor.at(from, for: stats)
        return LegResult(
            from: from.id, to: to.id,
            distanceKm: distanceKm,
            takeoff: takeoff,
            effectiveRangeKm: effectiveRangeKm(stats: stats, takeoff: takeoff, tailwindKmh: tailwind))
    }

    /// Still-air range with the wind and the take-off applied (4.1, 4.2); 0 where it cannot take off.
    /// A headwind of the cruise speed or more gets nowhere.
    public static func effectiveRangeKm(stats: DesignStats, takeoff: RunwayFactor,
                                        tailwindKmh: Double) -> Double {
        stats.rangeKm * max(0, stats.cruiseKmh + tailwindKmh) / stats.cruiseKmh * takeoff.rangeFactor
    }
}
