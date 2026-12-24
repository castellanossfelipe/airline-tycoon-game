import JBWorld

/// What the globe emphasises when an airport is selected and there is no plane to plan with (Systems Detail
/// 16.2 table, "Airport selected"): the airport, its routes and the cities they reach are full ink, and
/// every other route is drawn at 40% [tune]. A pure read of the state.
public struct SelectionFocus: Equatable, Sendable {
    /// Other routes' opacity. [tune]
    public static let otherRouteOpacity = 0.4
    /// How much thicker the focused routes are drawn. [tune]
    public static let focusedWidthFactor = 1.5

    public var airport: AirportID
    /// The routes that stop at the airport, paused or not.
    public var routes: Set<RouteID>
    /// The airport and every stop of those routes.
    public var cities: Set<AirportID>

    /// Nil with nothing selected, and while a plane is there to plan with: the planning view shows reach
    /// then. The plane is the oldest idle one anywhere; planes have no places yet.
    public static func of(planning: Planning, state: GameState) -> SelectionFocus? {
        guard let airport = planning.selected, planning.plane(in: state) == nil else { return nil }
        let mine = state.routes.values.filter { $0.stops.contains(airport) }
        return SelectionFocus(airport: airport, routes: Set(mine.map(\.id)),
                              cities: Set(mine.flatMap(\.stops)).union([airport]))
    }

    /// 1 for a route in focus, and for every route when there is no focus.
    public static func opacity(of route: RouteID, in focus: SelectionFocus?) -> Double {
        guard let focus else { return 1 }
        return focus.routes.contains(route) ? 1 : otherRouteOpacity
    }

    public static func widthFactor(of route: RouteID, in focus: SelectionFocus?) -> Double {
        guard let focus, focus.routes.contains(route) else { return 1 }
        return focusedWidthFactor
    }
}
