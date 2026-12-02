import JBGeo
import JBRules
import JBWorld

/// Why a plane cannot fly a route. When several things fail, the runway comes first, then the
/// range, then the band.
public enum RouteProblem: Equatable, Sendable {
    /// The runway there is too short to leave from.
    case runway(AirportID)
    case range(from: AirportID, to: AirportID, gapKm: Double)
    /// How much more than an hour the worst place is from its nearest field.
    case band(minutes: Double)
}

/// One leg flown one way.
public struct DirectionPreview: Equatable, Sendable {
    public var from: AirportID
    public var to: AirportID
    public var distanceKm: Double
    public var takeoff: RunwayFactor
    /// Effective range over distance, less 1; nil where the plane cannot take off.
    public var margin: Double?
    /// Range left at the far end, negative for a gap; nil where the plane cannot take off.
    public var spareKm: Double?
    /// Systems Detail 5.2; nil against a headwind the plane cannot beat.
    public var blockTime: FlightHours?
}

public struct LegPreview: Equatable, Sendable {
    public var out: DirectionPreview
    public var back: DirectionPreview
    /// Where the leg is out of the band, from `out`'s departure.
    public var bandStretches: [BandStretch]
    public var bandMinutes: Double
}

/// What opening a route would come to, for its weakest plane.
public struct RoutePreview: Equatable, Sendable {
    /// Nil for a route with no planes, which has no legs either.
    public var plane: PlaneID?
    public var legs: [LegPreview]
    public var worstMargin: Double?
    public var worstGapKm: Double?
    public var worstBandMinutes: Double
    /// Why it cannot be flown; nil if it can.
    public var reason: RouteProblem?
    /// The cities opening it would chart, nearest first (4.5 item 7).
    public var wouldChart: [AirportID] = []

    public var works: Bool { reason == nil }
}

/// What saving a design would come to.
public struct DesignPreview: Equatable, Sendable {
    /// The cities saving it would chart, nearest first (4.5 item 7).
    public var wouldChart: [AirportID]
}

public enum Preview: Equatable, Sendable {
    case route(RoutePreview)
    case design(DesignPreview)
    /// Refused for something other than what the plane can fly.
    case refused(CommandError)
    case notPreviewed
}

extension Engine {
    /// "Show the consequence before the commitment": what a command would do, without doing it.
    public static func preview(_ command: Command, on state: GameState, world: World, maxStops: Int = 6,
                               alsoReached: Set<AirportID> = []) -> Preview {
        if case var .saveDesign(design) = command {
            design.name = Names.trimmed(design.name)
            if let error = refusal(ofDesign: design, state: state, world: world) { return .refused(error) }
            return .design(DesignPreview(wouldChart: wouldChart(command, on: state, world: world,
                                                                alsoReached: alsoReached)))
        }
        guard case let .createRoute(stops, planes) = command else { return .notPreviewed }
        switch checkedRoute(stops: stops, planes: planes, state: state, world: world, maxStops: maxStops) {
        case var .success(route):
            route.wouldChart = wouldChart(command, on: state, world: world, alsoReached: alsoReached)
            return .route(route)
        case let .failure(error): return .refused(error)
        }
    }

    /// What `preview` and `apply` both go by, so that they cannot disagree.
    static func checkedRoute(stops: [AirportID], planes: [PlaneID], state: GameState,
                             world: World, maxStops: Int = 6) -> Result<RoutePreview, CommandError> {
        if let error = refusal(ofStops: stops, world: world, maxStops: maxStops) ?? refusal(ofPlanes: planes, state: state) {
            return .failure(error)
        }
        // The same stops the other way round are the same route.
        let backwards = Array(stops.reversed())
        if state.routes.values.contains(where: { $0.stops == stops || $0.stops == backwards }) {
            return .failure(.routeExists)
        }
        var weakest: RoutePreview?
        for id in planes {
            guard let spec = state.fleet[id]?.spec,
                  let stats = DesignRules.stats(of: spec, in: world.planes),
                  let type = world.planes.type(spec.type)
            else { return .failure(.unknownOption) }
            let route = preview(stops: stops, plane: id, stats: stats, engines: type.engines, world: world)
            if weakest.map({ isWeaker(route, than: $0) }) ?? true { weakest = route }
        }
        return .success(weakest ?? RoutePreview(plane: nil, legs: [], worstMargin: nil, worstGapKm: nil,
                                                worstBandMinutes: 0, reason: nil))
    }

    private static func preview(stops: [AirportID], plane: PlaneID, stats: DesignStats, engines: Int,
                                world: World) -> RoutePreview {
        let result = RouteRules.check(stops: stops, stats: stats, engines: engines, world: world,
                                      wind: world.wind)
        let legs = result.legs.map { leg in
            LegPreview(out: preview(leg.out, cruiseKmh: stats.cruiseKmh, world: world),
                       back: preview(leg.back, cruiseKmh: stats.cruiseKmh, world: world),
                       bandStretches: leg.band.stretches, bandMinutes: leg.band.worstMinutes)
        }
        let minutes = legs.map(\.bandMinutes).max() ?? 0
        return RoutePreview(plane: plane, legs: legs, worstMargin: result.worstMargin,
                            worstGapKm: result.worstGapKm, worstBandMinutes: minutes,
                            reason: problem(of: result, bandMinutes: minutes))
    }

    private static func preview(_ leg: LegResult, cruiseKmh: Double, world: World) -> DirectionPreview {
        var blockTime: FlightHours?
        // The leg's airports are known: its stops have been checked.
        if let from = world.airport(leg.from)?.place, let to = world.airport(leg.to)?.place {
            let groundSpeed = cruiseKmh + Tailwind.kmh(from: from, to: to, wind: world.wind)
            if groundSpeed > 0 {
                blockTime = FlightHours(leg.distanceKm / groundSpeed + RouteTiming.extraBlockFh)
            }
        }
        return DirectionPreview(
            from: leg.from, to: leg.to, distanceKm: leg.distanceKm, takeoff: leg.takeoff, margin: leg.margin,
            spareKm: leg.margin == nil ? nil : leg.effectiveRangeKm - leg.distanceKm, blockTime: blockTime)
    }

    private static func problem(of result: RouteResult, bandMinutes: Double) -> RouteProblem? {
        let directions = result.legs.flatMap { [$0.out, $0.back] }
        if let airport = directions.compactMap(\.unusableAt).first { return .runway(airport) }
        // The direction with the lowest margin, as the route's worst margin and gap are.
        if let worst = directions.min(by: { ($0.margin ?? 0) < ($1.margin ?? 0) }), !worst.works,
           let gapKm = worst.gapKm {
            return .range(from: worst.from, to: worst.to, gapKm: gapKm)
        }
        if result.legs.contains(where: { !$0.band.stretches.isEmpty }) { return .band(minutes: bandMinutes) }
        return nil
    }

    /// A plane that fails comes before one that works, by what fails first; then the one with the
    /// lower margin.
    private static func isWeaker(_ a: RoutePreview, than b: RoutePreview) -> Bool {
        func rank(_ problem: RouteProblem?) -> Int {
            switch problem {
            case .runway: 0
            case .range: 1
            case .band: 2
            case nil: 3
            }
        }
        return (rank(a.reason), a.worstMargin ?? -.infinity) < (rank(b.reason), b.worstMargin ?? -.infinity)
    }
}
