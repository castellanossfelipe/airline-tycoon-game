import JBGeo
import JBRules
import JBWorld

/// What the player is planning on the globe: the airport selected, the plane that would fly, and the
/// destination whose route card is up. No rule of its own about what can be flown.
public struct Planning: Equatable, Sendable {
    public private(set) var selected: AirportID?
    /// The far end of the line drawn; nil while no route card is up.
    public private(set) var destination: AirportID?
    /// The plane asked for with "Change plane"; nil takes the oldest idle one.
    /// The stops between the selected airport and the destination, in order.
    public private(set) var via: [AirportID] = []
    private var chosen: PlaneID?

    /// Every stop of the line the card is for.
    public var stops: [AirportID] {
        guard let selected, let destination else { return [] }
        return [selected] + via + [destination]
    }

    public init() {}

    /// A tap selects or deselects. While a route card is up, a tap on another airport re-aims the
    /// card from the selected airport; a tap on the selected airport or on the card's own
    /// destination changes nothing. It never opens a route.
    public mutating func tap(_ picked: AirportID?) {
        if destination != nil, let picked {
            if picked != selected, !via.contains(picked) { destination = picked }
            return
        }
        selected = picked
        dismissCard()
    }

    public mutating func finish(_ plan: RouteDrawing<AirportID>.Plan) {
        selected = plan.from
        destination = plan.to
        via = plan.via
    }

    /// The stops go with the card: nothing of the line stays lit.
    public mutating func dismissCard() {
        destination = nil
        via = []
    }

    /// The chosen plane while it is idle, or else the oldest idle one; nil if none is.
    public func plane(in state: GameState) -> PlaneID? {
        let idle = state.idlePlanes
        return chosen.flatMap { idle.contains($0) ? $0 : nil } ?? idle.first
    }

    /// The next idle plane in purchase order, round to the first.
    public mutating func changePlane(in state: GameState) {
        let idle = state.idlePlanes
        guard let current = plane(in: state), let index = idle.firstIndex(of: current) else { return }
        chosen = idle[(index + 1) % idle.count]
    }

    /// The airport a route may be drawn from now; nil if no drag draws.
    public func drawableAirport(in state: GameState, workshopUp: Bool) -> AirportID? {
        workshopUp || plane(in: state) == nil ? nil : selected
    }

    /// Why nothing can be drawn from the selected airport; nil if something can.
    public func message(in state: GameState) -> String? {
        selected != nil && plane(in: state) == nil ? "All your planes are flying. Buy one in the workshop." : nil
    }

    /// The command that would open the line the card is for; nil without one.
    public func routeCommand(in state: GameState) -> Command? {
        guard destination != nil, let plane = plane(in: state) else { return nil }
        return .createRoute(stops: stops, planes: [plane])
    }

    /// The command that would open the route from the selected airport to `destination`.
    public func command(to destination: AirportID, in state: GameState) -> Command? {
        guard let selected, let plane = plane(in: state) else { return nil }
        return .createRoute(stops: [selected, destination], planes: [plane])
    }

    /// How far the planning plane reaches from the selected airport on each bearing (Systems Detail
    /// 4.4); empty without both.
    public func ringKm(in state: GameState, world: World) -> [Double] {
        guard let airport = selected.flatMap(world.airport), let id = plane(in: state),
              let spec = state.fleet[id]?.spec, let stats = DesignRules.stats(of: spec, in: world.planes)
        else { return [] }
        let takeoff = RunwayFactor.at(airport, for: stats)
        return RangeRing.windDistancesKm(around: airport.place,
                                         stillAirRangeKm: stats.rangeKm * takeoff.rangeFactor,
                                         cruiseKmh: stats.cruiseKmh, wind: world.wind)
    }
}
