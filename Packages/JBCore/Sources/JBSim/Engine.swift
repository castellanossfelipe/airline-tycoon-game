import JBWorld

/// A player's action.
public enum Command: Codable, Equatable, Sendable {
    case createRoute(stops: [AirportID], planes: [PlaneID])
}

public enum Event: Codable, Equatable, Sendable {
    case routeCreated(RouteID)
}

/// Why a command was refused, for the UI to show.
public enum CommandError: Error, Equatable, Sendable {
    case unknownAirport(AirportID)
    case repeatedCity(AirportID)
    case tooFewStops
}

public enum Engine {
    /// Player actions. Fails with a reason; never half-applies.
    public static func apply(_ command: Command, to state: GameState, world: World)
        -> Result<(GameState, [Event]), CommandError> {
        var state = state
        switch command {
        case let .createRoute(stops, planes):
            if let error = refusal(ofStops: stops, world: world) { return .failure(error) }
            // Nothing removes a route yet, so the count names the next one.
            let id = RouteID("route-\(state.routes.count + 1)")
            state.routes[id] = Route(id: id, stops: stops, planes: planes)
            return .success((state, [.routeCreated(id)]))
        }
    }

    /// Systems Detail 5.1: a route can't visit the same city twice.
    private static func refusal(ofStops stops: [AirportID], world: World) -> CommandError? {
        guard stops.count >= 2 else { return .tooFewStops }
        var seen: Set<AirportID> = []
        for stop in stops {
            guard world.airport(stop) != nil else { return .unknownAirport(stop) }
            guard seen.insert(stop).inserted else { return .repeatedCity(stop) }
        }
        return nil
    }
}
