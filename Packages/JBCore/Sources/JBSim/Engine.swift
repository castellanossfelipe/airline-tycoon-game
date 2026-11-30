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
    case tooManyStops
    case unknownPlane(PlaneID)
    case planeInUse(PlaneID)
}

public enum Engine {
    /// Player actions. Fails with a reason; never half-applies.
    public static func apply(_ command: Command, to state: GameState, world: World)
        -> Result<(GameState, [Event]), CommandError> {
        var state = state
        switch command {
        case let .createRoute(stops, planes):
            if let error = refusal(ofStops: stops, world: world) ?? refusal(ofPlanes: planes, state: state) {
                return .failure(error)
            }
            // Nothing removes a route yet, so the count names the next one.
            let id = RouteID("route-\(state.routes.count + 1)")
            state.routes[id] = Route(id: id, stops: stops, planes: planes, openedAt: state.simTime)
            return .success((state, [.routeCreated(id)]))
        }
    }

    /// Systems Detail 5.1: a route has 2 to 6 stops and can't visit the same city twice.
    /// Moves the world forward. The same code for live play and time away (Systems Detail 1.3).
    /// Nothing changes the rate in S0.4, so there are no breakpoints yet.
    public static func advance(_ state: GameState, by dt: FlightHours) -> GameState {
        guard dt.value.isFinite, dt.value > 0 else { return state }
        var state = state
        if !state.routes.isEmpty {
            state.cash.dollars += Placeholders.profitPerFh.dollars * dt.value
        }
        state.simTime.value += dt.value
        return state
    }

    /// Systems Detail 1.1.
    static let secondsPerFlightHour = 60.0

    /// Advances once over the whole gap up to the wall-clock time the shell read, and notes it.
    public static func catchUp(_ state: GameState, toWallSeconds now: Double) -> GameState {
        guard now.isFinite else { return state }
        let gap = now - (state.wallClockSeconds ?? now)
        var state = advance(state, by: FlightHours(gap / secondsPerFlightHour))
        state.wallClockSeconds = now
        return state
    }

    private static func refusal(ofStops stops: [AirportID], world: World) -> CommandError? {
        guard stops.count >= 2 else { return .tooFewStops }
        guard stops.count <= 6 else { return .tooManyStops }
        var seen: Set<AirportID> = []
        for stop in stops {
            guard world.airport(stop) != nil else { return .unknownAirport(stop) }
            guard seen.insert(stop).inserted else { return .repeatedCity(stop) }
        }
        return nil
    }

    private static func refusal(ofPlanes planes: [PlaneID], state: GameState) -> CommandError? {
        var busy = Set(state.routes.values.flatMap(\.planes))
        for plane in planes {
            guard state.fleet[plane] != nil else { return .unknownPlane(plane) }
            guard busy.insert(plane).inserted else { return .planeInUse(plane) }
        }
        return nil
    }
}
