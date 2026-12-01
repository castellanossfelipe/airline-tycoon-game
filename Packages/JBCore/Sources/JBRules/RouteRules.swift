import JBGeo
import JBWorld

/// A leg of a route, flown both ways.
public struct RouteLeg: Equatable, Sendable {
    public var out: LegResult
    public var back: LegResult
    /// Counted from `out`'s departure; the same ground is flown both ways.
    public var band: BandResult

    public var works: Bool { out.works && back.works && band.stretches.isEmpty }
}

public struct RouteResult: Equatable, Sendable {
    /// None if the stops make no route.
    public var legs: [RouteLeg]

    public var works: Bool { !legs.isEmpty && legs.allSatisfy(\.works) }

    /// The direction with the lowest margin; one that cannot take off has none.
    private var worst: LegResult? {
        legs.flatMap { [$0.out, $0.back] }
            .filter { $0.margin != nil }
            .min { ($0.margin ?? 0) < ($1.margin ?? 0) }
    }

    public var worstMargin: Double? { worst?.margin }

    /// The gap of the direction with the worst margin.
    public var worstGapKm: Double? { worst?.gapKm }
}

public enum RouteRules {
    /// Whether the design can fly these stops in order and back (Systems Detail 4.1 to 4.3). Fewer
    /// than two stops, a repeated one or an unknown one is a route that does not work.
    public static func check(stops: [AirportID], stats: DesignStats, engines: Int, world: World,
                             wind: WindGrid) -> RouteResult {
        let airports = stops.compactMap(world.airport)
        guard airports.count >= 2, airports.count == stops.count, Set(stops).count == stops.count else {
            return RouteResult(legs: [])
        }
        let fields = world.allAirports
        return RouteResult(legs: zip(airports, airports.dropFirst()).map { from, to in
            RouteLeg(
                out: LegRules.check(from: from, to: to, stats: stats, wind: wind),
                back: LegRules.check(from: to, to: from, stats: stats, wind: wind),
                band: BandRules.check(from: from, to: to, cruiseKmh: stats.cruiseKmh, engines: engines,
                                      diversionFields: fields))
        })
    }
}
