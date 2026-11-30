import JBWorld

/// What a tap on the globe does while routes are made by tapping two airports.
public struct RouteTap: Codable, Equatable, Sendable {
    /// The airport selected after the tap.
    public var selected: AirportID?
    /// The route to open, if the tap finished one.
    public var command: Command?

    public init(selected: AirportID?, command: Command?) {
        self.selected = selected
        self.command = command
    }

    public init(on picked: AirportID?, selected: AirportID?, state: GameState) {
        guard let picked, let from = selected, picked != from else {
            self.init(selected: picked, command: nil)
            return
        }
        let busy = Set(state.routes.values.flatMap(\.planes))
        let idle = state.fleet.keys.filter { !busy.contains($0) }.sorted()
        self.init(selected: nil, command: .createRoute(stops: [from, picked], planes: Array(idle.prefix(1))))
    }
}
